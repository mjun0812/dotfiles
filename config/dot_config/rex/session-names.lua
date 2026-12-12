-- Rexが自動で付ける名前を付け直す。セッション名 (lunar-pineなど) は並び順の連番 "Session N" に、
-- タブの名前 ("Window 8390ae59" など) は "ディレクトリ名 ブランチ" にする。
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
        -- gitの管理外やdetached HEADでは空になる
        local branch = rex.exec({ "git", "-C", cwd, "branch", "--show-current" }).stdout:gsub("%s+$", "")
        local label = (cwd:match("[^/]+$") or cwd) .. (branch ~= "" and " " .. branch or "")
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

-- 名前を変えられるのは、セッションのイベントを聞き始めた後である。scriptを読み終える前には変えられない
rex.after(0, renumber)
rex.on("session_created", renumber)
rex.on("session_destroyed", renumber)
rex.on("session_moved", renumber)
-- cdやブランチの切り替えを知らせるイベントは無いので、定期的に見に行く
rex.every(5, rename_tabs)
