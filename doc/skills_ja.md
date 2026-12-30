# Agent Skills

このドキュメントは、本リポジトリから使うAI agent skillと、それらの依存関係について説明します。

## プロファイルごとの展開先

[`apm.yml`](../config/ai-agents/apm/apm.yml) の各依存の `targets` で共有範囲を決めます。ツール操作用の共通skillは `[agent-skills, claude, antigravity]` に、通常専用のskillは `[claude, codex, opencode, antigravity]` に展開します。CodexとOpenCodeは共通の `~/.agents/skills` を直接読み、Claude Codeのbareとpstackはリンクを通して読みます。RexはAPMの管理外です。

通常起動では全購読skill、bareでは共通skill、pstackでは共通skillとpstackを使います。MCPは全プロファイルで共通です。展開先を変更したら、リポジトリのルートで次のコマンドを実行します。バージョンが同じ場合、`apm update` だけでは配置が変わりません。

```sh
export APM_LEGACY_SKILL_PATHS=1
apm update -g -y
apm install -g --only apm
zsh script/setup/setup_agent_profiles.sh
```

## このリポジトリ専用のmise skill

`install.sh`はmiseに同梱されたskillとドキュメントへのリンクを`.agents/skills/mise`に作ります。Claude Codeは`.claude/skills/mise`から同じディレクトリを参照します。miseのインストール先は環境によって異なるため、Gitで管理するのはClaude Code用の相対リンクだけです。APMの設定とグローバルのskillは変更しません。

新しいworktreeを作ったときやmiseだけを更新したときは、`./script/setup/setup_mise_skill.sh`を実行します。このスクリプトは`mise skills ls --json`の出力から組み込みの`mise`だけを選びます。

## APM管理のPrimitives

### Skills

| Package                                                                                                                           | 選択したskill                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| --------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [`mjun0812/skills`](https://github.com/mjun0812/skills)                                                                           | `doc-sync`, `duckdb`, `exhtml`, `experiment-plan`, `ghostty-control`, `git-commit`, `git-fix-conflict`, `github-fix-ci`, `github-issue-create`, `github-issue-resolve`, `github-issue-update`, `github-pr-create`, `github-pr-fix`, `github-pr-review`, `github-resolve-pr-comment`, `japanese-writing`, `mjun-grilling`, `mjun-implement`, `mjun-orchestrate`, `mjun-principles`, `mjun-research`, `mjun-review-loop`, `mjun-rule-lint`, `mjun-start`, `mjun-ui-design`, `prune-agent-text`, `prune-test`, `resume-other-agent`, `self-review`, `snapshot-review`, `terminal-browser`, `work-report`, `writing-skills`, `x-read` |
| [`vercel-labs/agent-browser`](https://github.com/vercel-labs/agent-browser)                                                       | [`agent-browser`](https://github.com/vercel-labs/agent-browser/blob/main/skills/agent-browser/SKILL.md)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| [`vercel-labs/agent-desktop`](https://github.com/vercel-labs/agent-desktop)                                                       | [`agent-desktop`](https://github.com/vercel-labs/agent-desktop/blob/main/skills/agent-desktop/SKILL.md)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| [`trycua/cua`](https://github.com/trycua/cua)                                                                                     | [`cua-driver`](https://github.com/trycua/cua/blob/main/libs/cua-driver/rust/Skills/cua-driver/SKILL.md)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| [`remorses/playwriter/skills/playwriter`](https://github.com/remorses/playwriter/tree/main/skills/playwriter)                     | [`playwriter`](https://github.com/remorses/playwriter/blob/main/skills/playwriter/SKILL.md)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                       |
| [`herdrdev/herdr/skills/herdr`](https://github.com/herdrdev/herdr/tree/master/skills/herdr)                                       | [`herdr`](https://github.com/herdrdev/herdr/blob/master/skills/herdr/SKILL.md)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    |
| [`modem-dev/hunk/packages/hunk/skills/hunk-review`](https://github.com/modem-dev/hunk/tree/main/packages/hunk/skills/hunk-review) | [`hunk-review`](https://github.com/modem-dev/hunk/blob/main/packages/hunk/skills/hunk-review/SKILL.md)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| [`DeepanshuMishraa/leaf/skills/leaf`](https://github.com/DeepanshuMishraa/leaf/tree/main/skills/leaf)                             | [`leaf`](https://github.com/DeepanshuMishraa/leaf/blob/main/skills/leaf/SKILL.md)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| [`jupyter-ai-contrib/nb-cli/skills/notebook-cli`](https://github.com/jupyter-ai-contrib/nb-cli/tree/main/skills/notebook-cli)     | [`notebook-cli`](https://github.com/jupyter-ai-contrib/nb-cli/blob/main/skills/notebook-cli/SKILL.md)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                             |
| [`max-sixty/worktrunk`](https://github.com/max-sixty/worktrunk)                                                                   | [`worktrunk`](https://github.com/max-sixty/worktrunk/blob/main/skills/worktrunk/SKILL.md), [`wt-switch-create`](https://github.com/max-sixty/worktrunk/blob/main/skills/wt-switch-create/SKILL.md)                                                                                                                                                                                                                                                                                                                                                                                                                                |
| [`nanaism/yomiyasu/skills/yomiyasu`](https://github.com/nanaism/yomiyasu/tree/main/skills/yomiyasu)                               | [`yomiyasu`](https://github.com/nanaism/yomiyasu/blob/main/skills/yomiyasu/SKILL.md)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              |

`cua-driver`、`worktrunk`、`wt-switch-create`、`yomiyasu`はバージョンを固定せず、`apm update -g -y`で上流の既定ブランチの最新版を取得します。

## Skill一覧

各skillは `SKILL.md` を含むディレクトリです。Agentはfront-matterの `description` を読んで、いつ使うかを判断します。以下の表の説明は1、2文にとどめ、詳しい内容は各skillの `SKILL.md` に書きます。

### Development Flow (mjun)

`mjun-` prefixの自作開発フローskill群。`mjun-start` が作業を種類で振り分け、小さな変更以外は `.mjun/briefs/` にbriefを書き、`mjun-implement` が実装して届ける。新規機能では、完了条件を失敗するテストとして先に書く。`mjun-orchestrate` はユーザーが明示的に呼んだときだけ動く。各skillは、briefに加えて、作業を終えた後も残る用語集 `CONTEXT.md` を参照する。設計の判断の理由は、`mjun-implement` がその判断を実装したcommitのメッセージに残す。

`mjun-implement` で使うSubAgentのモデルと推論設定は、実行環境の基準で選ぶ。

| Skill                                                                                                    | 用途                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                              |
| -------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [`mjun-start`](https://github.com/mjun0812/skills/blob/main/skills/mjun/mjun-start/SKILL.md)             | 開発作業で最初に呼ぶskill。依頼を小さな変更、バグ修正、refactoring、性能改善、新規機能に振り分け、種類に合った重さの流れで進める。小さな変更はsubagentを使わずに専用のworktreeで直し、それ以外は`.mjun/briefs/`のbriefで`mjun-implement`へ渡す。1つのtaskに収まらない作業も1つのbriefに書き、完了条件と範囲を人間に1回確かめる。小さな変更は、変えるmoduleが1つで、保存データの形式と既存の公開された振る舞いを変えず、人間の決める分岐が残らないもので、新しいoptionのような小さな機能追加も含む。agentは決めたことを報告に並べる。              |
| [`mjun-grilling`](https://github.com/mjun0812/skills/blob/main/skills/mjun/mjun-grilling/SKILL.md)       | 計画・設計に残る判断を、推奨の答えを添えた質問で何回かに分けてユーザーに確認し、解決する。                                                                                                                                                                                                                                                                                                                                                                                                                                                        |
| [`mjun-implement`](https://github.com/mjun0812/skills/blob/main/skills/mjun/mjun-implement/SKILL.md)     | `mjun-start`のbriefか単発の設計docを起点に、worktreeで実装する。briefをtaskに分けず、全完了条件を1つのimplementerのsubagentに渡す。実装の後、メイン会話がbranch全体を1回レビューし、差分を読んで実物を試す。画面の表示や操作を述べるacceptance criteriaのうち、検査が実物の画面を操作していないものがあるときだけ、verifierのsubagentがそれを実物の操作で確かめる。検証手順(`.mjun/verify/`)の無いrepositoryでは、実装と並行して検証手順と機能マップを作り、実装した機能を機能マップへ足す。commitし、PRかfast-forward merge(`--merge`)で届ける。 |
| [`mjun-orchestrate`](https://github.com/mjun0812/skills/blob/main/skills/mjun/mjun-orchestrate/SKILL.md) | 呼び出したセッションをorchestration modeへ切り替え、Herdrのpaneで動く複数のworker agentへ人間と同じ依頼文を送り、質問に答えて操作する。ユーザーが明示的に呼んだときだけ使う。計画と進捗は`.mjun/orchestrate/<run>/board.md`に置き、節目ごとにworkerの状態を表で伝える。                                                                                                                                                                                                                                                                           |
| [`mjun-principles`](https://github.com/mjun0812/skills/blob/main/skills/mjun/mjun-principles/SKILL.md)   | mjun-*のskillが共有する、コードの書き方と作業の進め方の原則と、いつ当てはまるかの索引。`mjun-implement`は、subagentの手順の末尾に、implementerには索引を、verifierとdebuggerには担当する原則の本文をつなげて渡す。自分からは呼ばない。                                                                                                                                                                                                                                                                                                            |
| [`mjun-review-loop`](https://github.com/mjun0812/skills/blob/main/skills/mjun/mjun-review-loop/SKILL.md) | commit済みの変更を別のagentにレビューさせ、要修正の指摘がなくなるまで、呼び出したagentが修正と再レビューを繰り返す。HerdrかRexの中では、レビューするagentを隣のpaneで起動する。直接呼ぶほか、`mjun-start`の質問で選ぶか、`mjun-implement`の`--external-review`で使う。レビューは既定で3回まで行う。                                                                                                                                                                                                                                               |
| [`mjun-rule-lint`](https://github.com/mjun0812/skills/blob/main/skills/mjun/mjun-rule-lint/SKILL.md)     | 文章で書かれたコード規約(CLAUDE.md、繰り返したレビュー指摘)を、`.mjun/lint/`のlocalなast-grep ruleとscriptに変換する。repositoryのlinter設定・git hook・CIは変えず、`mjun-implement`と`mjun-start`は今回変えたファイルにだけこのlintをかける。`mjun-implement`はレビューで出た書き方の指摘を貯め、2回出たものを実装の最後に`--auto`でlintにする(repositoryに既存の違反がある規約はwarning)。                                                                                                                                                      |

### Git

| Skill                                                                                                    | 用途                                                                                                                                                                        |
| -------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [`git-commit`](https://github.com/mjun0812/skills/blob/main/skills/git/git-commit/SKILL.md)              | 現在の変更を適切な単位でstaging・commitする                                                                                                                                 |
| [`git-fix-conflict`](https://github.com/mjun0812/skills/blob/main/skills/git/git-fix-conflict/SKILL.md)  | merge、rebase、cherry-pick、revert、apply、PR などで発生したコンフリクトを検出して解消する                                                                                  |
| [`self-review`](https://github.com/mjun0812/skills/blob/main/skills/review/self-review/SKILL.md)         | branchの変更または指定commitをsnapshot化し、独立した2つのFinderで敵対的にreviewする。指摘は実コードを実行して確かめ、再現できたものを要修正、できないものを未証明として返す |
| [`snapshot-review`](https://github.com/mjun0812/skills/blob/main/skills/review/snapshot-review/SKILL.md) | 呼び出し元のskillが用意したsnapshotを、2つのFinder、Claim、Verifierで敵対的にreviewし、検証を通過した指摘だけを返す。`self-review`と`github-pr-review`が呼ぶ                |
| [`worktrunk`](https://github.com/max-sixty/worktrunk/blob/main/skills/worktrunk/SKILL.md)                | WorktrunkのCLI(`wt`)の操作、設定、hookの使い方を案内する                                                                                                                    |
| [`wt-switch-create`](https://github.com/max-sixty/worktrunk/blob/main/skills/wt-switch-create/SKILL.md)  | Worktrunkで新しいworktreeを作り、セッションの作業ディレクトリを切り替える                                                                                                   |

### GitHub

| Skill                                                                                                                        | 用途                                                                                                                                                                  |
| ---------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [`github-issue-create`](https://github.com/mjun0812/skills/blob/main/skills/github/github-issue-create/SKILL.md)             | Todo・メモ・バグ報告を、主張の裏取り (repo、必要なら公式ドキュメント) と関連Issue検索をしてからGitHub Issueとして1件起票する (テンプレ・ラベル自動判定、承認後に作成) |
| [`github-issue-resolve`](https://github.com/mjun0812/skills/blob/main/skills/github/github-issue-resolve/SKILL.md)           | GitHub Issueを調査し、専用worktreeで実装と検証を行い、PRを作成する。                                                                                                  |
| [`github-issue-update`](https://github.com/mjun0812/skills/blob/main/skills/github/github-issue-update/SKILL.md)             | open issueを横断的に点検してclose (解決済み・重複・stale)・コメント追記・ラベル変更の候補を提示し、承認後に一括反映する。ユーザーが名前で指定したときだけ動く         |
| [`github-pr-create`](https://github.com/mjun0812/skills/blob/main/skills/github/github-pr-create/SKILL.md)                   | 現在のbranchからPull Requestを作成し、概要・背景、関連Issue、実装方針、変更内容、影響範囲、検証結果の6項目で本文を記述する                                            |
| [`github-pr-review`](https://github.com/mjun0812/skills/blob/main/skills/github/github-pr-review/SKILL.md)                   | 並列reviewerで要修正の指摘と、PR本文の主張と実際の結果との食い違いを発見し、実コードを実行して検証する。以前のレビューは最新スナップショットへ置き換える              |
| [`github-pr-fix`](https://github.com/mjun0812/skills/blob/main/skills/github/github-pr-fix/SKILL.md)                         | PRの全問題(コンフリクト、CI失敗、レビューコメント)を専用worktree内で検出・修正する                                                                                    |
| [`github-fix-ci`](https://github.com/mjun0812/skills/blob/main/skills/github/github-fix-ci/SKILL.md)                         | CIのステータスを確認し、失敗を分析して修正を適用する                                                                                                                  |
| [`github-resolve-pr-comment`](https://github.com/mjun0812/skills/blob/main/skills/github/github-resolve-pr-comment/SKILL.md) | PRのレビューコメントを確認し、対応・返信する                                                                                                                          |
| [`work-report`](https://github.com/mjun0812/skills/blob/main/skills/github/work-report/SKILL.md)                             | 指定した期間のPR・Issue・レビューとClaude Code・Codexとの会話を集計し、1枚のHTMLの作業報告にする。ユーザーが名前で指定したときだけ動く                                |

### Planning & Design

| Skill                                                                                                      | 用途                                                                                                  |
| ---------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------- |
| [`experiment-plan`](https://github.com/mjun0812/skills/blob/main/skills/planning/experiment-plan/SKILL.md) | 機械学習実験の未決事項を一つずつ確認し、検証可能な計画書を `.mjun/experiments/` へ保存する            |
| [`mjun-ui-design`](https://github.com/mjun0812/skills/blob/main/skills/design/mjun-ui-design/SKILL.md)     | UIやWebページを、mjunのdesign規範と好みに沿って作る、または直す。ユーザーが名前で指定したときだけ動く |

### Research

| Skill                                                                                                  | 用途                                                                                      |
| ------------------------------------------------------------------------------------------------------ | ----------------------------------------------------------------------------------------- |
| [`mjun-research`](https://github.com/mjun0812/skills/blob/main/skills/research/mjun-research/SKILL.md) | 日本語と英語の公開資料を照合し、出典を示して回答する。`--dry-run`では調査計画だけを返す。 |

### Docs & Notes

| Skill                                                                                    | 用途                                                                                                                                           |
| ---------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------- |
| [`doc-sync`](https://github.com/mjun0812/skills/blob/main/skills/docs/doc-sync/SKILL.md) | リポジトリ内のドキュメント(Markdown、docstring、OpenAPI、設定サンプル)を実装と差分比較し、乖離を更新する。ユーザーが名前で指定したときだけ動く |
| [`exhtml`](https://github.com/mjun0812/skills/blob/main/skills/docs/exhtml/SKILL.md)     | 概念・仕組み・調査内容を、用語集・目次・図・コードを備えた1枚の自己完結HTMLで解説する (同梱のtemplateを使用)                                   |

### Japanese Writing

| Skill                                                                                                       | 用途                                                                                   |
| ----------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------- |
| [`japanese-writing`](https://github.com/mjun0812/skills/blob/main/skills/writing/japanese-writing/SKILL.md) | 日本語の文章を、文書の種類に合った規範で書く、または直す                               |
| [`yomiyasu`](https://github.com/nanaism/yomiyasu/blob/main/skills/yomiyasu/SKILL.md)                        | 意味と条件を保ち、AIが生成した日本語の不自然な比喩、曖昧な主述関係、不要な装飾を直す。 |

出典:

- `japanese-writing` — [k16shikano/fd287c3133457c4fd8f5601d34aa817d](https://gist.github.com/k16shikano/fd287c3133457c4fd8f5601d34aa817d) と [nanaism/yomiyasu](https://github.com/nanaism/yomiyasu) を参考にしている

### Misc

| Skill                                                                                                              | 用途                                                                                                                                                                  |
| ------------------------------------------------------------------------------------------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [`duckdb`](https://github.com/mjun0812/skills/blob/main/skills/tools/duckdb/SKILL.md)                              | DuckDB CLIでデータファイル(CSV、JSONL、JSON、Parquetなど)の調査・集計・結合・形式変換を行い、DuckDBの構文をdocsで確かめる                                             |
| [`ghostty-control`](https://github.com/mjun0812/skills/blob/main/skills/tools/ghostty-control/SKILL.md)            | macOSのGhosttyのwindow/tab/terminal(split pane)をAppleScriptで操作する。分割・フォーカス・内容の読み取り・コマンド送信と結果検証                                      |
| [`prune-agent-text`](https://github.com/mjun0812/skills/blob/main/skills/prompts/prune-agent-text/SKILL.md)        | agent向けテキストを監査し、コード・型・lint・テストへ置き換えて削減する。ユーザーが名前で指定したときだけ動く                                                         |
| [`prune-test`](https://github.com/mjun0812/skills/blob/main/skills/prompts/prune-test/SKILL.md)                    | コードベース内の全テストを精査し、削除・統合できるテストをリストアップする。ユーザーが名前で指定したときだけ動く                                                      |
| [`resume-other-agent`](https://github.com/mjun0812/skills/blob/main/skills/delegation/resume-other-agent/SKILL.md) | 別のcoding agent(Codex / Claude Code)をsession IDで指定し、直前のcontextを復元してresumeする。ユーザーが名前で指定したときだけ動く                                    |
| [`terminal-browser`](https://github.com/mjun0812/skills/blob/main/skills/tools/terminal-browser/SKILL.md)          | terminal-browserでWebページやローカルのHTMLをターミナルのpaneに表示し、開いているタブを操作する。terminal-browserと明示されたときと、開いているタブを扱うときだけ動く |
| [`writing-skills`](https://github.com/mjun0812/skills/blob/main/skills/agent-skill/writing-skills/SKILL.md)        | skillを作成・編集・レビューする。skillが無い状態とある状態でsubagentを実行し、agentが従うかを確かめる                                                                 |
| [`x-read`](https://github.com/mjun0812/skills/blob/main/skills/tools/x-read/SKILL.md)                              | Xの投稿をURLやIDから無料で読む。検索と自分のブックマーク・いいねの取得だけ、X APIを `xurl` 経由で使う                                                                 |

## Dependencies

以下のskillはagentの `Skill` tool経由で他のskillを呼び出します。矢印はcallerからcalleeへ向かいます。

```mermaid
graph LR
    github-pr-create -. default branch / 未commit変更時 .-> git-commit

    mjun-start --> mjun-implement
    mjun-start --> git-commit
    mjun-start --> github-pr-create
    mjun-start -. 別のagentのレビュー .-> mjun-review-loop

    mjun-implement --> git-commit
    mjun-implement --> github-pr-create
    mjun-implement -. brief・設計docの無い依頼 .-> mjun-start
    mjun-implement -. webの操作 .-> agent-browser
    mjun-implement -. 2回出た指摘 .-> mjun-rule-lint
    mjun-implement -. 別のagentのレビュー .-> mjun-review-loop

    mjun-review-loop --> git-commit
    mjun-review-loop --> self-review

    mjun-orchestrate --> herdr

    github-issue-resolve --> git-commit
    github-issue-resolve --> github-pr-create

    github-pr-fix --> git-fix-conflict
    github-pr-fix --> github-fix-ci
    github-pr-fix --> github-resolve-pr-comment

    github-pr-review --> snapshot-review
    self-review --> snapshot-review
```

### Caller → callee 表

| Caller                 | Callee                                                                                                | タイミング                                                                                                                                                                                                                                                                                                                              |
| ---------------------- | ----------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `github-pr-create`     | `git-commit`                                                                                          | Phase 0のみ、現在のbranchがdefault branchまたは未commit変更がある場合                                                                                                                                                                                                                                                                   |
| `mjun-start`           | `mjun-implement`, `mjun-review-loop`, `git-commit`, `github-pr-create`                                | 小さな変更以外は、briefを付けてmjun-implementへ渡す。小さな変更は自分で直してgit-commitでcommitし、PRを選んだ場合はgithub-pr-createを呼ぶ。小さな変更でも、依頼が別のagentのレビューを求めていればmjun-review-loopを呼ぶ                                                                                                                |
| `mjun-implement`       | `git-commit`, `github-pr-create`, `mjun-start`, `mjun-review-loop`, `mjun-rule-lint`, `agent-browser` | Phase 4でworktreeの変更をcommitし、`--pr`時にPRを作成。brief・設計docの無い依頼(briefの無いIssue番号を含む)はmjun-startへ渡す。レビューで2回出た指摘があれば、結果表示の前にsubagentがmjun-rule-lintを`--auto`で実行する。webやElectronの画面を操作して確かめるときはagent-browserを使う。`--external-review`ではmjun-review-loopを呼ぶ |
| `mjun-review-loop`     | `git-commit`, `self-review`                                                                           | 直した変更をcommitする。`self-review`は、レビューするagentが使う                                                                                                                                                                                                                                                                        |
| `mjun-orchestrate`     | `herdr`                                                                                               | Herdr CLIの構文・ID・lifecycle stateの正として最初に読む。skill側はworker protocolだけを追加                                                                                                                                                                                                                                            |
| `github-issue-resolve` | `git-commit`, `github-pr-create`                                                                      | 検証後に変更をコミットし、PRを作成する。                                                                                                                                                                                                                                                                                                |
| `github-pr-fix`        | `git-fix-conflict`, `github-fix-ci`, `github-resolve-pr-comment`                                      | 対応する問題が検出された場合のみ各calleeを実行                                                                                                                                                                                                                                                                                          |
| `github-pr-review`     | `snapshot-review`                                                                                     | PR headのsnapshotと入力を用意した後、Finder、Claim、Verifierによるレビューを実行する段階                                                                                                                                                                                                                                                |
| `self-review`          | `snapshot-review`                                                                                     | 変更のsnapshotを作った後、Finder、Verifierによるレビューを実行する段階。ClaimはPR本文を変更目的に使う場合だけ起動させる                                                                                                                                                                                                                 |

### Standalone skills

以下のskillは他のskillへ委譲しません。

`doc-sync`, `duckdb`, `exhtml`, `experiment-plan`, `ghostty-control`, `git-commit`, `git-fix-conflict`, `github-fix-ci`, `github-issue-create`, `github-issue-update`, `github-resolve-pr-comment`, `japanese-writing`, `mjun-grilling`, `mjun-principles`, `mjun-research`, `mjun-rule-lint`, `mjun-ui-design`, `prune-agent-text`, `prune-test`, `resume-other-agent`, `snapshot-review`, `terminal-browser`, `work-report`, `writing-skills`, `x-read`.

`worktrunk`、`wt-switch-create`、`yomiyasu`も他のskillへ委譲しません。

## Conventions

- Skill名はkebab-caseで、ドメイン単位(`git-*`、`github-*`、いくつかの汎用skill)にスコープされます。
- Front matter(`name`、`description`、`allowed-tools`)はagentが読む契約です。`description` はskillが正しくトリガーされるよう十分に具体的に書き、本体から呼び出すsub-skillは `allowed-tools` に `Skill(<dep>)` として記載してください。
- `allowed-tools`などのクライアント固有fieldは未対応agentで無視される場合があります。指定する場合は対象クライアントの現行構文に従い、skillに必要なtoolとコマンド範囲だけを許可してください。
- 既存skillの挙動を拡張する場合は、ロジックを複製するのではなく `Skill` tool経由で元のskillを呼び出すことを優先してください。改善がすべてのagentに一箇所で行き渡ります。
