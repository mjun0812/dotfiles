local token = assert(os.getenv("SLACK_BOT_TOKEN"))
local user = assert(rex.args.user)
local reasons = {
  permission = "承認待ち",
  question = "回答待ち",
  auth = "認証待ち",
}

local function location(ctx)
  local view = assert(rex.session.view({}))
  for tab, window in ipairs(view.windows) do
    for _, layer in ipairs(window.layers) do
      for pane, block in ipairs(layer.blocks or {}) do
        if block.block_id == ctx.block_id then
          return string.format("%s  ›  タブ%d (%s)  ›  ペイン%d", view.label, tab, window.label, pane)
        end
      end
    end
  end
  return view.label
end

local function notify(ctx, record, reason)
  -- msgやtitleにはコマンドや会話が含まれるので、Slackには待ちの種類と場所だけを送る。
  local app = record.effective_app or record.app
  local title = app and (app .. " · " .. reason) or reason
  local where = "Rex  ›  " .. location(ctx)
  local body = assert(rex.json.encode({
    channel = user,
    text = title .. " | " .. where,
    mrkdwn = false,
    blocks = {
      { type = "header", text = { type = "plain_text", text = title } },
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

  local reason = reasons[ev.record.kind] or "入力待ち"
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
