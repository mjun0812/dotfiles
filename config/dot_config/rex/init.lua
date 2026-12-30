-- WezTerm (~/.wezterm.lua)
rex.bind("ctrl+cmd+left", "pane.resize", { direction = "left", amount = 3 })
rex.bind("ctrl+cmd+right", "pane.resize", { direction = "right", amount = 3 })
rex.bind("ctrl+cmd+up", "pane.resize", { direction = "up", amount = 3 })
rex.bind("ctrl+cmd+down", "pane.resize", { direction = "down", amount = 3 })

-- iTerm2 (GlobalKeyMap)
-- iTerm2のText "\n" (LF) はctrl+jと同じバイト
rex.bind("shift+enter", "pane.send_key", { key = "ctrl+j" })

-- 既定はcmd+/
rex.bind("cmd+b", "client.sidebar.toggle")

-- Herdr (~/.config/herdr/config.toml)
-- ctrl+bはシーケンスの起点にすると単独では端末へ届かないので、2回押しで送る
rex.bind("ctrl+b>ctrl+b", "pane.send_key", { key = "ctrl+b" })

rex.bind("ctrl+b>h", "pane.focus", { direction = "left" })
rex.bind("ctrl+b>j", "pane.focus", { direction = "down" })
rex.bind("ctrl+b>k", "pane.focus", { direction = "up" })
rex.bind("ctrl+b>l", "pane.focus", { direction = "right" })
rex.bind("ctrl+b>tab", "pane.focus_next")
rex.bind("ctrl+b>shift+tab", "pane.focus_previous")

rex.bind("ctrl+b>p", "client.tab.previous")
rex.bind("ctrl+b>n", "client.tab.next")
for i = 1, 9 do
  rex.bind("ctrl+b>" .. i, "client.tab.goto", { index = i })
end

-- Herdrのworkspace = Rexのsession
rex.bind("ctrl+b>up", "session.previous")
rex.bind("ctrl+b>down", "session.next")
rex.bind("ctrl+b>w", "session.switch")

-- codexはproxy経由 (--remote) やフルアクセスだと再開方法をRexへ登録しないので、起動行から検出して再開する。
-- 会話のIDは起動行にしか出ないため、戻るのは `codex resume <ID>` で開いたpaneだけ
rex.set("resume.trust.codex-proxy", {
  command = { "codex", "resume", rex.match.uuid },
  flags = { ["--remote"] = { "keep", values = 1 } },
  detect = true,
})

-- leaf (文書・diff・PRのreader) の操作をcommand paletteへ足す。
-- pluginはscript/setup/setup_leaf.shが書き出す。leafを入れていないmachineでは読み込まない
local home = os.getenv("HOME")
local leaf_plugin = io.open(home .. "/.config/rex/plugins/leaf/init.lua")
if leaf_plugin then
  leaf_plugin:close()
  dofile(home .. "/.config/rex/plugins/leaf/init.lua").setup({ bin = { home .. "/.local/share/mise/shims/leaf" } })
end
