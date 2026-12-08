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
