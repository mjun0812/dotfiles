# dotfiles

macOSとLinux向けのdotfilesリポジトリである。リポジトリ内のファイルをホームディレクトリへシンボリックリンクで展開するため、編集は実環境にそのまま反映される。

`AGENTS.md`が実体で、`CLAUDE.md`はそこへのシンボリックリンクである。

## コマンド

```bash
./install.sh                     # フルインストール(既存環境を上書きするため、検証はローカルではなくCIで行う)
mise dot status                  # シンボリックリンクとマージの展開状態を確認する
mise dot apply                   # 宣言どおりに設定ファイルを展開する
mise bootstrap packages status   # macOSのパッケージと宣言の差分を確認する
mise bootstrap packages apply    # 宣言どおりにパッケージをインストールする
prek run --all-files             # フォーマットと静的検査(pre-commit hookと同じ)
./update.sh                      # ローカルのアプリ設定をdotfilesへ逆同期する
python3 script/tools/doctor.py   # ローカル環境がdotfilesの更新に追従しているか確認する
```

`install.sh`の一部だけをやり直すときは、`script/setup/`の該当スクリプトを直接実行する。

## 設定ファイルの展開

展開するファイルは`config/dot_config/mise/conf.d/dotfiles.toml`の`[dotfiles]`に宣言する。`config/dot/<name>`は`~/.<name>`へ、`config/dot_config/<name>`は`~/.config/<name>`へ展開され、展開先にあった実ファイルは`.backup/`へ退避される。

- `config/dot`や`config/dot_config`にファイルを足したら、`dotfiles.toml`にもエントリを足す。ファイルかディレクトリ1つにつき1エントリで並べ、`dot_prefix`は使わない。足し忘れは`prek`が検出する。
- OSで展開先が変わるシンボリックリンクは、`variants`で分ける。
- アプリが状態ファイルを書き込むディレクトリは、ディレクトリごとではなく設定ファイルだけをリンクする。
- アプリ自身が書き換える設定ファイルはリンクせず、`merge = true`でテンプレートのキーだけを書き込む(例: `cli-proxy-api/config.yaml`)。マージではキーの削除ができず、配列は丸ごと置き換わる。
- `merge = true`のエントリは`variants`を使えないため、OSで展開先が変わるものは`conf.d/dotfiles.macos.toml`と`conf.d/dotfiles.linux.toml`に分けて宣言する(例: `config/rtk/config.toml`)。

## パッケージ管理

ツールとパッケージは`config/dot_config/mise/`に宣言する。共通のものは`config.toml`、OS別のものは`config.macos.toml`と`config.linux.toml`に書く。

- CLIツールは`[tools]`に宣言し、`mise install`で入れる。
- Homebrewのformulaとcaskは`config.macos.toml`の`[bootstrap.packages]`に`brew:<formula>`や`brew-cask:<cask>`として宣言し、`mise bootstrap packages apply`で入れる。tapは`[bootstrap.brew.taps]`に宣言する。`brew install`や`brew tap`を直接使うのは、`mise bootstrap packages`で扱えない場合に限る。

## AIエージェントの設定

Claude Code、Codex、OpenCode、Antigravity(`config/ai-agents/gemini/`)の設定は`config/ai-agents/`にまとめている。基本方針は、**どのエージェントでも同じハーネス(共通指示、skill、MCP、rule、hook、権限、表示)になるように揃える**ことである。1つのエージェントへ設定やガードを足したり変えたりしたら、他のエージェントにも同等の仕組みを入れる。各エージェントの仕様上そのまま実現できない項目(Antigravityの`PostToolUse`出力マスク、`PermissionRequest`通知、設定ディレクトリの分離など)だけを例外として扱う。

### 共通ハーネスの管理

共通ハーネスを構成する7要素の管理元と揃え方は以下のとおりである。

| 要素         | 管理元                                                                          | 揃え方                                                                                                    |
| ------------ | ------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------- |
| 共通指示     | `claude/CLAUDE.md`、`codex/AGENTS.md`、`opencode/AGENTS.md`、`gemini/GEMINI.md` | 共通の節を変えたら4ファイルすべてを更新する                                                               |
| skill        | `apm.yml`([mjun0812/skills](https://github.com/mjun0812/skills)など)            | 購読や展開先を変えたら`doc/skills.md`と`doc/skills_ja.md`も更新する                                       |
| MCP          | `apm.yml`の`dependencies.mcp`                                                   | `apm`が各設定へ書き込むため、エージェント個別の設定ファイルへ直接書かない                                 |
| rule         | `rules/*.md`                                                                    | Claude Codeは直接、CodexとOpenCodeはhook経由、Antigravityは`gemini/rules/*.md`から`@`展開で本文を取り込む |
| hook         | `hooks/`                                                                        | Claude Code、Codex、Antigravityのhook設定と、OpenCodeのプラグインから共通スクリプトを呼ぶ                 |
| 権限とガード | 各エージェントの権限設定と`PreToolUse` hook                                     | 機密ファイルの保護と危険コマンドの拒否を各エージェントで揃える                                            |
| 表示         | 各エージェントのstatus lineや表示プラグイン                                     | モデル名、コンテキスト使用量、作業ディレクトリなどの表示情報を揃える                                      |

共通ハーネスを編集するときの制約は次のとおりである。

- `apm.yml`は`config/ai-agents/apm/`に置く。APMはマニフェスト配下をパッケージのソースとみなし、そこを指すhook設定のリンクへの書き込みを拒否する。
- このリポジトリ専用のskillは`.agents/skills/`に置き、`.claude/skills/`からシンボリックリンクする。
- 共通指示のうちSubAgentの節を除く行は、4ファイルすべてに置くか、1ファイルだけに置く(`prek`が検証する)。
- `rules/*.md`のfrontmatterは、`script/tools/rule-paths.sh`が定義する書式に限る(`prek`が検証する)。
- Codexのhook定義を変えると、TUIの`/hooks`で再承認が必要になる。

外部リポジトリから購読するskillはAPMで管理する。自作の`mjun0812/skills`も対象とする。追加・更新は`config/ai-agents/apm/apm.yml`と[展開手順](doc/skills_ja.md#プロファイルごとの展開先)に従い、各エージェントの展開先へ直接コピーしない。自作skillの変更は配布元に反映してからAPMで取得する。

### エージェントごとの個別仕様

読み込み方式やマージ展開の制約など、エージェント固有の扱いをまとめる。

- **Claude Codeのmod**: `claude/mods/<name>/`に置き、`~/.claude/skills/<name>`へフォルダごとリンクする(`skills/`配下のプラグインは自動読み込みされる)。`bare`と`pstack`へも、それぞれの基準に合うものをリンクする。
- **OpenCodeのプラグイン**: ローカル管理のものは`opencode/plugins/<name>/`に置き、`~/.config/opencode/plugins/<name>`へフォルダごとリンクする。[mjun0812/opencode-plugins](https://github.com/mjun0812/opencode-plugins)で配布しているものはここに置かず、`opencode/cli.json`と`opencode/opencode.jsonc`の`plugins`にGit指定で書く。`rtk.ts`はgit管理せず、`script/setup/setup_rtk.sh`が生成する。
- **マージ展開する設定ファイル**: アプリ自身がファイルを書き換えるため、`merge = true`で展開する。以下のキーはテンプレートに書かない、または欠落させない。
  - `codex/config.toml`: `[projects]`などのローカル状態テーブルと、`apm`が書き込む`[mcp_servers.*]`は書かない。
  - `gemini/antigravity-cli/settings.json`: 起動のたびに書き直されるため、`trustedWorkspaces`やデフォルト値と同じキーは書かない。
  - `opencode/cli.json`: 配列が丸ごと置き換わるため、`plugins`にはherdrが足す`./herdr-opencode`も含めてすべて書く。

### プロファイル(bareとpstack)

Claude Code、Codex、OpenCodeでは、起動時に作業方針を切り替える。Antigravityは通常起動だけに対応する。展開方法と検証手順は`.agents/skills/agent-profile/SKILL.md`を参照する。

- 全プロファイルで表示、通知、端末連携、権限、機密情報と他人のIssueの保護、ツール操作用のskill、MCPを共有する。
- `bare`は共通部分だけを使う。`pstack`はこれにpstackとモデル設定を足す。両者の指示は`config/ai-agents/common.md`に置く。
- 通常起動では全購読skillと各エージェントの指示、開発用のrule、RTK、校正、レビュー、委譲制御を使う。Claude CodeとOpenCodeでは`orch-workers`でworkerの状態も表示する。
- skillの共有範囲は`apm.yml`の各依存の`targets`で指定する。展開後に`script/setup/setup_agent_profiles.sh`でClaude Codeのリンクと各プロファイルのMCPを更新する。pstack固有の導入は`script/setup/setup_pstack.sh`で行う。

## zsh

zshの起動ファイルは、読み込まれるタイミングで役割を分けている。

| ファイル                      | 読み込まれるタイミング | 置くもの                           |
| ----------------------------- | ---------------------- | ---------------------------------- |
| `config/dot/zshenv`           | すべてのシェル         | 環境変数                           |
| `config/dot/zprofile`         | ログイン時に1回        | `PATH`                             |
| `config/dot/zshrc`            | 対話シェル             | 対話シェルの初期化                 |
| `config/dot_config/zsh/*.zsh` | sheldonが読み込む      | オプション、補完、関数、エイリアス |

プラグインの読み込み順序には制約があり、`config/dot_config/sheldon/plugins.toml`冒頭のコメントにまとめてある。

## 開発規約

- スクリプトは原則としてzsh(`#!/usr/bin/env zsh`)で書く。
- フォーマッタが壊す設定ファイルは、`.oxfmtrc.json`の`ignorePatterns`と`.pre-commit-config.yaml`にあるoxfmtの`exclude`の両方へ登録する。
- テストとCIで確かめるのは、ツールやアプリのインストールと設定ファイルの展開だけにする。キー割り当てや設定値、補助スクリプトの動作の妥当性は、実運用で判断する。
- `main`ブランチにはルールセットでレビュー必須が設定されているが、このリポジトリへPRを出せるのはオーナー(`mjun0812`)だけなのでバイパスしてよい。軽微な変更は`main`へ直接コミット・プッシュし、PRのマージを依頼されたらレビューを待たずに`gh pr merge --admin`を実行する。
