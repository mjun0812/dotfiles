# Agent Skills

このドキュメントは、本リポジトリから使うAI agent skillと、それらの依存関係について説明します。

skillは [`config/ai-agents/apm.yml`](../config/ai-agents/apm.yml) に宣言され、`install.sh` が `apm update -g -y` を実行してデプロイします。以下の一覧はmanifestで明示的に選択した内容に従います。

## APM管理のPrimitives

APMは以下のpackageを`agent-skills`、`antigravity`、`claude`、`codex`、`opencode`の各targetへデプロイします。

### Skills

| Package                                                                                                                           | 選択したskill                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| --------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [`mjun0812/skills`](https://github.com/mjun0812/skills)                                                                           | `doc-sync`, `duckdb`, `exhtml`, `experiment-plan`, `ghostty-control`, `git-commit`, `git-fix-conflict`, `github-fix-ci`, `github-issue-create`, `github-issue-update`, `github-pr-create`, `github-pr-fix`, `github-pr-review`, `github-resolve-pr-comment`, `japanese-writing`, `mjun-grilling`, `mjun-implement`, `mjun-orchestrate`, `mjun-rule-lint`, `mjun-spec-review`, `mjun-specify`, `mjun-start`, `mjun-verify`, `prune-agent-text`, `prune-test`, `resume-other-agent`, `self-review`, `snapshot-review`, `terminal-browser`, `wezterm-control`, `work-report`, `writing-skills`, `x-read` |
| [`vercel-labs/agent-browser`](https://github.com/vercel-labs/agent-browser)                                                       | [`agent-browser`](https://github.com/vercel-labs/agent-browser/blob/main/skills/agent-browser/SKILL.md)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               |
| [`vercel-labs/agent-desktop`](https://github.com/vercel-labs/agent-desktop)                                                       | [`agent-desktop`](https://github.com/vercel-labs/agent-desktop/blob/main/skills/agent-desktop/SKILL.md)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               |
| [`trycua/cua`](https://github.com/trycua/cua)                                                                                     | [`cua-driver`](https://github.com/trycua/cua/blob/main/libs/cua-driver/rust/Skills/cua-driver/SKILL.md)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               |
| [`remorses/playwriter/skills/playwriter`](https://github.com/remorses/playwriter/tree/main/skills/playwriter)                     | [`playwriter`](https://github.com/remorses/playwriter/blob/main/skills/playwriter/SKILL.md)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| [`herdrdev/herdr/skills/herdr`](https://github.com/herdrdev/herdr/tree/master/skills/herdr)                                       | [`herdr`](https://github.com/herdrdev/herdr/blob/master/skills/herdr/SKILL.md)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |
| [`modem-dev/hunk/packages/hunk/skills/hunk-review`](https://github.com/modem-dev/hunk/tree/main/packages/hunk/skills/hunk-review) | [`hunk-review`](https://github.com/modem-dev/hunk/blob/main/packages/hunk/skills/hunk-review/SKILL.md)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                |
| [`DeepanshuMishraa/leaf/skills/leaf`](https://github.com/DeepanshuMishraa/leaf/tree/main/skills/leaf)                             | [`leaf`](https://github.com/DeepanshuMishraa/leaf/blob/main/skills/leaf/SKILL.md)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| [`github/gh-stack/skills/gh-stack`](https://github.com/github/gh-stack/tree/main/skills/gh-stack)                                 | [`gh-stack`](https://github.com/github/gh-stack/blob/main/skills/gh-stack/SKILL.md)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| [`jupyter-ai-contrib/nb-cli/skills/notebook-cli`](https://github.com/jupyter-ai-contrib/nb-cli/tree/main/skills/notebook-cli)     | [`notebook-cli`](https://github.com/jupyter-ai-contrib/nb-cli/blob/main/skills/notebook-cli/SKILL.md)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| [`nanaism/yomiyasu/skills/yomiyasu`](https://github.com/nanaism/yomiyasu/tree/main/skills/yomiyasu)                               | [`yomiyasu`](https://github.com/nanaism/yomiyasu/blob/main/skills/yomiyasu/SKILL.md)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                  |

`cua-driver`と`yomiyasu`はバージョンを固定せず、`apm update -g -y`で上流の既定ブランチの最新版を取得します。

## Skill一覧

各skillは `SKILL.md` を含むディレクトリです。Agentはfront-matterの `description` を読んで、いつ使うかを判断します。以下の表の説明は1、2文にとどめ、詳しい内容は各skillの `SKILL.md` に書きます。

### Development Flow (mjun)

`mjun-` prefixの自作開発フローskill群。`mjun-start` が作業を種類で振り分け、新規機能は `mjun-specify` が `.mjun/specs/` に承認済みのspecを作り、バグ修正・refactoring・性能改善は `.mjun/briefs/` にbriefを書く。どちらも `mjun-implement` が実装して届ける。`mjun-orchestrate` はユーザーが明示的に呼んだときだけ動く。各skillは、使い捨てのspecやbriefに加えて、作業を終えた後も残る用語集 `CONTEXT.md` を参照する。設計の判断の理由は、`mjun-implement` がその判断を実装したcommitのメッセージに残す。

`mjun-implement` で使うSubAgentのモデルと推論設定は、実行環境の基準で選ぶ。

| Skill                                                                                                    | 用途                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| -------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [`mjun-start`](https://github.com/mjun0812/skills/blob/main/skills/mjun/mjun-start/SKILL.md)             | 開発作業で最初に呼ぶskill。依頼を小さな変更、バグ修正、refactoring、性能改善、新規機能に振り分け、種類に合った重さの流れで進める。小さな変更はsubagentを使わずにその場で直し、バグ修正・refactoring・性能改善は `.mjun/briefs/` のbriefで `mjun-implement` へ渡し、新規機能は `mjun-specify` へ回す。小さな変更は、変えるmoduleが1つで、保存データの形式と既存の公開された振る舞いを変えず、人間の決める分岐が残らないもので、新しいoptionのような小さな機能追加も含む。agentは決めたことを報告に並べる。 |
| [`mjun-specify`](https://github.com/mjun0812/skills/blob/main/skills/mjun/mjun-specify/SKILL.md)         | アイデア、GitHub Issue、Markdownを、実装者が追加調査なしで着手できるspecへ磨き上げる。調査で決まる論点はagentが決め、残りだけを人間に確認し、1画面の判断シートで承認を得てから `.mjun/specs/` にspecを書く。承認のときに選ばれれば、続けて `mjun-implement` を呼ぶ。                                                                                                                                                                                                                                      |
| [`mjun-grilling`](https://github.com/mjun0812/skills/blob/main/skills/mjun/mjun-grilling/SKILL.md)       | 計画・設計・specに残る判断を、推奨の答えを添えた質問で何回かに分けてユーザーに確認し、解決する。設計全体を対象にするか、呼び出し元skillから渡された判断だけを扱う。                                                                                                                                                                                                                                                                                                                                       |
| [`mjun-spec-review`](https://github.com/mjun0812/skills/blob/main/skills/mjun/mjun-spec-review/SKILL.md) | specが前提にする既存コードの事実を、fresh contextのreviewerがコードを読んで確かめ、`file:line` とその行の引用を根拠に持つ食い違いだけを返す。形式、他のactiveなspecとの重なり、既存データの扱いの記載は `check_spec_format.sh` が確かめる。ファイルは編集しない。                                                                                                                                                                                                                                         |
| [`mjun-implement`](https://github.com/mjun0812/skills/blob/main/skills/mjun/mjun-implement/SKILL.md)     | 承認済みのspecか `mjun-start` のbriefを起点に、worktreeでimplementerとreviewerのsubagentを使ってtaskごとに実装する。taskへの分解も自分で行い、分けるのは1人の実装者のcontextに収まらないとき(acceptance criteriaが24を超えるとき)だけである。最後に、実装に関わっていないverifierのsubagentが、acceptance criteriaを1件ずつ実物の操作で確かめる。commitし、PRかfast-forward merge(`--merge`)で届ける。                                                                                                    |
| [`mjun-orchestrate`](https://github.com/mjun0812/skills/blob/main/skills/mjun/mjun-orchestrate/SKILL.md) | 呼び出したセッションをorchestration modeへ切り替え、Herdrのpaneで動く複数のworker agentへ人間と同じ依頼文を送り、質問に答えて操作する。ユーザーが明示的に呼んだときだけ使う。計画と進捗は `.mjun/orchestrate/<run>/board.md` に置き、節目ごとにworkerの状態を表で伝える。                                                                                                                                                                                                                                 |
| [`mjun-rule-lint`](https://github.com/mjun0812/skills/blob/main/skills/mjun/mjun-rule-lint/SKILL.md)     | 文章で書かれたコード規約(CLAUDE.md、繰り返したレビュー指摘)を、`.mjun/lint/` のlocalなast-grep ruleとscriptに変換する。repositoryのlinter設定・git hook・CIは変えず、`mjun-implement` と `mjun-start` は今回変えたファイルにだけこのlintをかける。`mjun-implement` はレビューで出た書き方の指摘を貯め、2回出たものを実装の最後に `--auto` でlintにする(repositoryに既存の違反がある規約はwarning)。                                                                                                       |
| [`mjun-verify`](https://github.com/mjun0812/skills/blob/main/skills/mjun/mjun-verify/SKILL.md)           | repositoryのアプリをユーザーと同じように起動・操作して確かめる検証手順と機能マップを、`.mjun/verify/` に作成・更新する。書いた手順は通しで1回実行して確かめる。`mjun-implement` のverifierが、この手順でアプリを動かす。検証手順が無いrepositoryでは、`mjun-implement` が最終の検証の前に `--auto` で作り、実装した機能を機能マップへ足す。                                                                                                                                                               |

### Git

| Skill                                                                                                    | 用途                                                                                                                                                                        |
| -------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [`git-commit`](https://github.com/mjun0812/skills/blob/main/skills/git/git-commit/SKILL.md)              | 現在の変更を適切な単位でstaging・commitする                                                                                                                                 |
| [`git-fix-conflict`](https://github.com/mjun0812/skills/blob/main/skills/git/git-fix-conflict/SKILL.md)  | merge、rebase、cherry-pick、revert、apply、PR などで発生したコンフリクトを検出して解消する                                                                                  |
| [`self-review`](https://github.com/mjun0812/skills/blob/main/skills/review/self-review/SKILL.md)         | branchの変更または指定commitをsnapshot化し、独立した2つのFinderで敵対的にreviewする。指摘は実コードを実行して確かめ、再現できたものを要修正、できないものを未証明として返す |
| [`snapshot-review`](https://github.com/mjun0812/skills/blob/main/skills/review/snapshot-review/SKILL.md) | 呼び出し元のskillが用意したsnapshotを、2つのFinder、Claim、Verifierで敵対的にreviewし、検証を通過した指摘だけを返す。`self-review`と`github-pr-review`が呼ぶ                |

### GitHub

| Skill                                                                                                                        | 用途                                                                                                                                                                  |
| ---------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [`github-issue-create`](https://github.com/mjun0812/skills/blob/main/skills/github/github-issue-create/SKILL.md)             | Todo・メモ・バグ報告を、主張の裏取り (repo、必要なら公式ドキュメント) と関連Issue検索をしてからGitHub Issueとして1件起票する (テンプレ・ラベル自動判定、承認後に作成) |
| [`github-issue-update`](https://github.com/mjun0812/skills/blob/main/skills/github/github-issue-update/SKILL.md)             | open issueを横断的に点検してclose (解決済み・重複・stale)・コメント追記・ラベル変更の候補を提示し、承認後に一括反映する。ユーザーが名前で指定したときだけ動く         |
| [`github-pr-create`](https://github.com/mjun0812/skills/blob/main/skills/github/github-pr-create/SKILL.md)                   | 現在のbranchからPull Requestを作成し、概要・背景、関連Issue、実装方針、変更内容、影響範囲、検証結果の6項目で本文を記述する                                            |
| [`github-pr-review`](https://github.com/mjun0812/skills/blob/main/skills/github/github-pr-review/SKILL.md)                   | 並列reviewerで要修正の指摘と、PR本文の主張と実際の結果との食い違いを発見し、実コードを実行して検証する。以前のレビューは最新スナップショットへ置き換える              |
| [`github-pr-fix`](https://github.com/mjun0812/skills/blob/main/skills/github/github-pr-fix/SKILL.md)                         | PRの全問題(コンフリクト、CI失敗、レビューコメント)を専用worktree内で検出・修正する                                                                                    |
| [`github-fix-ci`](https://github.com/mjun0812/skills/blob/main/skills/github/github-fix-ci/SKILL.md)                         | CIのステータスを確認し、失敗を分析して修正を適用する                                                                                                                  |
| [`github-resolve-pr-comment`](https://github.com/mjun0812/skills/blob/main/skills/github/github-resolve-pr-comment/SKILL.md) | PRのレビューコメントを確認し、対応・返信する                                                                                                                          |
| [`work-report`](https://github.com/mjun0812/skills/blob/main/skills/github/work-report/SKILL.md)                             | 指定した期間のPR・Issue・レビューとClaude Code・Codexとの会話を集計し、1枚のHTMLの作業報告にする。ユーザーが名前で指定したときだけ動く                                |

### Planning & Design

| Skill                                                                                                      | 用途                                                                                       |
| ---------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------ |
| [`experiment-plan`](https://github.com/mjun0812/skills/blob/main/skills/planning/experiment-plan/SKILL.md) | 機械学習実験の未決事項を一つずつ確認し、検証可能な計画書を `.mjun/experiments/` へ保存する |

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
| [`wezterm-control`](https://github.com/mjun0812/skills/blob/main/skills/tools/wezterm-control/SKILL.md)            | weztermのpane/tab/windowを `wezterm cli` で操作する。分割・フォーカス・リサイズ・内容の読み取り・コマンド送信と結果検証                                               |
| [`writing-skills`](https://github.com/mjun0812/skills/blob/main/skills/agent-skill/writing-skills/SKILL.md)        | skillを作成・編集・レビューする。skillが無い状態とある状態でsubagentを実行し、agentが従うかを確かめる                                                                 |
| [`x-read`](https://github.com/mjun0812/skills/blob/main/skills/tools/x-read/SKILL.md)                              | Xの投稿をURLやIDから無料で読む。検索と自分のブックマーク・いいねの取得だけ、X APIを `xurl` 経由で使う                                                                 |

## Dependencies

以下のskillはagentの `Skill` tool経由で他のskillを呼び出します。矢印はcallerからcalleeへ向かいます。

```mermaid
graph LR
    github-pr-create -. default branch / 未commit変更時 .-> git-commit

    mjun-start --> mjun-specify
    mjun-start --> mjun-implement
    mjun-start --> git-commit
    mjun-start --> github-pr-create

    mjun-specify -. spec作りに当たらない依頼 .-> mjun-start
    mjun-specify --> mjun-grilling
    mjun-specify --> mjun-spec-review
    mjun-specify -. HTMLで確認 .-> exhtml
    mjun-specify -. Issueへの投影 .-> github-issue-create
    mjun-specify -. 承認時に実装を選択 .-> mjun-implement

    mjun-implement --> git-commit
    mjun-implement --> github-pr-create
    mjun-implement -. spec・briefの無い依頼 .-> mjun-start
    mjun-implement -. 検証手順が無い .-> mjun-verify
    mjun-implement -. 2回出た指摘 .-> mjun-rule-lint

    mjun-orchestrate --> herdr

    mjun-verify -. webの操作 .-> agent-browser

    github-pr-fix --> git-fix-conflict
    github-pr-fix --> github-fix-ci
    github-pr-fix --> github-resolve-pr-comment

    github-pr-review --> snapshot-review
    self-review --> snapshot-review
```

### Caller → callee 表

| Caller             | Callee                                                                          | タイミング                                                                                                                                                                                                                                                                                |
| ------------------ | ------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `github-pr-create` | `git-commit`                                                                    | Phase 0のみ、現在のbranchがdefault branchまたは未commit変更がある場合                                                                                                                                                                                                                     |
| `mjun-start`       | `mjun-specify`, `mjun-implement`, `git-commit`, `github-pr-create`              | 新規機能と広範囲のrefactoringはmjun-specifyへ、バグ修正・refactoring・性能改善はbriefを付けてmjun-implementへ渡す。小さな変更は自分で直してgit-commitでcommitし、PRを選んだ場合はgithub-pr-createを呼ぶ                                                                                   |
| `mjun-specify`     | `mjun-start`                                                                    | Phase 0でspec作りに当たらない依頼(小さな変更、バグ修正、refactoring、性能改善)と判定した場合                                                                                                                                                                                              |
| `mjun-specify`     | `mjun-grilling`                                                                 | Human-ownedなdecisionの解決と、spec reviewの前に残ったtentativeの解消が必要な場合(Evidence-blockedは自分で調べて解決する)                                                                                                                                                                 |
| `mjun-specify`     | `mjun-spec-review`                                                              | Phase 4 (承認前)でspecが前提にする既存コードの事実を確かめ、妥当な指摘だけを反映する。Modulesが1つで、Human-owned decisionの無いspecでは省く                                                                                                                                              |
| `mjun-specify`     | `exhtml`                                                                        | Phase 5で「HTMLで内容を確認する」が選ばれた場合(設計を図解する解説ページ)。skillが無ければその場でHTMLを書く                                                                                                                                                                              |
| `mjun-specify`     | `github-issue-create`                                                           | Phase 6で `Source:` の無いspecに投影先Issueを作る場合。templateとラベルの選択、関連Issueの検索、作成前の確認はこのskillが行い、その後に判断シートとACを区切り行の下へ投影する                                                                                                             |
| `mjun-specify`     | `mjun-implement`                                                                | Phase 5の承認と同じ回に、実装をどこまで進めるかが選ばれた場合。Phase 8で届け方のflagを付けて呼ぶ。依存先のspecがactiveなら質問を出さず、呼ばない                                                                                                                                          |
| `mjun-implement`   | `git-commit`, `github-pr-create`, `mjun-start`, `mjun-verify`, `mjun-rule-lint` | Phase 4でworktreeの変更をcommitし、`--pr` 時にPRを作成。spec・brief・設計docの無い依頼(specの無いIssue番号を含む)はmjun-startへ渡す。`.mjun/verify/` が無ければ最終の検証の前に、レビューで2回出た指摘があれば結果表示の前に、subagentがmjun-verify・mjun-rule-lintを `--auto` で実行する |
| `mjun-orchestrate` | `herdr`                                                                         | Herdr CLIの構文・ID・lifecycle stateの正として最初に読む。skill側はworker protocolだけを追加                                                                                                                                                                                              |
| `mjun-verify`      | `agent-browser`                                                                 | webやElectronの画面を操作して検証手順を確かめる場合                                                                                                                                                                                                                                       |
| `github-pr-fix`    | `git-fix-conflict`, `github-fix-ci`, `github-resolve-pr-comment`                | 対応する問題が検出された場合のみ各calleeを実行                                                                                                                                                                                                                                            |
| `github-pr-review` | `snapshot-review`                                                               | PR headのsnapshotと入力を用意した後、Finder、Claim、Verifierによるレビューを実行する段階                                                                                                                                                                                                  |
| `self-review`      | `snapshot-review`                                                               | 変更のsnapshotを作った後、Finder、Verifierによるレビューを実行する段階。ClaimはPR本文を変更目的に使う場合だけ起動させる                                                                                                                                                                   |

### Standalone skills

以下のskillは他のskillへ委譲しません。

`doc-sync`, `duckdb`, `exhtml`, `experiment-plan`, `ghostty-control`, `git-commit`, `git-fix-conflict`, `github-fix-ci`, `github-issue-create`, `github-issue-update`, `github-resolve-pr-comment`, `japanese-writing`, `mjun-grilling`, `mjun-rule-lint`, `mjun-spec-review`, `prune-agent-text`, `prune-test`, `resume-other-agent`, `snapshot-review`, `terminal-browser`, `wezterm-control`, `work-report`, `writing-skills`, `x-read`.

`yomiyasu`も他のskillへ委譲しません。

## Conventions

- Skill名はkebab-caseで、ドメイン単位(`git-*`、`github-*`、いくつかの汎用skill)にスコープされます。
- Front matter(`name`、`description`、`allowed-tools`)はagentが読む契約です。`description` はskillが正しくトリガーされるよう十分に具体的に書き、本体から呼び出すsub-skillは `allowed-tools` に `Skill(<dep>)` として記載してください。
- `allowed-tools`などのクライアント固有fieldは未対応agentで無視される場合があります。指定する場合は対象クライアントの現行構文に従い、skillに必要なtoolとコマンド範囲だけを許可してください。
- 既存skillの挙動を拡張する場合は、ロジックを複製するのではなく `Skill` tool経由で元のskillを呼び出すことを優先してください。改善がすべてのagentに一箇所で行き渡ります。
