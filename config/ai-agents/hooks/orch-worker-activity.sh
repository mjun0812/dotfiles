#!/usr/bin/env zsh
# mjun-orchestrateのworkerが呼ぶtoolを、報告ファイルと同じdirの <slug>.activity へ1行で書く。
# orchestratorの画面 (Claude Codeのmod orch-workers、OpenCodeのplugin orch-workers、Codexのstatus line) は、
# mjun-orchestrateのstatus.shを通して、この1行をworkerの直近の動作として出す。
# workerかどうかは、orch-worker-report.shが書いた目印 (中身は報告ファイルのパス) で見分ける。
# Claude CodeとCodexはPreToolUseから、OpenCodeはplugin shared-hooksから、hookの入力JSONをstdinに渡して呼ぶ。
#
# usage: orch-worker-activity.sh <hookの入力JSON

source "${0:A:h}/hook-path.sh"

# 終了済みのworkerの目印も残るため、このsessionの目印だけを見る。
# 書き込み先の決定には従来どおりjqで復号したトップレベルのIDを使う。
input=$(cat)
id_pattern='"(session_id|conversationId)"[[:space:]]*:[[:space:]]*"([[:alnum:]_-]+)"'
if [[ $input =~ $id_pattern ]]; then
    session=$match[2]
    [[ -f ${TMPDIR:-/tmp}/mjun-orch-worker-$session || ${input#*"$MATCH"} =~ $id_pattern ]] || exit 0
fi

# 1行目にsession、2行目に表示する1行を出す。patchは本文の代わりに触るファイルのパスを並べる
lines=("${(@f)$(jq -r '
    def summary:
        if startswith("*** Begin Patch") then
            [scan("(?m)^\\*\\*\\* (?:Add|Update|Delete) File: (.+)$")[0]] | join(", ")
        else
            gsub("\\s+"; " ") | ltrimstr(" ") | .[:200] | rtrimstr(" ")
        end;
    if .toolCall then {session_id: .conversationId, tool_name: .toolCall.name, tool_input: .toolCall.args} else . end
    | ([.tool_input[]? | strings][0] // "" | summary) as $input
    | .session_id // "", .tool_name + (if $input == "" then "" else ": " + $input end)
' <<<"$input" 2>/dev/null)}")
session=$lines[1]
[[ $session =~ '^[[:alnum:]_-]+$' ]] || exit 0
mark=${TMPDIR:-/tmp}/mjun-orch-worker-$session
[[ -f $mark ]] || exit 0

report=$(<$mark)
tmp=${report:r}.activity.$$
print -r -- $lines[2] >$tmp
mv -f $tmp ${report:r}.activity
exit 0
