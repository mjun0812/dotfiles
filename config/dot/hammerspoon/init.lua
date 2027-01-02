-- コマンドライン(`hs` CLI)からHammerspoonを操作できるようにIPCを有効化する。
-- これによりターミナルから`hs -c "hs.reload()"`等でリロードや実行が可能になる。
require("hs.ipc")

require("workspace-hud") -- hammerspoon://workspace-hudでworkspace番号をHUD表示
