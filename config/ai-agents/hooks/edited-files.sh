#!/usr/bin/env zsh
# report-hook.shからsourceし、入力JSON (stdin) からcwdと編集後に現存するファイルの絶対パス(files)を得る。
#
# 編集されたファイルの受け取り方:
#   Claude Code (Edit|Write): tool_input.file_path
#   Codex (apply_patch|Bash): tool_input.commandのpatch本文にある"*** Update File: <path>"などの行
#                             (shellのheredocでapply_patchを実行するとBashとして届き、commandにpatch本文が含まれる)
#   OpenCode: config/ai-agents/opencode/plugins/shared-hooksが、edit・writeはClaude Code、patchはCodexと同じ形にして渡す

set -u

# file_pathがないときはpatchの見出しだけを拾う。
fields=("${(@0)$(jq --raw-output0 '
    (.cwd // ""),
    (if (.tool_input.file_path // "") != "" then .tool_input.file_path
     else (.tool_input.command // "" | scan("(?m)^\\*\\*\\* (?:Add File|Update File|Move to): (.+)$")[])
     end)
')}")
cwd=$fields[1]
files=()

for file in "${(@)fields[2,-2]}"; do
    # apply_patchのパスはセッションのcwdからの相対パスのことがある
    [[ $file == /* ]] || file="${cwd%/}/$file"
    # 削除したファイルや移動元のパスは存在しないので飛ばす
    [[ -f $file ]] && files+=("$file")
done
