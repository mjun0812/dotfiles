#!/usr/bin/env zsh
# report-hook.shからsourceし、入力JSON (stdin) からagentの種類と編集後に現存するファイルの絶対パスを得る。
set -u

# Codexが適用したpatchはシェル経由でもapply_patchになる。Bashからの推測ではMarkdownを直さない。
fields=("${(@0)$(jq --raw-output0 '
    (.cwd // ""),
    (if .tool == "edit" or .tool == "write" or .tool == "patch" then "opencode"
     elif .tool_name == "Edit" or .tool_name == "Write" then "claude"
     elif .tool_name == "apply_patch" then "codex"
     else "" end),
    (if .result.metadata.files then .result.metadata.files[] | select(.status != "deleted") | .file
     elif (.tool_input.file_path // "") != "" then .tool_input.file_path
     else (.tool_input.command // "" | scan("(?m)^\\*\\*\\* (?:Add File|Update File|Move to): (.+)$")[])
     end)
')}")
cwd=$fields[1]
agent=$fields[2]
files=()

for file in "${(@)fields[3,-2]}"; do
    # apply_patchのパスはセッションのcwdからの相対パスのことがある
    [[ $file == /* ]] || file="${cwd%/}/$file"
    # 削除したファイルや移動元のパスは存在しないので飛ばす
    [[ -f $file ]] && files+=("$file")
done
