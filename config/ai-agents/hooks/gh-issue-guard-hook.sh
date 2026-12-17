#!/usr/bin/env zsh
# 他人が作成したIssueの本文だけを保護する。botと作成者を確認できない場合は通す。
# 通常起動のgh-body-hook.shは同じ解析結果(files、inline)を校正にも使う。
set -u
source "${0:A:h}/hook-path.sh"

command -v jq >/dev/null 2>&1 || exit 0

input=$(cat)
# JSONのUnicodeエスケープでghが表現される場合は、復号してから判定する。
[[ $input == *gh* || $input == *'\u'* ]] || exit 0
fields=("${(@0)$(jq --raw-output0 '(.tool_input.command // ""), (.cwd // "")' <<<"$input")}")
cmd=$fields[1]
cwd=$fields[2]
[[ $cmd == *gh* && ($cmd == *pr* || $cmd == *issue*) && $cmd == *-* ]] || exit 0

[[ -d $cwd ]] && cd "$cwd"

deny() {
    jq -n --arg reason "$1" '{
        hookSpecificOutput: {
            hookEventName: "PreToolUse",
            permissionDecision: "deny",
            permissionDecisionReason: $reason
        }
    }'
    exit 0
}

# shellの単語に分け (z)、引用符を外す (Q)。`;` `&&` `|`などの区切りも1つの単語になる
words=("${(@Q)${(z)cmd}}")
files=() inline=() edited_issues=()
i=1
while ((i <= ${#words})); do
    if [[ ${words[i]:t} == gh && (${words[i + 1]-} == pr && ${words[i + 2]-} == (create|edit|comment|review) ||
        ${words[i + 1]-} == issue && ${words[i + 2]-} == (create|edit|comment)) ]]; then
        [[ ${words[i + 1]} == issue && ${words[i + 2]} == edit ]] && issue_edit=1 || issue_edit=0
        ((i += 3))
        body=0 repo="" issues=()
        while ((i <= ${#words})); do
            w=${words[i]}
            case $w in
            ';' | '&&' | '||' | '|' | '&' | '(' | ')') break ;;
            -F | --body-file) body=1 && files+=("${words[i + 1]-}") && ((i++)) ;;
            --body-file=*) body=1 && files+=("${w#--body-file=}") ;;
            -b | --body) body=1 && inline+=("${words[i + 1]-}") && ((i++)) ;;
            --body=*) body=1 && inline+=("${w#--body=}") ;;
            -R | --repo) repo=${words[i + 1]-} && ((i++)) ;;
            --repo=*) repo=${w#--repo=} ;;
            --remove-milestone) ;;
            # gh issue editの残りのflagは値を1つ取る (--add-label、-tなど)。
            # 他のsubcommandには値を取らないflag (--draftなど) があるので、次の単語を飛ばさない
            -?*) ((issue_edit)) && [[ $w != --*=* ]] && ((i++)) ;;
            *) ((issue_edit)) && issues+=("$w") ;;
            esac
            ((i++))
        done
        ((issue_edit && body)) && for issue in $issues; do edited_issues+=("$issue"$'\t'"$repo"); done
    fi
    ((i++))
done
((${#files} + ${#inline})) || exit 0

if ((${#edited_issues})); then
    gh=$(command -v gh 2>/dev/null || mise which gh 2>/dev/null)
    me=$([[ -n $gh ]] && "$gh" api user --jq .login 2>/dev/null)
    [[ -n $me ]] || edited_issues=()
    for target in $edited_issues; do
        issue=${target%%$'\t'*} repo=${target#*$'\t'}
        args=(issue view "$issue" --json author --jq '.author | "\(.login)\t\(.is_bot)"')
        [[ -n $repo ]] && args+=(-R "$repo")
        author=$("$gh" $args 2>/dev/null) || continue
        login=${author%%$'\t'*} is_bot=${author#*$'\t'}
        [[ -n $login && $login != "$me" && $is_bot != true ]] || continue
        deny "他人 (@$login) が作成したIssue $issue の本文は書き換えないこと。追記や提案は gh issue comment でコメントとして投稿すること。本文の変更がどうしても必要なら、ユーザーに手作業を依頼すること。"
    done
fi
