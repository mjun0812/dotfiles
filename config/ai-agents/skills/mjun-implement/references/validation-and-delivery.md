# Validation and Delivery

実行可能なtaskが尽きた後の手順: Phase 3.2 (ADRと整理)、Phase 3.3 (feature単位の検証とverifierによる実物の確認)、Phase 4 (commitとPR作成・merge)、Phase 5 (結果の表示)、Phase 6 (worktreeクリーンアップ)。

全taskがdoneのときだけPhase 3.2〜4を行う。doneでないtaskが残るなら、specをactiveのまま `PARTIAL` としてPhase 5へ進む。

整理をfeature単位の検証より先に行い、feature全体の検証コマンドは最後の内容に対して1回だけ実行する。親の検査はすべて `run_checks.sh` で行うので、内容が変わっていなければ、後の手順に同じコマンドを渡しても成功済みのものは省かれる。

## Phase 3.2: ADRと整理

1. ADRを書く。対象は、spec modeの `design.md` の `## Decisions` で `ADR: 要作成` の判断と、どのmodeでも実装中に生じた、[ADRにする基準](../../mjun-specify/references/glossary_and_adr.md#adrにする基準) の3条件を満たす判断である。置き場は [置き場所の決め方](../../mjun-specify/references/glossary_and_adr.md#置き場所の決め方) に従い、Git管理なら作業中のworktreeの `docs/adr/`、ローカルならメインrepositoryの `.mjun/adr/` とする。未決定のまま実装中に新しく3条件を満たす判断が生じたら、ADRを書かずに、その案をPhase 5で示して置き場所を聞く。既存ADRを覆すなら旧ADRに `Status: superseded by ADR-NNNN` を足す。spec modeでは、`design.md` (メインrepositoryの絶対パス) の `ADR:` 行を書いたADRの番号に置き換える。contractを変える判断なら、先にspecへ戻して再承認を得る。ADRを観察するAcceptance Criteriaは、Phase 3.3で確かめる。Phase 3.3の差し戻しで新たに3条件を満たす判断が生じたら、検証をやり直す前に同じように書く
2. 整理するかを決める。reviewerの `NOTES` に、構造を変える指摘(task間の重複、呼び出し元が1つだけのwrapper、同じ処理の重複のように、読み手の負担を減らすもの)が1件以上あれば手順3へ進む。書式、名前、コメントの言い回しのような書き方だけの `NOTES` では、refactorerとreviewerを1周ずつ動かす時間に見合わないので整理を省く。省くときは、Run Logの `feature:` 行に `refactor=SKIPPED` を残し、`NOTES` をPhase 5のRefactorの行に見送ったものとして並べて、Phase 3.3へ進む。briefを起点にした場合(バグ修正、refactoring、性能改善)は、`NOTES` があっても整理を省いて `refactor=SKIPPED` を残し、`NOTES` はPhase 5の報告とPR本文に回す。どれも変更を必要な範囲に留めることを重視する作業で、整理の変更を足すと、確かめた範囲の外に差分が広がるからである
3. refactorerを起動する。開始前に、worktreeのrootで全 `CHECK_FILES` の `shasum -a 256` を `<run-dir>/refactor/protected.sha256` へ書き出す。このpassでは、作成者によらず全検査ファイルを変更禁止とする (振る舞いを変えていないことを、検査の不変で示すため)。全taskの `NOTES`、全 `CHECK_COMMANDS` と `CHECK_FILES`、検証コマンドを `<run-dir>/refactor/brief.md` に書いて渡す
4. `## Refactor Report` の `- STATUS:` をパースする。`SKIPPED` なら何もしない。`DONE` なら、Phase 3.3の手順1と同じコマンド一式を親が `run_checks.sh` (`<name>` は `refactor`) で実行する。失敗があれば、手順5の `REJECTED` と同じく整理を戻す。すべて通れば、`check_mechanical.sh <worktree> HEAD --protected <run-dir>/refactor/protected.sha256 --out <run-dir>/refactor/mechanical.md` (spec modeでは `--design` も) を実行し、通らなければ同じく整理を戻す。通れば、reviewerを `ROUND: refactor` で起動する。起動promptには親の検査結果 (`summary.md` のパス) と機械的な確認の結果 (`mechanical.md` のパス) を書く
5. `APPROVED` なら `refactor:` 種別でcommitし、ID検査を `log HEAD~1..HEAD` で実行する (検出されたら `git commit --amend` で直す)。`REJECTED` なら、refactorerの `FILES_CHANGED` だけを `git checkout -- <files>` で戻す。失うのは整理だけで、taskのcommitには影響しない。再試行はしない。Run Logの `feature:` 行に `refactor=<DONE | SKIPPED | REJECTED>` を残す

## Phase 3.3: feature単位の検証

taskごとのレビューでは見えない、feature全体としての充足と整合を確かめる。検証コマンドの実行(手順1)と機械的な確認(手順5)は親が自分で行う。完了条件を実物で確かめる仕事(手順2)はverifierに任せる。手順3と4はSubAgentに調べさせてよいが、判定は親が結果に基づいて行う。

1. TEST / LINT / BUILD全体と `SMOKE_COMMANDS`、全taskの `CHECK_COMMANDS` を `run_checks.sh` (`<name>` は `feature`)で実行する
2. Phase 2でverify-authorを起動していれば、その完了を待ち、使ったworktreeを `git worktree remove --force <worktree-path>-verify` で消す。作れなかったとき(build・起動ができない、手順を通しで動かせない)は、原因をPhase 5で示し、検証手順なしで続ける

   次に、verifierを新しく起動し、完了条件を1件ずつ実物の操作で確かめさせる。implementerとして起動したSubAgentは使い回さない。実装した本人は、自分が作るつもりだったものを確かめるからである。`<run-dir>/feature/verify.md` に次を書いて渡す
   - 完了条件の一覧。spec modeではspecのAcceptance Criteria、doc modeではtaskキューのAcceptance Criteriaで、briefなら `完了条件` である
   - `design.md` のTest Strategyにある実機の操作シナリオ。`(目視)` の印と、見本の画像のパスを含める
   - メインrepositoryに `.mjun/verify/README.md` があれば、そのパス。無ければ、無いことを書く
   - 一時データの置き場所 `<run-dir>/verifier/`
   - 証拠の置き場所 `<repo-root>/.mjun/evidence/<branch-name>/`。`<run-dir>` と違って片付けで消さないのは、人間がPR作成などの後にこの証拠で確かめるためである
   - 全taskの `CHECK_COMMANDS`。確かめ方の手がかりとして渡すもので、これが通ることは証明として扱わせない

   `## Verification Report` の `RESULTS` をパースする。構造化値が無い、または曖昧なら1回だけ再要求する。親は、`RESULTS` が完了条件と操作シナリオをすべて覆っていることと、`PASS` の証拠に挙げられたファイルが実在することを確かめる。`RESULTS` に無い完了条件と、証拠のファイルが無い `PASS` は、`INCONCLUSIVE` として扱う。最後に `git status --porcelain` が空であることを確かめ、空でなければ、verifierが `LEFTOVER_FILES` に挙げた検証で生じたファイルを、親が消す

3. task同士が共有するinterface、データ形、エラー形式、設定が一致しているかをコードで確かめる
4. branch全体の変更 (`git diff <base>..HEAD`) が、specのBoundaries (Owns / Does Not Own) とOut of Scopeに収まるかを照合する。BoundariesとOut of Scopeがどちらも無ければ省く
5. `check_mechanical.sh <worktree> <base-branch> --final` を実行する。spec modeでは `--design` と、全taskの `CHECK_FILES` を書いた `--exclude` を付ける。`Change Outline` の `OUTSIDE` はboundary違反、骨組みの未実装 (`Skeleton stubs`) の残りはcriterionの未充足として扱う

判定は次のとおり。

- 検証コマンドがすべて成功し、verifierの判定が全完了条件で `PASS` で、task間が整合し、boundary違反が無い → `GO`。Phase 4へ進む
- 他はすべて成功だが、`INCONCLUSIVE` の完了条件か操作シナリオがある、`(目視)` のシナリオがある、またはreview-onlyのtaskがある → `MANUAL_VERIFY_REQUIRED`。`INCONCLUSIVE` は、verifierが実物で確かめられなかったことを表し、通ったことを表さない。`(目視)` のシナリオは、実行して画像を撮れても合否を人間が決めるので、これに当たる。止まらずにPhase 4へ進み、Phase 5の報告とPR本文の検証結果に、人間が確かめることと証拠を示す
- 検証コマンドの失敗、verifierの `FAIL`、task間の不整合、boundary違反のどれかがある → 差し戻す。該当する完了条件を持つtaskの文脈と問題の内容、verifierの `FAIL` のコマンドと出力、全taskの `CHECK_COMMANDS` / `CHECK_FILES` を `<run-dir>/feature/brief.md` に書き、implementerを新しく起動して渡す(合わせて2周まで。2周目は同じimplementerを継続する)。検査を直すときは、期待値を実装に合わせて弱めない。修正後の報告は、Phase 3.1の手順2〜4 (親の検査とreviewer)を通してから、この検証を手順1からやり直す。verifierも新しく起動し直す。最終検証の後の変更だけが、実物での確認やboundaryの照合を迂回しないようにするためである。収束しなければ中止し、`FAIL` の完了条件を示す

Run Logの `feature:` 行に、verifierの判定ごとの件数を `verify=PASS <n>, FAIL <n>, INCONCLUSIVE <n>` として残す。
Run Logの `feature:` 行に `validation=<GO | MANUAL_VERIFY_REQUIRED | NO-GO>` を残す。

判定が `GO` か `MANUAL_VERIFY_REQUIRED` で、`.mjun/verify/README.md` があれば、親が今回の機能を機能マップへ足す。verifierが `PASS` とした完了条件のうちユーザーから見える振る舞いを、[機能ファイルの形](../../mjun-verify/templates/feature.md)で `.mjun/verify/features/<feature>.md` に書き、`features/README.md` の索引に足す。同じ機能のファイルが既にあれば、その小機能と操作を直す。書くのは、verifierが実際に行った操作、観察した結果、残した証拠だけである。

判定の後、`zsh <skill-dir>/../mjun-rule-lint/scripts/backlog.sh list <repo-root> 2` に出力があれば、lint-authorを新しく起動し、完了を待たずにPhase 4へ進む。起動promptには、`<skill-dir>/../mjun-rule-lint/SKILL.md` の絶対パスを読んで `--auto` で従うこと、作業ディレクトリをメインrepositoryのrootにすること、一時ファイルの置き場所 `<run-dir>/lint-author/` を書く。結果はPhase 5で合流させる。

## Phase 4: commitとPR作成・merge (git-commit / github-pr-create に連結)

作業ディレクトリをworktreeの絶対パスに切り替えて行う。commit messageやPR本文に、`.mjun/` 配下のパス、内部spec文書、spec内部の識別子を含めない。外へ見せるspecの参照はGitHub Issue番号だけである。選ばれたところまでだけを行う。選ばれていないmergeやpushは、ユーザーが判断を保留したものを勝手に進めることになる。

1. `git-commit` skillで、Phase 3のtask commitに含まれない残りの変更 (最終検証での修正、Git管理側のADRなど) をcommitする。残りが無ければ省く。commitしたらID検査を `log HEAD~1..HEAD` で実行し、検出されたら `git commit --amend` で直す
2. baseへ再同期する。worktreeを作った後に、並行する他のspecの成果がmergeされている場合に備える。`--no-pr` と `--merge` でも行う
   - `git fetch` で `<base-branch>` を最新にし、作業branchをその上へ `git rebase` する。remoteが無ければfetchを省いてlocalの `<base-branch>` を使う。remoteに同名branchが既にあれば、rebaseではなく `git merge` で取り込む
   - conflictが出たら自動で解決せず中止し、worktreeとbranchを残して衝突ファイルを報告する
   - 再同期後、Phase 3.3の手順1と同じコマンド一式を `run_checks.sh` (`<name>` は `base-sync`) で実行する。失敗があれば、Phase 3.3の差し戻しと同じ手順 (implementer → reviewer、合わせて2周まで) で直し、`git-commit` skillでcommitする。収束しなければ中止し、worktreeとbranchを残して報告する
   - Run Logの `feature:` 行に `base-sync=<CLEAN | FIXED | CONFLICT>` を足す
3. branch全体にID検査を `diff <base-branch>` と `log <base-branch>..HEAD` で実行する。コードの検出は直して `git-commit` skillでcommitし、commit messageの検出は該当commitを書き直す (pushしていないcommitに限る。push済みなら報告に残す)
4. `--no-pr`: ここで終え、Phase 5へ進む。base branchへのmergeはしない
5. `--merge`: lint-authorが動いていれば、先に完了を待つ。lint-authorはメインrepositoryのworking treeで既存の違反を数えるので、mergeで動かすとぶつかるからである。次に、メインrepositoryのworking treeが `<base-branch>` をcheckoutしていて未commit変更が無いことを確かめ、そこで `git merge --ff-only <branch-name>` を実行する。条件を満たさない、またはfast-forwardできなければmergeせず、worktreeとbranchを残して報告する。pushはしない。Phase 5へ進む
6. `--pr`: `github-pr-create` skillでPRを作る。push、PRのタイトルと本文、PR作成は連結先skillが行うので、手順を再実装しない
   - Phase 1で決めた出力言語を `language` として渡す
   - verifierが `.mjun/evidence/<branch-name>/` に残した画像があれば、パスと、画像ごとのシナリオ(`(目視)` なら人間の確かめる点)を渡し、検証結果の節に添付させる。verifierの `PASS` のコマンドと出力は、PR本文の検証の根拠として渡す
   - specかbriefが `Source: #N` を持つなら、そのIssue番号を `spec` として渡す(PR本文の `Closes #N` になる)。純Local specでは渡さない。specは内部文書なので、PR本文では触れない
7. `--pr` の結果を確かめる。`gh pr view <url> --json url,state` でURLと状態を見る。`Source: #N` を持つspecやbriefでは本文に `Closes #N` があることを確かめ、無ければ `gh pr edit --body-file` で足す。PRのタイトルと本文 (`gh pr view <url> --json title,body`) にID検査を `text` で実行し、検出されたら `gh pr edit` で直す。PR作成に失敗したら、worktreeを片付けずにエラーを伝えて中止する
8. 選ばれたところまで進め終えたら (`--pr` はPR作成の成功後、`--no-pr` はcommitの完了後、`--merge` はmergeの成功後)、specのfrontmatterを `status: done` にする。briefを起点にした場合は、briefの `status` を `done` にする。それ以外のdoc modeでは省く。以降、このspecやbriefは逆引きや一覧の対象から外れる

## Phase 5: 結果の表示

結果を示す前に、lint-authorを起動していれば、その完了を待つ。`PARTIAL` でPhase 3.3を通らなかったときは、Phase 3.3の末尾と同じ条件・起動promptで、ここでlint-authorを起動して完了を待つ。

結果は、次の形を埋めたものとして示す。見出し、項目の名前と順序はこのままにし、値の無い項目は「なし」と書く。各項目に書く内容は、形の後の一覧に従う。

```markdown
## 実装結果

- Outcome:
- Source:
- Branch:
- PR:
- 変更概要:
- task進捗:
- Checks:
- AC coverage:
- Validation:
- Base sync:
- Refactor:
- Run Log:
- Blocked Tasks:
- ADR:
- Follow-ups:
- Lint:
- model指定:
```

各項目に書く内容は、次のとおりである。

- Outcome: `COMPLETE` / `PARTIAL`
- Source: Issue番号とタイトル / specパス
- Branch: 作成したbranch名
- PR: PRのURL。`--no-pr` なら「PRなし。成果はbranch `<name>` にある」、`--merge` なら「PRなし。`<base-branch>` へfast-forward merge済み」、`PARTIAL` なら「未作成。完了taskのcommitはbranch `<name>` にある」
- 変更概要: ファイル数、追加/削除行数 (`git diff --stat <base>..HEAD`)
- task進捗: 完了task数と、resumeで飛ばした完了済みtask数
- Checks: taskごとの検査数と結果。review-onlyのtaskがあれば、そのtask IDと自動検査で覆えなかった理由
- AC coverage: verifierの判定ごとの件数(PASS / FAIL / INCONCLUSIVE)と、完了条件ごとの判定と証拠(コマンドと出力、または証拠のファイル)
- Validation: Phase 3.3の判定(GO / MANUAL_VERIFY_REQUIRED。`PARTIAL` では「未実施」)。`INCONCLUSIVE` の完了条件は、verifierが確かめられなかった理由と、手動で確かめる手順を示す。`(目視)` のシナリオとreview-onlyのtaskは、人間が確かめることを1行ずつ、画像のパスと一緒に示す。Phase 3.3で検証手順を作ったときはそのことを、作れなかったときは原因を1行で示す。機能マップへ書いた機能ファイルのパスも示す
- Base sync: CLEAN / FIXED (修正内容) / CONFLICT (衝突ファイル) (`PARTIAL` では「未実施」)
- Refactor: DONE / SKIPPED / REJECTED (`PARTIAL` では「未実施」) と、見送ったNOTES
- Run Log: 周回数と差し戻しの要約 (`tasks.md` の `## Run Log` から)
- Blocked Tasks: task IDとタイトル、直接原因、再開条件、これに依存して未実行のtask。無ければ「なし」
- ADR: 書いたADRの番号。無ければ「なし」。置き場所が未決定で書かなかったADRの案があれば、その案
- Follow-ups: 今回の範囲では扱わず、後で取り組む価値のあるもの。specのOut of Scopeのうち別の作業として検討すると書かれたものと、implementerの `CONCERNS` (範囲外の同じ誤りなど) を1行ずつ並べる。Out of Scopeのうち「やらない」と決めたもの (変えてはいけない振る舞いなど) と、reviewerの `NOTES` は含めない。`NOTES` はverdictに影響させなかった指摘で、PRレビューで扱う前提だからである (見送ったものはRefactorの行に出る)。無ければ「なし」
- Lint: lint-authorが作ったlint(ruleかscriptのパス、severity、出典の規約)と、lintにしなかった候補とその理由。lint-authorを起動しなかったときは「なし」
- model指定: modelやeffortを指定できなかったroleと、その旨。すべて指定できたときは「なし」

結果を示した後、書かなかったADRの案があれば、置き場所をGit管理かローカルから選んでもらい、選ばれた場所に書く。Git管理を選ばれたら、作業branchとは別のcommitになるので、その届け方も同じ確認で聞く。案が無ければ、聞かずに終える。Follow-upsは報告に並べるだけにし、Issueにするかは聞かない。

## Phase 6: worktreeクリーンアップ

成果を失わずに、この実行で作ったものだけを片付ける。Phase 2で起動場所のworktreeを採用した場合は、結果にかかわらずworktreeとlocal branchを削除しない (用意した呼び出し元が片付ける)。以下は、この実行でworktreeを作成した、またはresumeで採用した場合である。

- `--pr` で成功: `git worktree remove --force <worktree-path>` → `git branch -D <branch-name>` (remote branchはPRのheadとして残る)
- `--no-pr` で成功: worktreeだけを削除し、local branchは残す。merge / pushの判断はユーザーに委ねる
- `--merge` で成功: worktreeを削除し、merge済みのlocal branchを `git branch -d <branch-name>` で削除する
- PR作成の失敗、`--merge` でmergeできなかった、Phase 4の再同期でconflictした、または再検査が収束しなかった: worktreeとlocal branchを残して報告する (手で直す余地を残す)
- `PARTIAL`: task隔離の後にworktreeがcleanなら、この実行で新規作成したworktreeだけを削除してlocal branchは残す。resumeで採用した既存worktreeは残す。変更の所有を特定できずcleanにできなければ、worktreeとbranchを残して警告する
- Phase 2〜5の途中でエラーやユーザーの中止により中断: この実行で新規作成したworktreeを削除し、commitがあればbranchを残してその旨を報告し、commitが無ければbranchも削除する。resumeで採用した既存worktreeとbranchは削除しない。ユーザーが再開を前提に一時停止を指示したなら、worktreeとbranchを残す。未commitの検査 (doneに達していないtaskのもの) は削除で失われ、resumeではPhase 3.0からやり直す
- Phase 2で作ったverify-author用のworktree(`<worktree-path>-verify`)が残っていれば、どの場合も `git worktree remove --force` で消す
- `COMPLETE` なら `<run-dir>` を削除する。それ以外は残す (resumeで成功済みのコマンドの記録を再利用できる)。`.mjun/evidence/<branch-name>/` は、どの場合も削除しない
- 片付けに失敗したら、ユーザーに警告する
