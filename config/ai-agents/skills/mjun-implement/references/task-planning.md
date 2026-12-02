# Task計画

承認済みのspecを、implementerがtaskごとにfresh contextで着手し、単独で検証してcommitできる単位へ分け、`.mjun/specs/<slug>/tasks.md` に書く手順。spec modeで `tasks.md` が無いとき(Phase 1の手順4)と、実装中にtaskを作り直すとき(大きすぎるtask、taskの分割・順序・依存の修正、debuggerの `RETURN_TO_TASKS`)に使う。doc modeでは、分解規則とTask形式で会話内のキューを作り、`tasks.md` は作らない。

`tasks.md` はこのskillのキュー、進捗、resume先になる。そのため、分解の質と並んで、形式と既存の実装状態を壊さないことが重要である。分解はAgent-ownedの作業なので承認は取らず、レビューも挟まない。taskの切り方の誤りは、コードの無い分解を読み比べても確かめようがなく、実装中に大きすぎるtaskの再分解やBLOCKEDとして現れたときに直せるからである。

## 分解規則

目的は、各taskを「1つのfresh contextの実装者がそのtaskだけを読んで実装し、親のチェックとレビューを通して1つのcommitにできる」単位にすることである。taskはmjun-implementの実装・レビュー・commitの単位になり、1つ増えるごとに、implementer、チェックの実行、reviewer、commitの固定コストが1回ずつ増える。分けたtaskをつなぐ準備のtaskが増えると、依存の連鎖も伸びる。だから、1つのcontextに収まるかぎり分けない。分けるのは、収まらないときだけである。1つの機能は1人の担当が持ち、検証できる単位でcommitを重ねる、というpstackの進め方に合わせている。

- **vertical slice**: 各taskは、DB・API・UIのようなlayer別ではなく、単独で検証・デモできるend-to-end behaviorにする。layer別に切ると、どのtaskも単独では振る舞いを示せず、検証が最後のtaskまで先送りになる
- **大きさ**: 1 taskの上限は、Acceptance Criteriaが24件である。この上限は、implementerが1つのcontextで扱える量として決めてある。上限に収まるなら、`design.md` のModulesやspecのOwnsがいくつにまたがっても、独立に検証できる成果が複数あっても、1 taskにする。spec全体が上限に収まれば、spec全体を1 taskにする
- **分けるとき**: 上限を超える見込みのときだけ分け、分ける数は、上限に収まる範囲で最も少なくする。切れ目は、前のtaskが単独で検証でき、そこまでをcommitしてもビルドとテストが通るところへ置く。後のtaskは前のtaskの成果の上に積む
- **順序**: 依存順に1 taskずつ完了させたとき、どの時点でもビルドと型チェックが通るようにする。実装者は自分のtaskしか見ないので、途中でビルドが通らない状態を残すと、後続taskの検証が濁る。具体的には次のとおり
  - 型・設定・配線・整形(prefactoring)は、それを使う最初のtaskに含める。準備だけのtaskは作らない。準備だけでは振る舞いを検証できず、依存の連鎖も伸びる
  - 公開interfaceのシグネチャや型を変えるtaskには、既存の呼び出し側の追従を含める
  - 共有のlayout、既定値、設定のように他taskのテストやチェックの前提を変えるtaskは、その前提に依存するtaskより先に置く
  - Blocked byのグラフにcycleを作らない。cycleが出たら切り方を見直す
- **記述**: taskのタイトル、Boundary、Done whenには、ファイルパス、関数名、コード断片を書かず、振る舞いで書く。実装が進むと腐るためである
- **Acceptance Criteria**: specのAcceptance Criteriaを、文を変えずに写して各taskへ割り振る。specの1件は、どれか1つのtaskにちょうど1回だけ置く。reviewerとverifierが同じ文で充足を確かめるためである。specに無い項目は足さず、足りなければspecの欠落として報告する
- **wide refactorの例外**: 1つの機械的変更のblast radiusがコードベース全体へ及ぶ場合だけ、vertical slice以外の分割を許す。旧形と新形を併存させる互換レイヤーや段階移行は作らない。独立に検証できる単位へ分けられなければ、変更全体を1 taskにする。既存データを守る必要があるDB変更だけは、repositoryの規約に従って安全なmigrationへ分けてよい
- **単一task**: spec全体が上限に収まるときは、分解の判断をせずに、`zsh <skill-dir>/scripts/write_single_task.sh <spec-dir>` で、spec全体を表す1 taskの `tasks.md` を書く。taskが1件でも `tasks.md` を持つのは、実装状態とresume先を同じ形で残すためである。scriptは、タイトルとDone whenを `spec.md` から、BoundaryをOwnsから、Seamを `design.md` のInterfaces & Seamsから写す。既存の `tasks.md` があるspecでは使えないので、下の「書き込み」の規則で更新する

## Task形式

```markdown
## T-001: <単独で検証可能な振る舞いを表すタイトル>

- Status: ready
- Boundary: <責務名>
- Blocked by: none | T-NNN
- Done when: <完了時に観察できること>
- Seam: <検証する公開インターフェース>

### Acceptance Criteria

- [ ] <specのAcceptance Criterionの写し>
```

Phase 1がこの形式を読んでキューとresume先にするので、見出し、フィールド名、値の語彙を変えない。形式は `scripts/check_spec_format.sh` で確かめる。

- Status: `ready | in-progress | blocked | done`。新規taskは `ready`。`blocked` のtaskには `Blocked reason` と `Resume when` を足す
- Boundary: specのOwnsのうち、そのtaskが触る責務。複数なら `Boundary: <責務A>, <責務B>` とカンマで区切る
- Blocked by: 先に完了が必要なtask
- Done when: 完了時に観察できることを1行で
- Seam: 検証する公開interface。複数ならカンマで区切って1行に書く。`design.md` のInterfaces & Seamsから取る。CLI全体や1つのendpointのようなcompositeな境界でもよい。実装時には、ここを呼ぶテストやチェックが書かれる
- Acceptance Criteria: specのAcceptance Criteriaを写したcheckbox
- `Implementation Branch: <branch-name>`: 実装側が初回worktreeの作成後にファイル先頭へ記録する。task計画で新規作成するときは、この行を書かない

## 手順

1. 根拠は、Phase 1で読んだ `spec.md`、`design.md`、有効なADRである。`Status: tentative` のdecisionは、確定した設計制約として扱わない。作り直すときは、そのきっかけ(大きすぎるtaskのID、debuggerの `TASKS_CHANGE` と `ROOT_CAUSE`)も根拠にする
2. specのAcceptance Criteriaが24件以下で、既存の `tasks.md` が無ければ、`zsh <skill-dir>/scripts/write_single_task.sh <spec-dir>` で1 taskの `tasks.md` を書き、手順4の形式の確認へ進む。それ以外は、分解規則に従ってtask一覧の案を作り、依存順に並べる
3. **coverageの確認**: spec・designの約束がどのtaskからも漏れず、各ACの担当が1つに決まっていることを確かめる。次の対応表を内部で作り、未カバーと重複を案の修正で解消する。修正と確認のやり直しは最大2周とし、対応表は `tasks.md` に書かない
   - specのAcceptance Criteria 1件ごと → それを含むtaskがちょうど1つある。これは手順4のscriptが、写した文の一致で確かめる
   - specのRequirements 1件ごと → 実現するtaskが1つ以上ある
   - `design.md` のModules (新設・変更) 1件ごと → いずれかのtaskのBoundaryが触る
   - `design.md` のInterfaces & SeamsのうちspecのACが観測するもの1件ごと → いずれかのtaskのSeamに現れる(ACが観測しないinterfaceと、差し替える依存点は対象外)
   - `design.md` のData Flowでmodule境界をまたぐ箇所ごと → どれかのtaskのAcceptance Criteriaで検証される
   - taskが前提とする型・設定・配線ごと → 先行taskか既存コードに存在する

   2周の修正後も残る未カバーは、task分解では埋められないspec / designの欠落である。中止して未カバーの一覧を報告し、specの磨き直しが先に必要だと案内する

4. 下の「書き込み」に従って `tasks.md` へ書き、`zsh <skill-dir>/scripts/check_spec_format.sh <spec-dir>` で形式を確かめる。taskの形式(見出し、フィールド、Statusの語彙、Blocked byの実在と循環、AC件数)の指摘は直して再実行する(最大2周)。それでも残れば、指摘を示して中止する。specやdesignの形式の指摘は直さず、specの磨き直しが要ると案内して中止する
   - scriptが見るのは、Phase 1が機械的に読む形式だけである。人が目で確かめると取りこぼしやすく、形式が崩れたままではキューを組めないので、形式の確認はscriptに任せる
5. Phase 1の手順6で示すtask一覧に、各taskのBoundary、AC数、Done when、依存関係、coverage(specのAC数とカバー数)を含める。作り直したときは、`ready` に戻したtaskと保持したblocked taskも示す

## 書き込み

- `.mjun/specs/<slug>/tasks.md` へTask形式で書く。新規作成時は末尾に空の `## Implementation Notes` と `## Run Log` を置く

既存の `tasks.md` を更新するときは、実装済みの成果と実装側の記録を失わないことを優先する。このファイルには実装側が書いた進捗、branch、メモ、Run Logがあり、上書きで消すと復元できない。

- doneのtaskは、Acceptance Criteriaが変わっていなければそのまま保持する。spec変更でAcceptance Criteriaが変わった場合は、変更後の基準へ更新して `ready` に戻す
- taskのAcceptance Criteriaがspecと文だけ違い、指す項目が同じ場合は、文をspecに合わせて直し、Statusは変えない
- in-progressのtaskは `ready` へ戻し、置き換え対象に含める
- blockedのtaskは、原因と再開条件が新しい分解でも有効なら `Blocked reason` と `Resume when` を保持する。分解によって原因が解消したと確認できる場合だけ `ready` へ戻す
- 既存の `Implementation Branch:`、`## Implementation Notes`、`## Run Log` は必ず保持する
