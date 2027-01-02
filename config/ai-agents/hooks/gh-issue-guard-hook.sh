#!/usr/bin/env zsh
# 他人が作成したIssueの本文保護と、CI監視コマンド(gh run watch・gh pr checksのwatch/ループ)の拒否を行う。
# botと作成者を確認できないIssue編集は通す。通常起動のgh-body-hook.shは同じ解析結果(files、inline)を校正にも使う。
set -u
source "${0:A:h}/hook-path.sh"

command -v jq >/dev/null 2>&1 || exit 0

input=$(cat)
# JSONのUnicodeエスケープでghが表現される場合は、復号してから判定する。
[[ $input == *gh* || $input == *'\u'* ]] || exit 0
fields=("${(@0)$(jq --raw-output0 '(.tool_input.command // ""), (.cwd // "")' <<<"$input")}")
cmd=$fields[1]
cwd=$fields[2]
[[ $cmd == *gh* ]] || exit 0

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

# コマンド置換($(…)と`…`)の中身も含めて走査し、gh run watch・gh pr checks --watch/-w・ループ/sleep/watch付きgh pr checksを検出する。
scan_gh_ci_watch() {
    local text=$1
    local raw_words=("${(z)text}")
    local n=${#raw_words} idx=1 at_cmd=1 raw w

    while ((idx <= n)); do
        raw=${raw_words[idx]}
        # シングルクォート単体の文字列はコマンド置換を展開しない。
        if [[ $raw != \'*\' && ($raw == *'$('* || $raw == *'`'*) ]]; then
            scan_cmd_subst "$raw"
            ((ci_watch_denied)) && return 0
        fi

        case $raw in
        ';' | '&&' | '||' | '|' | '|&' | '&' | '(' | '{' | $'\n')
            at_cmd=1
            ((idx++))
            continue
            ;;
        ')' | '}' | ';;' | ';&' | ';|')
            at_cmd=0
            ((idx++))
            continue
            ;;
        esac

        if ((! at_cmd)); then
            ((idx++))
            continue
        fi

        w=${(Q)raw}
        # 環境変数代入はコマンド開始位置を維持する。
        if [[ $raw =~ '^[A-Za-z_][A-Za-z0-9_]*=' ]]; then
            ((idx++))
            continue
        fi

        case $w in
        while | until)
            has_loop_or_sleep=1
            ((idx++))
            continue
            ;;
        for)
            has_loop_or_sleep=1
            at_cmd=0
            ((idx++))
            continue
            ;;
        if | elif | then | do | else | '!' | time | coproc)
            ((idx++))
            continue
            ;;
        done | fi | esac | in)
            at_cmd=0
            ((idx++))
            continue
            ;;
        command | builtin | nohup | rtk)
            ((idx++))
            while ((idx <= n)) && [[ ${raw_words[idx]} == -* ]]; do
                [[ ${raw_words[idx]} == -- ]] && ((idx++)) && break
                ((idx++))
            done
            continue
            ;;
        env)
            ((idx++))
            while ((idx <= n)); do
                case ${raw_words[idx]} in
                --) ((idx++)) && break ;;
                -u | -C | -S) ((idx += 2)) ;;
                -*) ((idx++)) ;;
                *=*) ((idx++)) ;;
                *) break ;;
                esac
            done
            continue
            ;;
        esac

        case ${w:t} in
        sleep)
            has_loop_or_sleep=1
            at_cmd=0
            ;;
        watch)
            has_loop_or_sleep=1
            ((idx++))
            local watch_args=() after_dd=0
            while ((idx <= n)); do
                raw=${raw_words[idx]}
                case $raw in
                ';' | '&&' | '||' | '|' | '|&' | '&' | '(' | ')' | '{' | '}' | $'\n') break ;;
                esac
                w=${(Q)raw}
                if ((! after_dd)); then
                    case $w in
                    --) after_dd=1 ;;
                    -n | --interval | -d | --differences)
                        [[ $w == (-n|--interval) ]] && ((idx++))
                        ;;
                    -*) ;;
                    *)
                        after_dd=1
                        watch_args+=("$w")
                        ;;
                    esac
                else
                    watch_args+=("$w")
                fi
                ((idx++))
            done
            if ((${#watch_args} == 1)); then
                scan_gh_ci_watch "${watch_args[1]}"
            elif ((${#watch_args} > 1)); then
                scan_gh_ci_watch "${(j: :)${(@q)watch_args}}"
            fi
            ((ci_watch_denied)) && return 0
            at_cmd=0
            continue
            ;;
        gh)
            ((idx++))
            local sub1="" sub2="" after_dd=0
            while ((idx <= n)); do
                raw=${raw_words[idx]}
                case $raw in
                ';' | '&&' | '||' | '|' | '|&' | '&' | '(' | ')' | '{' | '}' | $'\n') break ;;
                esac
                if [[ $raw != \'*\' && ($raw == *'$('* || $raw == *'`'*) ]]; then
                    scan_cmd_subst "$raw"
                    ((ci_watch_denied)) && return 0
                fi
                w=${(Q)raw}
                if [[ -z $sub1 || -z $sub2 ]]; then
                    case $w in
                    -R | --repo | --hostname)
                        ((idx += 2)); continue
                        ;;
                    -*)
                        ((idx++)); continue
                        ;;
                    esac
                    if [[ -z $sub1 ]]; then
                        sub1=$w
                    else
                        sub2=$w
                        if [[ $sub1 == run && $sub2 == watch ]]; then
                            ci_watch_denied=1
                            return 0
                        fi
                        [[ $sub1 == pr && $sub2 == checks ]] && has_pr_checks=1
                    fi
                elif [[ $sub1 == pr && $sub2 == checks ]]; then
                    if ((! after_dd)); then
                        case $w in
                        --) after_dd=1 ;;
                        --watch | --watch=true | -w)
                            ci_watch_denied=1
                            return 0
                            ;;
                        -R | --repo | -i | --interval | --json | -q | --jq | -t | --template)
                            ((idx++))
                            ;;
                        -*)
                            if [[ $w =~ '^-[A-Za-z]*w[A-Za-z]*$' ]]; then
                                ci_watch_denied=1
                                return 0
                            fi
                            ;;
                        esac
                    fi
                fi
                ((idx++))
            done
            at_cmd=0
            continue
            ;;
        *)
            at_cmd=0
            ;;
        esac
        ((idx++))
    done
}

# トークン内の未クォートまたはダブルクォート内の$(...)と`...`を取り出して再帰走査する。
scan_cmd_subst() {
    local s=$1 len=${#1} p=1 in_sq=0 in_dq=0 c inner depth start
    while ((p <= len)); do
        c=${s[p]}
        if ((in_sq)); then
            [[ $c == "'" ]] && in_sq=0
            ((p++))
            continue
        fi
        if [[ $c == '\' ]]; then
            ((p += 2))
            continue
        fi
        if [[ $c == "'" ]] && ((! in_dq)); then
            in_sq=1
            ((p++))
            continue
        fi
        if [[ $c == '"' ]]; then
            ((in_dq = ! in_dq))
            ((p++))
            continue
        fi
        if [[ $c == '$' && ${s[p + 1]-} == '(' ]]; then
            ((p += 2))
            start=$p
            depth=1
            local sq=0 dq=0
            while ((p <= len && depth > 0)); do
                c=${s[p]}
                if ((sq)); then
                    [[ $c == "'" ]] && sq=0
                elif [[ $c == '\' ]]; then
                    ((p++))
                elif [[ $c == "'" ]] && ((! dq)); then
                    sq=1
                elif [[ $c == '"' ]]; then
                    ((dq = ! dq))
                elif ((! dq)); then
                    [[ $c == '(' ]] && ((depth++))
                    [[ $c == ')' ]] && ((depth--))
                fi
                ((p++))
            done
            if ((depth == 0)); then
                inner=${s[start, p - 2]}
                scan_gh_ci_watch "$inner"
                ((ci_watch_denied)) && return 0
            fi
            continue
        fi
        if [[ $c == '`' ]]; then
            ((p++))
            start=$p
            while ((p <= len)) && [[ ${s[p]} != '`' ]]; do
                [[ ${s[p]} == '\' ]] && ((p++))
                ((p++))
            done
            if ((p <= len)); then
                inner=${s[start, p - 1]}
                scan_gh_ci_watch "$inner"
                ((ci_watch_denied)) && return 0
                ((p++))
            fi
            continue
        fi
        ((p++))
    done
}

if [[ $cmd == *watch* || $cmd == *checks* ]]; then
    ci_watch_denied=0 has_pr_checks=0 has_loop_or_sleep=0
    scan_gh_ci_watch "$cmd"
    if ((ci_watch_denied || (has_pr_checks && has_loop_or_sleep))); then
        deny "PRのCI完了待ちに gh run watch や gh pr checks のwatch・ループは使わないこと。API上限を節約するため、wait-ci <PRのURL> をバックグラウンドで1回実行し、終わるまで状態を確認しないこと。no checks reported で終わったときはチェックがまだ登録されていないので、少し待って実行し直すこと。"
    fi
fi

[[ ($cmd == *pr* || $cmd == *issue*) && $cmd == *-* ]] || exit 0

[[ -d $cwd ]] && cd "$cwd"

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
