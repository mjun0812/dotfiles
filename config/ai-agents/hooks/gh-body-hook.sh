#!/usr/bin/env zsh
# 他人のIssueでは校正前に終了し、--body-fileの内容にも触れない。
source "${0:A:h}/gh-issue-guard-hook.sh"

min_bytes=300
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# 検査する本文を"表示名<TAB>ファイル"で集める
targets=() dynamic=0
for f in $files; do
    if [[ $f == - ]]; then
        dynamic=1
    elif [[ -f $f ]]; then
        targets+=("$f"$'\t'"$f")
    fi
done
n=0
for body in $inline; do
    if [[ $body == *'$('* || $body == *'`'* ]]; then
        dynamic=1
    else
        ((n++))
        print -r -- "$body" >"$tmp/inline$n.md"
        targets+=("--body ($n)"$'\t'"$tmp/inline$n.md")
    fi
done
((dynamic)) && deny 'PR・Issueの本文は、`$(...)` や標準入力ではなく、.mdファイルに書いて --body-file で渡すこと。'

findings=() bodies=() inline_fix=0
for target in $targets; do
    label=${target%%$'\t'*} file=${target#*$'\t'}
    (($(wc -c <"$file") >= min_bytes)) || continue
    # 本文のファイルがあるリポジトリのプロジェクト設定を使わず、共通設定だけで校正する。
    # 日本語以外と判定した本文 (英語のPRやIssue、その中の英語の段落) は直さず、指摘もしない
    cp -- "$file" "$tmp/body.md" || continue
    if jafix fix --skip-non-japanese -- "$tmp/body.md" >/dev/null 2>&1 && ! cmp -s -- "$file" "$tmp/body.md"; then
        if [[ $file == "$tmp"/inline*.md ]]; then
            inline_fix=1
        elif ! cp -- "$tmp/body.md" "$file" 2>/dev/null; then
            cp -- "$file" "$tmp/body.md" || continue
        fi
    fi
    bodies+=("$(<"$tmp/body.md")")
    out=$(jafix check --skip-non-japanese --output-format json "$tmp/body.md" 2>/dev/null)
    findings+=("${(@f)$(jq -r --arg label "$label" '.findings[] | "\($label):\(.line):\(.column): [\(.rule_ids | join(", "))] \(.message | gsub("\n"; " "))"' <<<"$out" 2>/dev/null)}")
done
((inline_fix)) && deny 'jafixで自動修正できる箇所があります。本文を.mdファイルに書き、--body-fileで渡してください。'
findings=(${findings:#})
((${#findings})) || exit 0

# 同じ本文で再実行されたら、指摘を承知のうえで送るものとして通す
state="${TMPDIR:-/tmp}/gh-body-jafix"
mkdir -p "$state"
key=$(print -rl -- $bodies | cksum | tr ' ' '-')
[[ -e $state/$key ]] && exit 0
: >"$state/$key"

deny "本文にjafixの指摘がある。指摘箇所を文意を保ったまま書き直してから再実行すること。指摘が誤りなら、同じ本文のまま再実行すれば通る。"$'\n'"${(F)findings}"
