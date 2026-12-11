# dotfiles

macOS / Linux向けのdotfiles。リポジトリ内のファイルをホームディレクトリへsymlinkで展開するので、編集は実環境にそのまま反映される。

`AGENTS.md` が実体で、`CLAUDE.md` はそこへのsymlinkである。

## コマンド

```bash
./install.sh                     # フルインストール。既存環境を上書きするので、検証はローカルで再実行せずCIで行う
mise dot status                  # symlinkの展開状態
mise dot apply                   # symlinkを展開する
mise bootstrap packages status   # macOSのパッケージと宣言の差分
mise bootstrap packages apply    # 宣言どおりにパッケージを入れる
prek run --all-files             # フォーマットと検査 (pre-commit hookと同じ)
./update.sh                      # ローカルのapp設定をdotfilesへ逆同期する
python3 script/tools/doctor.py   # local環境がdotfilesの更新に追従しているかを調べる
```

`install.sh` の一部だけをやり直すときは、`script/setup/` の該当scriptを実行する。

## symlinkの展開

展開するファイルは `config/dot_config/mise/conf.d/dotfiles.toml` の `[dotfiles]` に宣言する。`config/dot/<name>` は `~/.<name>` へ、`config/dot_config/<name>` は `~/.config/<name>` へ展開する。

- `config/dot` や `config/dot_config` にファイルを足したら、`dotfiles.toml` にもエントリを足す。ファイルかディレクトリ1つにつき1エントリで並べ、`dot_prefix` は使わない。足し忘れはprekが検出する。
- OSで展開先が変わるものは `variants` で分ける。
- appが状態を書き込むディレクトリは、ディレクトリごとではなく設定ファイルだけをlinkする。
- appが書き込む設定ファイルはlinkせず、`merge = true` でテンプレートのキーだけを書き込む(例: `cli-proxy-api/config.yaml`)。appが足したキーは、展開先にだけ残る。
- `merge = true` のエントリは `variants` を使えない。展開先がOSで変わるものは、`conf.d/dotfiles.macos.toml` と `conf.d/dotfiles.linux.toml` に分けて宣言する(例: `config/rtk/config.toml`)。
- 展開先にあった実ファイルは `.backup/` へ退避される。

## パッケージ管理

toolとパッケージは `config/dot_config/mise/` に宣言する。共通のものは `config.toml`、OS別のものは `config.macos.toml` と `config.linux.toml` に書く。

- CLI toolは `[tools]` に宣言し、`mise install` で入れる。
- Homebrewのformulaとcaskは、`config.macos.toml` の `[bootstrap.packages]` に `brew:<formula>` / `brew-cask:<cask>` として宣言し、`mise bootstrap packages apply` で入れる。tapは `[bootstrap.brew.taps]` に宣言する。`brew install` や `brew tap` などのbrewコマンドを直接使うのは、`mise bootstrap packages` で扱えない場合に限る。

## AI agentの設定

Claude Code・Codex・Gemini・OpenCodeの設定は `config/ai-agents/` にまとめている。

- global指示は、Claude Code用の `claude/CLAUDE.md`、Codex用の `codex/AGENTS.md`、Gemini用の `gemini/GEMINI.md`、OpenCode用の `opencode/AGENTS.md` に分かれている。共通の節を変えたら、該当するファイルも直す。
- skillは [mjun0812/skills](https://github.com/mjun0812/skills) にあり、`apm.yml` で購読して `apm update -g -y` で展開する。購読するskillを変えたら `doc/skills.md` と `doc/skills_ja.md` も更新する。
- このリポジトリ専用のskillは `.agents/skills/` に置き、`.claude/skills/` からsymlinkする。
- Claude Codeのmodは `claude/mods/<name>/` に置き、`~/.claude/skills/<name>`、`~/.claude-bare/skills/<name>`、`~/.claude-pstack/skills/<name>` へフォルダごとlinkする(skillsフォルダにあるpluginは自動で読み込まれる)。
- OpenCodeのpluginは `opencode/plugins/<name>/` に置き、`~/.config/opencode/plugins/<name>` へフォルダごとlinkする(そこにあるpluginは設定に書かなくても読み込まれる)。[mjun0812/opencode-plugins](https://github.com/mjun0812/opencode-plugins) で配っているpluginはここに置かず、`opencode/cli.json` と `opencode/opencode.jsonc` の `plugins` にGitの指定で書いて読み込む。rtkのplugin `rtk.ts` はgit管理せず、`script/setup/setup_rtk.sh` が生成する。
- MCPサーバーは `apm.yml` の `dependencies.mcp` で管理し、apmが各agentの設定へ書き込む。agentごとの設定ファイルには直接書かない。claude-pstack・codex-pstackへは、`setup_pstack.sh` が別の置き場 `~/.apm-pstack` から同じ `apm.yml` で書かせる。apmはOpenCodeのMCPを `~/.config/opencode/opencode.json` にしか書けないので、`opencode-pstack` 関数が `OPENCODE_CONFIG` でそのファイルを追加で読ませる。
- `rules/*.md` はClaude Code・Codex・OpenCodeが共有するので、frontmatterはClaude Codeと `hooks/codex-rules-hook.sh` の両方が読める書式に限る。書式は `script/tools/rule-paths.sh` が定義し、prekが確かめる。
- hookのscriptは `hooks/` に置き、`claude/settings.json`、`codex/hooks.json`、OpenCodeのplugin `opencode/plugins/shared-hooks/` と `opencode/plugins/mask-env/` から呼ぶ。Codexのhook定義を変えると、TUIの `/hooks` で再承認が必要になる。
- `codex/config.toml` はsymlinkせず、テンプレートにあるキーだけを `~/.codex/config.toml` へマージする。Codexが書き込むローカル状態を残すためである。キーの削除はできない。`[projects]` のようなローカル状態のテーブルと、apmが書き込む `[mcp_servers.*]` はテンプレートに書かない。
- `gemini/antigravity-cli/settings.json` も同じ方式でマージする。Antigravity CLIが起動のたびにファイルを書き直すためである。CLIが書き足す `trustedWorkspaces` はテンプレートに書かない。
- `opencode/cli.json` も同じ方式でマージする。OpenCodeがTUIで設定を変えるたびにファイルを置き換えるためである。マージは配列を丸ごと置き換えるので、`plugins` にはherdrが書き足す連携(`./herdr-opencode`)も含めてすべてを書く。
- `claude-bare/` と `codex-bare/` は、`claude-bare`・`codex-bare` 関数が使う別の設定ディレクトリ(`~/.claude-bare`・`~/.codex-bare`)の設定である。global指示、rule、skill、MCPと、整形や指摘のようにagentの動作を変えるhookは置かない。通知やstatuslineのように動作を変えない設定と、権限、承認、言語、機能の設定、秘密の値を出力から伏せるhookだけを置く。本体の設定やhookを変えたら、bare側にも反映するかをこの基準で決める。
- `claude-pstack`・`codex-pstack` 関数が使う設定ディレクトリ(`~/.claude-pstack`・`~/.codex-pstack`)は、bareのテンプレートをマージして作る。そこへ足すのは、pstackのモデル設定 `claude-pstack/pstack-models.md`、`claude-pstack/skills.txt` に並べたツール系の共有skill、本体と同じMCPだけである。pstack本体、skillのlink、MCPは `script/setup/setup_pstack.sh` が入れる。pstack専用のテンプレート `codex-pstack/config.toml` には、MCPを使うのでbareに置けない表示の設定(Codexのstatus line)だけを書き、bareのテンプレートに重ねてマージする。それ以外はbareを変えれば追従する。
- `opencode-pstack` 関数が使う設定ディレクトリ(`~/.opencode-pstack`)には、本体の `opencode/opencode.jsonc` と、通知や表示、承認、秘密を伏せるpluginをlinkする。そこへ足すのは、`opencode-pstack/` に置いたpstack用の設定とモデル設定、本体と同じMCPだけである。pstack本体は、`claude-pstack` に入れたものを `setup_pstack.sh` がlinkする。OpenCodeにbareは無いので、本体のpluginや設定を変えたら、pstack側にも入れるかをbareと同じ基準で決める。
- 表示の設定(status line、mod、表示のplugin、themeなど)とMCPは、本体に足したら `claude-pstack`・`codex-pstack`・`opencode-pstack` にも入れる。

## zsh

起動ファイルは、読まれるタイミングで役割を分けている。

| ファイル                      | 読まれるタイミング | 置くもの                  |
| ----------------------------- | ------------------ | ------------------------- |
| `config/dot/zshenv`           | 全shell            | 環境変数                  |
| `config/dot/zprofile`         | login時に1回       | PATH                      |
| `config/dot/zshrc`            | 対話shell          | 対話shellの初期化         |
| `config/dot_config/zsh/*.zsh` | sheldonが読み込む  | option、補完、関数、alias |

pluginの読み込み順序には制約があり、`config/dot_config/sheldon/plugins.toml` 冒頭のコメントに書いてある。

## 規約

- スクリプトは原則としてzsh(`#!/usr/bin/env zsh`)で書く。
- フォーマッタが壊す設定ファイルは、`.oxfmtrc.json` の `ignorePatterns` と、`.pre-commit-config.yaml` にあるoxfmtの `exclude` の両方に登録する。
- テストとCIで確かめるのは、toolやappがインストールされ、設定ファイルが展開されていることだけにする。設定の中身(キー割り当てや値、補助スクリプトの動作など)が正しいかは、そのappやtoolを実際に使って判断する。
- `main` にはrulesetでレビュー必須が設定されているが、owner(mjun0812)はbypassしてよい。PRは `gh pr merge --admin` でmergeし、軽微な変更は `main` へ直接commit・pushしてよい。このrepositoryへPRを出せるのはownerだけなので、ユーザーからmergeを依頼されたagentは、レビューを待たずに `gh pr merge --admin` を実行してよい。
