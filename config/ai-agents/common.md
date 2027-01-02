# 操作環境

- 日本語で応答し、時刻は日本時間(JST)で伝える。
- ブラウザ操作は、ログイン必須やユーザーのChrome操作に`playwriter` skill、それ以外に`agent-browser` skillを使う。
- デスクトップ操作は、macOSで`cua-driver` skill、Linuxで`agent-desktop` skillを使う。
- データファイルの集計・変換・調査は`duckdb` skillを使う(プロジェクトのコードに組み込む処理は既存の依存に従う)。
- Gitリポジトリのファイルを変更するときは、変更の大小を問わず依頼専用のworktreeで作業する(既存の依頼用worktreeがあれば再利用し、ユーザー指定があれば優先)。
- worktree操作はWorktrunk(`wt`・`worktrunk` skill)を優先し、`wt`が無ければ`git worktree`を使う。一時的なdetached worktreeは`git worktree`を使ってよい。
- PRのmergeを確認したら、依頼用に作ったworktreeとローカルブランチを`wt remove`で削除する(未コミットや残すべき管理外ファイルがあれば削除せず報告)。
- 端末の指定がない操作は`HERDR_ENV=1` → `herdr` skill、`REX_BLOCK` → `rex` skill、`TERM_PROGRAM=ghostty` → `ghostty-control` skillの順で決め、該当が無ければ確認する。
- `REX_BLOCK`がある環境でHTMLや資料を見せるときは`open`ではなくRexの隣paneに開く(明示された場合を除く)。HTML/Webは`leaf` (`leaf browser`)優先・無ければ`terminal-browser`、Markdown/PDF/画像/diffは`leaf` (`leaf open` / `leaf diff`)を使い、対応skillが無ければ通常の手段で開く。
