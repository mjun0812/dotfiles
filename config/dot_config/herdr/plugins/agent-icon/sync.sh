#!/usr/bin/env zsh
set -euo pipefail

# agentのpaneの表示名を、Nerd Fontのアイコン付きの名前にする。
# アイコンはNerd Fonts 3.5のglyphで、claudeはcod-claudeを使う。ほかのagentには
# 専用のアイコンが無いので、codexはOpenAIのロゴ (cod-openai)、agyはGoogleのロゴ
# (md-google)、opencodeはcod-terminal、piはmd-piを当てる。
# --agentで種類を指定しておくと、paneのagentが別の種類に変わった時点で表示名が元に戻る。

herdr_bin="${HERDR_BIN_PATH:-herdr}"
typeset -A icons=(
    claude $''
    codex $''
    opencode $''
    agy $'󰊭'
    pi $'󰏿'
)

"$herdr_bin" pane list |
    jq -r '.result.panes[] | "\(.pane_id)\u001f\(.agent)"' |
    while IFS=$'\037' read -r pane_id agent; do
        ((${+icons[$agent]})) || continue
        "$herdr_bin" pane report-metadata "$pane_id" --source agent-icon --agent "$agent" --display-agent "${icons[$agent]} $agent" >/dev/null
    done
