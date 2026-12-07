-- Rexが自動で付けるセッション名 (lunar-pineなど) を、並び順の連番 "Session N" に付け直す。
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

-- 名前を変えられるのは、セッションのイベントを聞き始めた後である。scriptを読み終える前には変えられない
rex.after(0, renumber)
rex.on("session_created", renumber)
rex.on("session_destroyed", renumber)
rex.on("session_moved", renumber)
