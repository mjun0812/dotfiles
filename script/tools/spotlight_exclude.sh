#!/usr/bin/env zsh
set -euo pipefail

# Spotlightの「検索のプライバシー」に載せるフォルダ。アプリが書き換え続けるだけで、Spotlightでは探さないものを入れる。
# Application SupportやGroup Containersを丸ごと入れると、OutlookやMailの検索が止まる
EXCLUDES=(
    "$HOME/go"
    "$HOME/Library/Application Support/Notion/Partitions"
    "$HOME/Library/Application Support/Google/Chrome"
    "$HOME/Library/Application Support/MobileSync/Backup"
    "$HOME/Library/Application Support/discord"
)

# システム設定が除外リストを保存するファイル。rootしか読めず、書き換える公式のCLIは無い
PLIST=/System/Volumes/Data/.Spotlight-V100/VolumeConfiguration.plist

work=$(mktemp)
trap 'rm -f "$work"' EXIT

if ! sudo cat "$PLIST" >"$work"; then
    echo "Cannot read $PLIST. On 'Operation not permitted', grant Full Disk Access to this terminal and restart it." >&2
    exit 1
fi

plutil -extract Exclusions json -o /dev/null "$work" 2>/dev/null || plutil -insert Exclusions -array "$work"
# システム設定で追加した項目は、/System/Volumes/Data付きや末尾スラッシュ付きで入ることがある
current=$(plutil -extract Exclusions json -o - "$work" | jq -r '.[] | sub("^/System/Volumes/Data"; "") | sub("/$"; "")')

added=0
for dir in $EXCLUDES; do
    if [[ ! -d $dir ]]; then
        echo "skip (not found): $dir"
        continue
    fi
    if print -r -- "$current" | grep -qxF -- "$dir"; then
        echo "already excluded: $dir"
        continue
    fi
    plutil -insert Exclusions -string "$dir" -append "$work"
    echo "excluded: $dir"
    added=1
done

((added)) || exit 0
# cpで上書きして、元のファイルの所有者と権限を保つ
sudo cp "$work" "$PLIST"
# 書き換えたリストは、mdsを起動し直すと読み込まれる。mdsはlaunchdがすぐ起動し直す
sudo killall mds
echo "Restarted Spotlight. Removing the excluded folders from the index takes a few minutes."
