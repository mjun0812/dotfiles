#!/usr/bin/env zsh
# Acceptance Criteriaが24件以下のspecについて、spec全体を表す1 taskのtasks.mdを書く。
# タイトルとDone whenはspec.md、Boundaryはspec.mdのOwns、Seamはdesign.mdのInterfaces & Seamsから写し、
# Acceptance Criteriaはspec.mdの文を変えずに写す。分解の判断は入らないので、書き換えによる食い違いが起きない。
# usage:
#   write_single_task.sh <spec-dir> [out-file]   # out-file省略時は<spec-dir>/tasks.md
# exit: 0 = 書いた、1 = このspecには使えない (理由をstderrに出す)、2 = 使い方の誤り
set -euo pipefail

(($# == 1 || $# == 2)) || {
    print -u2 "usage: ${0:t} <spec-dir> [out-file]"
    exit 2
}
me=${0:t}
dir=${1%/}
out=${2:-$dir/tasks.md}
max=24

refuse() {
    print -u2 "$me: $1"
    exit 1
}

[[ -f $dir/spec.md ]] || refuse "$dir/spec.md が無い"
[[ -f $dir/design.md ]] || refuse "$dir/design.md が無い"
# 既存のtasks.mdには実装側の進捗とRun Logがあるので、上書きしない
[[ ! -e $out ]] || refuse "$out が既にある (更新はmjun-to-tasksで行う)"

# spec.mdの節の本文。見出しの次の行から、同じ深さ以上の次の見出しの前まで
section() {
    awk -v h="$2" '
        $0 == h { on = 1; depth = index(h, " ") - 1; next }
        on && /^#+ / && index($0, " ") - 1 <= depth { exit }
        on' "$1"
}

title=$(awk '/^# / { print substr($0, 3); exit }' "$dir/spec.md")
[[ -n $title ]] || refuse "$dir/spec.md にH1のタイトルが無い"

goal=$(section "$dir/spec.md" "## Goal" | awk 'NF { printf "%s%s", sep, $0; sep = " " }')
[[ -n $goal ]] || refuse "$dir/spec.md に ## Goal が無い"

# Acceptance Criteriaは、項目の行とその続きの行 (字下げされた行) を写す。節の中の小見出しと地の文は写さない
criteria=$(section "$dir/spec.md" "## Acceptance Criteria" | awk '
    /^- \[[ x]\] / { print "- [ ] " substr($0, 7); item = 1; next }
    /^[ \t]+[^ \t]/ && item { print; next }
    { item = 0 }')
count=$(print -r -- "$criteria" | grep -c '^- \[ \] ' || true)
((count >= 1)) || refuse "$dir/spec.md のAcceptance Criteriaに項目が無い"
((count <= max)) || refuse "Acceptance Criteriaが ${count} 件で、${max} 件を超える (mjun-to-tasksで分ける)"

boundary=$(section "$dir/spec.md" "### Owns" | awk '/^- / { printf "%s%s", sep, substr($0, 3); sep = ", " }')
[[ -n $boundary ]] || boundary=$title

# Seamは、各項目の最初のbacktickの中身を名前として取る
seam=$(section "$dir/design.md" "## Interfaces & Seams" | awk '
    /^- / && match($0, /`[^`]+`/) { printf "%s%s", sep, substr($0, RSTART + 1, RLENGTH - 2); sep = ", " }')
[[ -n $seam ]] || seam="design.mdのInterfaces & Seamsに項目が無い"

{
    print -r -- "## T-001: $title"
    print
    print -r -- "- Status: ready"
    print -r -- "- Boundary: $boundary"
    print -r -- "- Blocked by: none"
    print -r -- "- Done when: $goal"
    print -r -- "- Seam: $seam"
    print
    print -r -- "### Acceptance Criteria"
    print
    print -r -- "$criteria"
    print
    print -r -- "## Implementation Notes"
    print
    print -r -- "## Run Log"
} >"$out"
print -r -- "$out: T-001 (Acceptance Criteria ${count} 件)"
