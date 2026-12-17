#!/usr/bin/env zsh
# mjun-orchestrateのworkerのsessionを見分ける。workerの状態はorchestratorが受け取ってユーザーへ伝えるので、
# 呼び出し元は、workerのsessionではユーザーへの通知を出さない。workerごとに通知が出ると、同じことが何重にも届く。
# notify-claude-hook.sh、notify-codex-hook.sh、notify-agy-hook.shが、hookの入力JSONをstdinに渡して呼ぶ。
# OpenCodeには設定ファイルに書くhookが無いので、通知pluginが同じ形のJSONを渡して呼ぶ。
# pluginは端末のプロセスで動くので、MJUN_ORCH_WORKERがある端末でだけ呼ぶ。
#
# workerかどうかは、orchestratorが送った依頼の本文で見分ける。本文には報告ファイルのパスを指定する文があり
# (mjun0812/skillsのskills/mjun/mjun-orchestrate/templates/worker-prompt.md)、UserPromptSubmitでそれを見つけたsessionを記録する。
# 環境変数は使えない。Codexは共有のdaemonでhookを動かすので、paneに付けた変数がhookに届かない。
# 記録の中身は報告ファイルのパスで、orch-worker-activity.shとCodexのstatus lineも読む。
#
# orchestratorへは何も送らない。orchestratorは、workerの状態の変化をHerdrかRexで待ち、報告ファイルを読む。
# orchestratorのpaneへ文字を打ち込むと、ユーザーが入力欄に書きかけていた文とつながって送信される。
#
# usage: orch-worker-report.sh <event> <hookの入力JSON
# exit: 0 = workerのsession、1 = workerではない

source "${0:A:h}/hook-path.sh"

fields=("${(@0)$(jq --raw-output0 '(.session_id // ""), (.prompt // "")' 2>/dev/null)}")
session=$fields[1]
[[ $session =~ '^[[:alnum:]_-]+$' ]] || exit 1
mark=${TMPDIR:-/tmp}/mjun-orch-worker-$session

if [[ $1 == turn_start ]]; then
    prompt=$fields[2]
    [[ $prompt =~ 'Write your report to (/[^ ]+/\.mjun/orchestrate/[^ ]+\.md) when you finish' ]] &&
        print -r -- $match[1] >$mark
fi
[[ -f $mark ]]
