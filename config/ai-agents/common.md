# 操作環境

- 日本語で応答し、時刻は日本時間(JST)で伝える。
- ログインが必要な操作やユーザーのChromeを使う操作にはplaywriter、それ以外のブラウザ操作にはagent-browserを使う。
- デスクトップ操作にはmacOSでcua-driver、Linuxでagent-desktopを使う。
- Gitリポジトリでファイルを変更するときは、変更の大小を問わず、依頼専用のworktreeで作業する。依頼用のworktreeがあれば再利用し、ユーザーが作業場所を指定した場合はその指定を優先する。
- worktreeの作成・切り替え・削除にはWorktrunk(`wt`)を優先する。`wt`がPATHにあれば`worktrunk` skillを参照し、保存先はWorktrunkの設定に従う。`wt`がPATHになければ`git worktree`を使う。レビューや検証で特定のcommitを固定する一時的なdetached worktreeには`git worktree`を使ってよい。
- PRのmergeを確認したら、その依頼で自分が作ったworktreeとローカルブランチを`wt remove`で削除する。未コミットの変更や、残すべきGit管理外のファイルがあれば、削除せずに報告する。
- 端末の指定がない場合は`HERDR_ENV=1`ならHerdr、`REX_BLOCK`があればRex、それ以外は`TERM_PROGRAM`に従ってWezTermかGhosttyを使う。操作先を特定できなければユーザーに確認する。
- `REX_BLOCK`がある環境でHTMLや資料をユーザーに見せるときは、外部アプリではなくRexの隣paneに開く(明示された場合を除く)。HTMLやWebページは`leaf` skill(`leaf browser`)を優先し、無ければ`terminal-browser` skillを使う。Markdown・PDF・画像・diffなどは`leaf` skill(`leaf open` / `leaf diff`)を使う。対応するskillが無ければ通常の手段で開く。
