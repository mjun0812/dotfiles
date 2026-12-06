-- 渡されたttyのいずれかを持つGhosttyのterminalへフォーカスし、そのwindowを前面に出す。
-- 該当するterminalが無ければ、終了コード1で終わる。
-- usage: osascript focus-ghostty-terminal.applescript <tty>...

on run ttys
	-- `tell application` は、起動していないGhosttyを起動してしまう。
	if application "Ghostty" is not running then error number 1
	tell application "Ghostty"
		repeat with candidate in ttys
			set found to (terminals whose tty is (contents of candidate))
			if found is not {} then
				focus (item 1 of found)
				return
			end if
		end repeat
	end tell
	error number 1
end run
