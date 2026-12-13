-- Rexが自動で付ける名前を付け直す。セッション名 (lunar-pineなど) は並び順の連番 "Session N" に、
-- タブの名前 ("Window 8390ae59" など) は作業ディレクトリの名前に、
-- 題名のあるpaneの名前 ("shell") は "題名 作業ディレクトリ" にする。
-- rex.onはinit.luaに書いても呼ばれないので、script/services/rex-session-names.shが常駐させる

local function renumber()
  local n = 0
  for _, session in ipairs(rex.call("session.list").sessions or {}) do
    -- `rex new Tests` のように人やagentが付けた名前は変えない
    if session.label:match("^%l+%-%l+$") or session.label:match("^Session %d+$") then
      n = n + 1
      -- 失敗はnilとmessageで返り、黙って続いてしまうので、assertで表に出す
      assert(rex.session.set_label({ session_id = session.session_id, label = "Session " .. n }))
    end
  end
end

-- このscriptがタブに付けた名前。`rex window new Diff` のように人やagentが付けた名前と見分ける
local tab_labels = {}

-- タブに名前が無いと、sidebarにはclaudeやcodexが端末に設定する題名 (会話の名前) が出る
local function rename_tabs()
  for _, session in ipairs(rex.call("session.list").sessions or {}) do
    for _, window in ipairs(assert(rex.session.view({ session_id = session.session_id })).windows) do
      -- terminalのpwdはshellが報告したときしか入らないので、前面のprocessの作業ディレクトリを使う。
      -- terminalでないpane (leafなど) では失敗する
      local process = rex.block.call(
        "com.superlogical.terminal",
        "process",
        { session_id = session.session_id, block_id = window.focused_block_id }
      )
      local cwd = process and process.foreground and process.foreground.cwd
      if cwd then
        local label = cwd:match("[^/]+$") or cwd
        -- scriptを起動し直すとtab_labelsは空になるので、付けたい名前と同じものも自分が付けた名前として扱う
        if
          window.label:match("^Window %x+$")
          or window.label == label
          or window.label == tab_labels[window.window_id]
        then
          tab_labels[window.window_id] = label
          if window.label ~= label then
            assert(rex.session.set_window_label({
              session_id = session.session_id,
              window_id = window.window_id,
              label = label,
            }))
          end
        end
      end
    end
  end
end

-- このscriptがpaneに付けた名前。`rex run --label Tests` のように人やagentが付けた名前と見分ける
local pane_labels = {}

-- claudeやcodexが題名を設定するpaneの見出しは題名だけになるので、zshのpaneのように作業ディレクトリも出す
local function rename_panes()
  for _, session in ipairs(rex.call("session.list").sessions or {}) do
    for _, block in ipairs(assert(rex.session.list_blocks({ session_id = session.session_id })).blocks) do
      local target = { session_id = session.session_id, block_id = block.block_id }
      local process = rex.block.call("com.superlogical.terminal", "process", target)
      local foreground = process and process.foreground
      if foreground and foreground.cwd then
        local path = foreground.cwd
        if (path .. "/"):sub(1, #process.home + 1) == process.home .. "/" then
          path = "~" .. path:sub(#process.home + 1)
        end
        -- 名前が "shell" のpaneには、Rexが題名か「プログラム名 作業ディレクトリ」を出す
        local label = "shell"
        local title = rex.block.call("com.superlogical.terminal", "title", target)
        -- 題名は設定したプログラムが終わっても残るので、前面のプログラムが設定したものだけを使う
        if title.title ~= "" and title.owner.pid == foreground.pid then
          -- 名前は128文字までなので、文字の境界で切る
          local length = 0
          label = (title.title .. " " .. path):gsub("[%z\1-\127\194-\244][\128-\191]*", function()
            length = length + 1
            return length > 128 and "" or nil
          end)
        end
        -- scriptを起動し直すとpane_labelsは空になるので、作業ディレクトリで終わる名前も自分が付けた名前として扱う
        if
          block.label == "shell"
          or block.label == pane_labels[block.block_id]
          or block.label:sub(-#path - 1) == " " .. path
        then
          pane_labels[block.block_id] = label
          if block.label ~= label then
            assert(rex.session.set_block_label({
              session_id = session.session_id,
              block_id = block.block_id,
              label = label,
            }))
          end
        end
      end
    end
  end
end

-- 名前を変えられるのは、セッションのイベントを聞き始めた後である。scriptを読み終える前には変えられない
rex.after(0, renumber)
rex.on("session_created", renumber)
rex.on("session_destroyed", renumber)
rex.on("session_moved", renumber)
-- cdを知らせるイベントは無いので、定期的に見に行く
rex.every(5, function()
  rename_tabs()
  rename_panes()
end)
