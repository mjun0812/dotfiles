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

# shfmtのASTから、gh run watch・gh pr checks --watch・ループ/sleep/watch付きgh pr checksを検出する。
# 第2引数が1のときは、watchの配下として単発のgh pr checksも拒否する。
check_gh_ci_watch() {
    local text=$1 in_loop=${2:-0} tree events event init_loop=false
    ((in_loop)) && init_loop=true
    tree=$(shfmt -ln zsh --to-json 2>/dev/null <<<"$text" || shfmt -ln bash --to-json 2>/dev/null <<<"$text") || return 0

    events=("${(@0)$(jq --raw-output0 --argjson init_loop "$init_loop" '
        def unescape_lit: gsub("\\\\(?<c>.)"; "\(.c)");
        def unescape_dq: gsub("\\\\(?<c>[\"$`\\\\])"; "\(.c)");
        # 静的文字は復元し、変数展開やコマンド置換は非英字のプレースホルダにして静的接頭辞を保つ。
        def word_str:
            (.Parts // []) | map(
                if .Type == "Lit" then (.Value | unescape_lit)
                elif .Type == "SglQuoted" then .Value
                elif .Type == "DblQuoted" then
                    (.Parts // []) | map(
                        if .Type == "Lit" then (.Value | unescape_dq)
                        else "\u0001" end
                    ) | join("")
                else "\u0001" end
            ) | join("");

        def skip_assigns:
            if length > 0 and (.[0] | type == "string") and (.[0] | test("^[A-Za-z_][A-Za-z0-9_]*=")) then
                .[1:] | skip_assigns
            else . end;

        def skip_opts($val_flags; $skip_assign):
            if length == 0 then []
            elif .[0] == "--" then .[1:]
            elif $skip_assign and (.[0] | type == "string") and (.[0] | test("^[A-Za-z_][A-Za-z0-9_]*=")) then
                .[1:] | skip_opts($val_flags; $skip_assign)
            elif (.[0] | type == "string") and (.[0] | startswith("-")) then
                .[0] as $cur
                | if ($val_flags | index($cur)) then .[2:] | skip_opts($val_flags; $skip_assign)
                  else .[1:] | skip_opts($val_flags; $skip_assign) end
            else . end;

        def skip_command_opts:
            if length == 0 then []
            elif .[0] == "--" then .[1:]
            elif (.[0] | type == "string") and (.[0] | startswith("-")) then
                # command -v / -V は探索のみで実行しない
                if (.[0] | test("^-[A-Za-z]*[vV]")) then []
                else .[1:] | skip_command_opts end
            else . end;

        # ラッパーを剥がし、シェル関数を呼ばない外部実行経由かも返す。
        def unwrap_cmd($ext):
            if length == 0 or (.[0] | type != "string") then {cmd: ., external: $ext}
            else
                (.[0] | sub("^.*/"; "")) as $base
                | if $base == "command" then .[1:] | skip_command_opts | unwrap_cmd(true)
                  elif $base == "builtin" then .[1:] | skip_opts([]; false) | unwrap_cmd(true)
                  elif $base == "nohup" or $base == "rtk" then
                      .[1:] | skip_opts([]; false) | unwrap_cmd(true)
                  elif $base == "env" then
                      .[1:] | skip_opts(["-u", "-C", "-S", "--unset", "--chdir", "--split-string"]; true) | skip_assigns | unwrap_cmd(true)
                  elif $base == "timeout" or $base == "gtimeout" then
                      (.[1:] | skip_opts(["-k", "--kill-after", "-s", "--signal"]; false)) as $rest
                      | if ($rest | length) >= 2 then $rest[1:] | unwrap_cmd(true) else {cmd: [], external: true} end
                  else {cmd: ., external: $ext} end
            end;

        def gh_class:
            reduce .[1:][] as $arg (
                {sub1: null, sub2: null, skip: false, after_dd: false, watch: false};
                if .skip then .skip = false
                elif .sub1 == null or .sub2 == null then
                    if $arg == "-R" or $arg == "--repo" or $arg == "--hostname" then .skip = true
                    elif ($arg | type == "string") and (($arg | startswith("-")) or ($arg | contains("\u0001"))) then .
                    elif .sub1 == null then .sub1 = $arg
                    else .sub2 = $arg end
                elif .sub1 == "pr" and .sub2 == "checks" and (.after_dd | not) then
                    if $arg == "--" then .after_dd = true
                    elif $arg == "--watch" or (($arg | type == "string") and ($arg | test("^--watch=(1|t|T|true|TRUE|True)$"))) then .watch = true
                    elif $arg == "-R" or $arg == "--repo" or $arg == "-i" or $arg == "--interval" or $arg == "--json" or $arg == "-q" or $arg == "--jq" or $arg == "-t" or $arg == "--template" then .skip = true
                    else . end
                else . end
            )
            | if .sub1 == "run" and .sub2 == "watch" then "deny"
              elif .sub1 == "pr" and .sub2 == "checks" then
                  if .watch then "deny" else "pr_checks" end
              else empty end;

        def watch_cmd_args:
            reduce .[1:][] as $arg (
                {skip: false, started: false, out: []};
                if .skip then .skip = false
                elif .started then .out += [($arg | gsub("\u0001"; "_"))]
                elif $arg == "--" then .started = true
                elif $arg == "-n" or $arg == "--interval" then .skip = true
                elif ($arg | type == "string") and ($arg | startswith("-")) then .
                else .started = true | .out += [($arg | gsub("\u0001"; "_"))] end
            ) | .out;

        def func_names: [(.Name? // empty), ((.Names // [])[]) | .Value // empty];

        def collect_fn_calls:
            if type == "object" then
                # 内側の関数定義は定義するだけで実行しないので辿らない。
                if .Type == "FuncDecl" then empty
                elif .Type == "CallExpr" then
                    (
                        ((.Args // []) | map(word_str) | unwrap_cmd(false)) as $u
                        | $u.cmd as $c
                        | if ($c | length) > 0 and ($c[0] | type == "string") then
                            ($c[0] | sub("^.*/"; "")) as $base
                            | if $base == "gh" then
                                ($c | gh_class) | if . == "pr_checks" then {pr_checks: true} else empty end
                              elif ($u.external | not) and ($c[0] | contains("/") | not) then
                                {call: $base}
                              else empty end
                          else empty end
                    ),
                    (.[] | collect_fn_calls)
                else .[] | collect_fn_calls end
            elif type == "array" then .[] | collect_fn_calls
            else empty end;

        ([.. | objects | select(.Type == "FuncDecl") |
            ([.Body | collect_fn_calls]) as $cs |
            func_names[] as $fn |
            {name: $fn, direct: any($cs[]; .pr_checks == true), calls: ([$cs[].call? // empty] | unique)}
        ]) as $fn_defs
        | ({set: ([$fn_defs[] | select(.direct) | .name] | unique), prev: -1}
           | until((.set | length) == .prev;
               .set as $cur
               | .prev = ($cur | length)
               | .set = (($cur + [$fn_defs[] | select(any(.calls[]; . as $c | ($cur | index($c)) != null)) | .name]) | unique)
           )
           | .set) as $check_fns
        | def walk_ast($in_loop):
            if type == "object" then
                if .Type == "WhileClause" or .Type == "ForClause" or .Type == "RepeatClause" then
                    .[] | walk_ast(true)
                elif .Type == "CallExpr" then
                    (
                        ((.Args // []) | map(word_str) | unwrap_cmd(false)) as $u
                        | $u.cmd as $c
                        | if ($c | length) > 0 and ($c[0] | type == "string") then
                            ($c[0] | sub("^.*/"; "")) as $base
                            | if $base == "gh" then
                                ($c | gh_class) | if . == "pr_checks" and $in_loop then "deny" else . end
                              elif ($u.external | not) and ($c[0] | contains("/") | not) and (($check_fns | index($base)) != null) then
                                if $in_loop then "deny" else "pr_checks" end
                              elif $base == "sleep" then "sleep"
                              elif $base == "watch" then
                                  ($c | watch_cmd_args) as $wargs
                                  | if ($wargs | length) == 1 then "watch:" + $wargs[0]
                                    elif ($wargs | length) > 1 then "watch:" + ($wargs | map(@sh) | join(" "))
                                    else empty end
                              else empty end
                          else empty end
                    ),
                    (.[] | walk_ast($in_loop))
                else
                    .[] | walk_ast($in_loop)
                end
            elif type == "array" then
                .[] | walk_ast($in_loop)
            else empty end;

        [walk_ast($init_loop)] as $events
        | if ($events | index("deny")) or (($events | index("pr_checks")) and ($events | index("sleep"))) then
            "deny"
          else
            $events[] | select(startswith("watch:"))
          end
    ' <<<"$tree" 2>/dev/null)}") || return 0

    for event in $events; do
        [[ -n $event ]] || continue
        if [[ $event == deny ]]; then
            return 1
        elif [[ $event == watch:* ]]; then
            check_gh_ci_watch "${event#watch:}" 1 || return 1
        fi
    done
    return 0
}

if [[ $cmd == *watch* || $cmd == *checks* ]] && command -v shfmt >/dev/null 2>&1; then
    if ! check_gh_ci_watch "$cmd" 0; then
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
