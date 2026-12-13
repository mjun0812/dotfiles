# 操作環境

- 日本語で応答し、時刻は日本時間(JST)で伝える。
- ログインが必要な操作やユーザーのChromeを使う操作にはplaywriter、それ以外のブラウザ操作にはagent-browserを使う。
- デスクトップ操作にはmacOSでcua-driver、Linuxでagent-desktopを使う。
- 端末の指定がない場合は`HERDR_ENV=1`ならHerdr、`REX_BLOCK`があればRex、それ以外は`TERM_PROGRAM`に従ってWezTermかGhosttyを使う。操作先を特定できなければユーザーに確認する。
