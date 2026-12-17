#!/usr/bin/env zsh
# shell toolの出力に現れた、ローカルのzsh設定がexportした変数の値を *** に置き換えてagentへ返す。
# 変数名は環境変数ZSHRC_LOCAL_VARS (空白区切り) から読み、値はこのscriptの環境から読む。
# 12文字以上の値はどこに現れても伏せ、12文字未満の値は一般的な文字列と区別できないのでNAME=値の形のときだけ伏せる。

set -u
source "${0:A:h}/hook-path.sh"

command -v jq >/dev/null 2>&1 || exit 0
[[ -n ${ZSHRC_LOCAL_VARS:-} ]] || exit 0

# 値をjqへ渡すとargvに載るので、jqが環境変数から直接読む
jq -c --arg names "$ZSHRC_LOCAL_VARS" --arg client "${1:-claude}" '
    [$names | split(" ")[] | select(. != "") | {name: ., value: ($ENV[.] // "")} | select(.value != "")] as $vars
    # ある値が別の値を含むとき、短いほうが先に伏せられて残りの文字が出力に残らないよう、長い文字列から伏せる
    | ([$vars[]
        | if (.value | length) >= 12 then [.value, "***"]
          else (.name + "=") as $name | ("", "'"'"'", "\"") as $quote
            | [$name + $quote + .value + $quote, $name + $quote + "***" + $quote]
          end]
        | sort_by(.[0] | -length)) as $rules
    | .tool_response as $response
    | select($response != null)
    | ($response | walk(if type == "string" then reduce $rules[] as $rule (.; split($rule[0]) | join($rule[1])) else . end)) as $masked
    | select($masked != $response)
    | if $client == "codex" then
        {decision: "block", reason: (if $masked | type == "string" then $masked else $masked | tojson end)}
      else
        {hookSpecificOutput: {hookEventName: "PostToolUse", updatedToolOutput: $masked}}
      end
'
