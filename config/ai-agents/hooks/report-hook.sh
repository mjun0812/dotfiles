#!/usr/bin/env zsh
# agentが編集したファイルのうち、今回変わった行を校正し、残った指摘をagentへ返すPostToolUse hook。
# Markdownはjafixが編集イベントから対象行を決め、自動修正後の指摘を返す。
# シェルスクリプトはHEADとの差分(未追跡なら全行)をshellcheckと他言語の埋め込み検査にかける。
# shellcheckはzshに対応していないので、zshでは埋め込みだけを調べる。
# 指摘があるときはstderrに書いてexit 2で終える (Claude Code・Codexともにagentへのフィードバックになる)。
# OpenCodeのplugin (config/ai-agents/opencode/plugins/shared-hooks) もedit・write・patchの成功後に呼び、stderrをtoolの結果へ足す。
# jafix・shellcheckが無い・失敗した場合は、その検査だけ飛ばしてagentを止めない。

set -u
source "${0:A:h}/hook-path.sh"

# 通常のBash実行には編集対象がない。エスケープされたキーや見出しはjqで判定する。
input=$(cat)
[[ $input == *metadata* || $input == *file_path* || $input == *'*** '* || $input == *'\u'* ]] || exit 0

command -v jq >/dev/null 2>&1 || exit 0

# 処理系の直後 (他のoptionの後でもよい) に-c / -eが来るか、heredocを渡す行。
# perlはsedの代わりの置換に使うことが多いので含めない
interp='(^|[^[:alnum:]_.-])(python3?|node|bun|deno|ruby)([[:space:]]+-[^[:space:]]*)*'
embedded="${interp}[[:space:]]+-[ce]([[:space:]]|\$)|${interp}[[:space:]]*<<"

source "${0:A:h}/edited-files.sh" <<<"$input"
# 1つのpatchで複数ファイルを直しても、イベントは一度だけ渡す。
markdown=""
if [[ -n $agent && ${files[(I)*.md]} != 0 ]] && command -v jafix >/dev/null 2>&1; then
    markdown=$(jafix hook "$agent" --exclude-dir .mjun <<<"$input" 2>&1)
    (($? == 2)) || markdown=""
fi

report=()
for file in "${files[@]}"; do
    # "行番号<TAB>指摘"を1件1行で集め、変わった行のものだけ残す
    findings=()
    [[ $file == *.(sh|bash|zsh) ]] || continue
    read -r shebang <"$file"
    if [[ $file != *.zsh && $shebang != *zsh* ]] && command -v shellcheck >/dev/null 2>&1; then
        findings=("${(@f)$(shellcheck -f json1 "$file" 2>/dev/null |
            jq -r --arg file "$file" '.comments[] | "\(.line)\t\($file):\(.line):\(.column): \(.message) [SC\(.code)]"')}")
    fi
    for line in ${(f)"$(grep -nE "$embedded" "$file" | grep -vE '^[0-9]+:[[:space:]]*#' | cut -d: -f1)"}; do
        findings+=("$line"$'\t'"$file:$line: 他の言語のコードをべた書きしている。別ファイルのスクリプトにして呼び出すこと")
    done

    # 変わった行の範囲を{s: 開始行, n: 行数}の配列にする。nullは全行
    ranges=null
    if git -C "${file:h}" ls-files --error-unmatch -- "$file" >/dev/null 2>&1 &&
        git -C "${file:h}" rev-parse -q --verify HEAD >/dev/null; then
        # hunk見出し"@@ -a,b +c,d @@"の新しい側 (c,d) を取り出す。dが無ければ1行、0なら削除だけ
        ranges=$(git -C "${file:h}" --no-pager diff --no-ext-diff --no-color -U0 HEAD -- "$file" |
            sed -nE 's/^@@ -[0-9,]+ \+([0-9]+)(,([0-9]+))? @@.*/\1 \3/p' |
            jq -Rn '[inputs | split(" ") | {s: (.[0] | tonumber), n: (if .[1] == "" then 1 else (.[1] | tonumber) end)}]')
    fi

    found=$(print -rl -- "${findings[@]}" | jq -Rr --argjson ranges "$ranges" '
        select(. != "") | split("\t") as [$l, $msg] | ($l | tonumber) as $l
        | select($ranges == null or ($ranges | any($l >= .s and $l < .s + .n)))
        | $msg')
    [[ -n $found ]] && report+=("$found")
done

[[ -n $markdown || ${#report[@]} -gt 0 ]] || exit 0
[[ -n $markdown ]] && print -r -- "$markdown" >&2
if ((${#report[@]})); then
    print -rl -- "今回編集した行に指摘があります。修正してください。" "${report[@]}" >&2
fi
exit 2
