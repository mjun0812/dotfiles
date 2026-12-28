local token = assert(os.getenv("SLACK_BOT_TOKEN"))
local user = assert(rex.args.user)
local apps = { codex = "Codex", ["claude-code"] = "Claude Code", opencode = "OpenCode" }
local reasons = {
  permission = { emoji = "lock", text = "からの承認依頼" },
  question = { emoji = "speech_balloon", text = "からの質問" },
  auth = { emoji = "key", text = "で認証が必要です" },
  input = { emoji = "keyboard", text = "で入力が必要です" },
}

local function clean_label(label)
  -- Slackでは端末のアイコン用フォントが使えない。Rex 1.0のLuaにはutf8がないので、
  -- 私用領域 (U+E000..F8FFと第15・16面) の文字をUTF-8のバイト列で取り除く。
  label = label:gsub("\238..", ""):gsub("\239[\128-\163].", "")
  label = label:gsub("\243[\176-\191]..", ""):gsub("\244...", "")
  return label:match("^%s*(.-)%s*$")
end

local function location(ctx)
  local view = assert(rex.session.view({}))
  local session = clean_label(view.label)
  for tab, window in ipairs(view.windows) do
    for _, layer in ipairs(window.layers) do
      for pane, block in ipairs(layer.blocks or {}) do
        if block.block_id == ctx.block_id then
          local name = clean_label(window.label)
          local where = "Rex"
          if session ~= "" and session ~= name then
            where = where .. " / " .. session
          end
          return name, string.format("%s / タブ%d / ペイン%d", where, tab, pane)
        end
      end
    end
  end
  return session, "Rex"
end

local function notify(ctx, record, reason)
  -- msgやtitleにはコマンドや会話が含まれるので、Slackには待ちの種類と場所だけを送る。
  local app = record.effective_app or record.app or "Rex"
  local title = (apps[app] or app) .. reason.text
  local name, where = location(ctx)
  local line = {
    { type = "emoji", name = reason.emoji },
    { type = "text", text = "  " .. title, style = { bold = true } },
  }
  if name ~= "" then
    table.insert(line, { type = "text", text = "  " })
    table.insert(line, { type = "text", text = name, style = { code = true } })
    title = title .. " (" .. name .. ")"
  end
  local body = assert(rex.json.encode({
    channel = user,
    text = title .. "\n" .. where,
    mrkdwn = false,
    blocks = {
      { type = "rich_text", elements = { { type = "rich_text_section", elements = line } } },
      { type = "context", elements = { { type = "plain_text", text = where } } },
    },
  }))

  -- トークンをcurlのコマンドラインに載せない。
  local result = assert(rex.exec({
    "curl",
    "-fsS",
    "--max-time",
    "10",
    "-H",
    "@-",
    "-H",
    "Content-Type: application/json; charset=utf-8",
    "--data-binary",
    body,
    "https://slack.com/api/chat.postMessage",
  }, { stdin = "Authorization: Bearer " .. token .. "\n" }))
  assert(result.ok, result.stderr)
  local response = assert(rex.json.decode(result.stdout))
  assert(response.ok, response.error)
end

-- 時刻だけの更新でもイベントが届く。ペイン内の各レコードで、同じ待ちが続く間は1回だけ通知する。
local waiting = {}
rex.on("terminal.program_status_changed", function(ctx, ev)
  local pending = waiting[ctx.block_id] or {}
  if ev.record.state ~= "blocked" then
    pending[ev.id] = nil
    return
  end

  local reason = reasons[ev.record.kind] or reasons.input
  if pending[ev.id] == reason then
    return
  end
  notify(ctx, ev.record, reason)
  pending[ev.id] = reason
  waiting[ctx.block_id] = pending
end)

rex.on("terminal.program_status_removed", function(ctx, ev)
  local pending = waiting[ctx.block_id]
  if pending then
    for _, id in ipairs(ev.ids) do
      pending[id] = nil
    end
  end
end)

rex.on("block_closed", function(_, ev)
  waiting[ev.block_id] = nil
end)
