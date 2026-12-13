---
name: agent-profile
description: Claude Code・Codex・OpenCodeを別の設定ディレクトリで起動する実行方式(`claude-bare`・`claude-pstack`・`opencode-pstack` のようなprofile)を、このdotfilesへ足す・直すSkill。ユーザーが「〜だけ入れた実行方式を足して」「bareをもとに別のprofileを作って」「pstackのような検証用の環境を作って」と依頼したときや、既存のprofileの展開やinstallを直すときに使うこと。本体(`~/.claude`・`~/.codex`・`~/.config/opencode`)の設定変更や、pluginの中身の変更には使わない。
---

# agent-profile

## 概要

profileは、本体の設定を読み込まずに何かを試すための、別の設定ディレクトリ(`~/.<agent>-<name>`)と、そこで起動するzsh関数(`<agent>-<name>`)の組である。見本は `claude-pstack`・`codex-pstack`・`opencode-pstack` で、`grep -rn pstack` に出る箇所(関数、展開の宣言、setup script、`install.sh`、CI、文書、整形の除外)が、足すときに触る場所のすべてである。

このskillには、repositoryを読んでも分からないことだけを書く。CLIの挙動と、実環境を壊さない確かめ方である。

## 作り方の方針

- **設定はbareのテンプレートを `merge = true` で展開する。** profile用の写しを置くと、bareを変えるたびに直す箇所が増える。profile固有のキーが要るときは、同じ展開先に2つ目のテンプレートをマージできる(宣言のキー `<展開先>/<名前>` の名前を変える)。
- **pluginの登録はテンプレートに書かず、`script/setup/setup_<name>.sh` のCLIに書かせる。** 登録だけあって本体が無い状態を作らないためである。展開先はマージで作った実ファイルなので、CLIが書き足した登録は次の `mise dot apply` でも残る。
- **bareとpstackに続く3つ目を足すときは、重なる部分(関数、宣言、setup)をまとめるかをユーザーに提案する。** 2つの時点では共通の形が見えず、汎用の仕組みを作っていない。

## 足すものについて先に調べること

入れるpluginやskillの中身を読み、次を確かめる。当てはまれば、実装の前にユーザーへ伝えて扱いを決める。pluginは、一時の設定ディレクトリへ入れると中身を読める。一時ディレクトリを1つ作って `CLAUDE_CONFIG_DIR` に指定し、`setup_pstack.sh` と同じ形の `claude plugin marketplace add` と `claude plugin install -s user` を実行すると、その下の `plugins/cache/` に本体が入る。

- **hookやMCPを同梱しているか(`hooks/`、`.mcp.json`)。** bareは、agentの動作を変えるhook(秘密の値を出力から伏せるhookを除く)とMCPを置かない設定である。同梱していれば「〜だけ足す」の意味が変わる。
- **`~/.claude/` を固定で読み書きする箇所があるか(本体を `~/.claude` や `.claude/` でgrepする)。** 設定を書くskillや会話の履歴を読むskillは、`CLAUDE_CONFIG_DIR` を見ずに本体のディレクトリを指すことがある。`~/.claude/rules` は本体のClaude Code・Codex・OpenCodeが共有するruleへのlinkなので、そこへ書く機能は使わせない。必要な設定はdotfilesに置き、`~/.<agent>-<name>/rules/` へlinkする。
- **Codexでどこまで動くか。** Claude Code向けのpluginは、Codexではskillだけが読まれ、subagentの定義は登録されない。ホームの `~/.agents/skills` のskillは関数で無効にできるが、Codexの組み込みskillと作業中のrepositoryの `.agents/skills` は残る。
- **OpenCodeでどこまで動くか。** OpenCodeはClaude Code向けのpluginを入れられない。skillは設定の `skills` で本体のディレクトリを指して読ませ、subagentの定義はOpenCodeの書式に直した写しを置く。pluginがCursorやClaude Codeの用語(tool名、モデル名)で書かれていれば、どこまで読み替えを用意するかをユーザーと決める。

## CLIの挙動

確かめた版は、claude 2.1.332、codex-cli 0.172.0、opencode 2.4.2、mise 2026.11.14である。版が進んでいたら、当てにする項目を確かめ直す。

| 事実                                                                                                                                                                                                                                                      | 影響                                                                                                                                                                 |
| --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Codexは `CODEX_HOME` に関係なく `$HOME/.agents/skills` を読む。`--enable skip_host_skill_discovery` を付けても変わらず、`skills.include_instructions=false` はpluginのskillまで消す                                                                       | 関数の中で `~/.agents/skills/*/SKILL.md(N)` を列挙し、`-c 'skills.config=[...]'` で起動のたびに無効にする(`codex-bare` が見本)。関数を通さない起動では無効にならない |
| `skills.config` の `{path="<パス>",enabled=false}` は、SKILL.mdのパスを書くとそのskillを無効にし、ディレクトリを書いても無効にならない。0件の `skills.config=[]` も受け付ける                                                                             | 1件ずつ並べる。`~/.agents` が無い環境でも同じ形で起動できる                                                                                                          |
| Codexは `CODEX_HOME` のディレクトリが無いと `failed to resolve CODEX_HOME` で失敗する                                                                                                                                                                     | setup scriptで先に `mkdir -p` する                                                                                                                                   |
| Codexは、登録だけあって取得していないmarketplaceがあると `failed to load marketplace(s)` で失敗する                                                                                                                                                       | 登録をテンプレートに書かない                                                                                                                                         |
| Codexは `.claude-plugin/marketplace.json` のmarketplaceを読める                                                                                                                                                                                           | Claude Code向けのmarketplaceをそのまま `codex plugin marketplace add` に渡せる                                                                                       |
| `claude plugin marketplace add`、`claude plugin install -s user`、`codex plugin marketplace add`、`codex plugin add` は、繰り返しても成功する                                                                                                             | setup scriptに、入っているかの判定が要らない                                                                                                                         |
| pluginの本体は、どちらも設定ディレクトリの `plugins/cache/<marketplace>/<plugin>/<version>/` に入る                                                                                                                                                       | CIは、このディレクトリが在ることを確かめる                                                                                                                           |
| Claude Codeは `$CLAUDE_CONFIG_DIR` の `settings.json`・`rules/`・`skills/` を読み、ログインも設定ディレクトリごとに要る                                                                                                                                   | profileに足すruleやmodは、設定ディレクトリの中へlinkする                                                                                                             |
| Codexの `--profile <name>` は、`$CODEX_HOME/<name>.config.toml` を `config.toml` の上に重ねる。ファイルが無くても起動でき、status lineの `profile` 項目に `profile: <name>` と出る                                                                        | 関数で `-p <name>` を付け、bareのテンプレートの `status_line` にある `profile` で起動方法を出す                                                                      |
| `--profile` を付けると、TUIで変えた設定(`/model` など)は `<name>.config.toml` に書かれる。`codex mcp add` は `config.toml` に書く                                                                                                                         | TUIで変えた値はテンプレートより優先され、マージでは戻らない                                                                                                          |
| `--profile` は、`login`・`plugin`・`features` などのサブコマンドでは `--profile only applies to runtime commands` で失敗する                                                                                                                              | 関数は、それらのサブコマンドのときだけ `-p` を付けない                                                                                                               |
| `--profile` や、機能のon/off以外の `-c` を付けると、TUIは常駐サーバー(`daemon_auto_start`)を使わず、プロセス内で動く。起動時の警告に `requires embedded mode` と出る                                                                                      | 関数で起動したsessionは、常駐サーバーの状態に左右されない                                                                                                            |
| マージは、テンプレートからキーごと消した変更を展開先へ反映しない(配列の中身の変更は反映する)                                                                                                                                                              | bareからキーを消したときは、profileの展開先に残る                                                                                                                    |
| `mise dot apply` は、展開元が1つでも無いと `sources do not exist` で失敗し、他の宣言も展開しない                                                                                                                                                          | apmが入れるskillのように後から入るものは展開元にできない。setup scriptで、入った後にlinkする(pstackの共有skillが見本)                                                |
| `OPENCODE_CONFIG_DIR` は共有サーバーには反映されず、`--standalone` か自分で立てた `opencode serve` でだけ設定ディレクトリが替わる。認証とsessionのDBはデータのディレクトリにあり、本体と共有される                                                        | 関数で `--standalone` を付ける(`opencode --standalone <subcommand>` の順で通る)。ログインは要らず、sessionは本体と同じ一覧に入る                                     |
| OpenCodeは、plugin、agentの定義、TUIの設定 `cli.json` も設定ディレクトリから読む。`cli.json` の `plugins` の相対パスは、設定ディレクトリから解決される                                                                                                    | profileに要るpluginは設定ディレクトリへlinkする。Herdrの連携は `setup_herdr.sh` がlinkして登録する                                                                   |
| OpenCodeは、設定ディレクトリの `opencode.json` を `opencode.jsonc` より先に読み、`OPENCODE_CONFIG_CONTENT` を最後に読む。`permissions` は後に読んだ規則が勝つ                                                                                             | 本体の `opencode.jsonc` にある `*` の規則より弱めたい許可は、profile用の `opencode.json` に書いても負ける。`opencode.jsonc` か `OPENCODE_CONFIG_CONTENT` に書く      |
| `OPENCODE_DISABLE_CLAUDE_CODE=1` は、`~/.claude/skills` と `CLAUDE.md`(作業中のrepositoryのものも)を読まなくするが、`~/.agents/skills` は外れない。`policies` の `skill.use` をdenyしたskillは一覧から消え、`permissions` の `skill` のdenyでは一覧に残る | 関数で `~/.agents/skills` を列挙し、`OPENCODE_CONFIG_CONTENT` のpoliciesで拒否する(`opencode-pstack` が見本)                                                         |
| OpenCodeは、`disable-model-invocation: true` のskillをモデルの一覧に出さないが、`@<id>` の名指しと、skill toolへのID指定では読み込む。skillを読み込むと、そのskillのディレクトリをモデルに伝える                                                          | Claude Codeで `/<plugin>:<name>` と打って使うskillは、OpenCodeでは名指しで使う。skillからの相対パスの参照は、linkを通したパスで解決される                            |
| OpenCodeのagentの定義は、`mode` が無いと主agentになる。`model` は `provider/model#variant` の形で、subagentを起動するtoolの `model` 引数にも同じ形を渡せる                                                                                                | Claude Code向けの定義は、`mode: subagent` を足し、`model` を消した写しをsetup scriptで作る                                                                           |
| skillの一覧は `opencode api --server <url> GET /api/skill --param directory=<dir>` で、モデルを呼ばずに見られる。`--standalone` で1回だけ立つサーバーでは、読み込みより先に空で返る                                                                       | 確かめるときは `opencode serve --hostname 127.0.0.1 --port <port>` を立てる。サーバーに `OPENCODE_SERVER_PASSWORD`、clientに同じ値の `OPENCODE_PASSWORD` が要る      |
| apm (0.39.4)は、OpenCodeのMCPを `~/.config/opencode/opencode.json` に固定で書き、`OPENCODE_CONFIG_DIR` を見ない。OpenCodeは、`OPENCODE_CONFIG` で指定したファイルを設定ディレクトリのファイルの後に読み、ファイルが無くても起動する                       | profileへは、関数で `OPENCODE_CONFIG` に本体の `opencode.json` を渡して同じMCPを読ませる(`opencode-pstack` が見本)                                                   |
| `opencode mcp list` は、MCPがつながっていても `No MCP servers configured` と出す                                                                                                                                                                          | MCPを確かめるときは、`opencode serve` を立てて `opencode api --server <url> GET /api/mcp --param directory=<dir>` を見る                                             |
| oxfmtは、Markdownの `#` で始まる行を見出しとして扱い、前後に空行を入れる                                                                                                                                                                                  | pluginが書式を決めている `.md` は、`.oxfmtrc.json` と `.pre-commit-config.yaml` で除外する                                                                           |

## 確かめ方

実環境の `~/.claude*`・`~/.codex*`・`~/.opencode-*` を作らず、変えない。確認はすべて一時ディレクトリで行い、`install.sh` は実行しない。

1. **展開**: 宣言と展開元のファイルを置いた後、確かめるcheckoutの中で `zsh .agents/skills/agent-profile/scripts/deploy_to_temp.sh '<pattern>'` を実行する。`<pattern>` は展開先に合わせる正規表現で、pstackなら `'\.(claude|codex|opencode)-pstack/'` である。合う宣言だけが一時ディレクトリへ展開され、そのパスが出力の最後の行になる(以下 `$T`)。`mise dot apply` を直接実行しない。展開先を引数に付け忘れると、実環境の宣言まで適用される。
2. **install**: `HOME=$T zsh script/setup/setup_<name>.sh` を2回実行し、どちらも終了コード0であることを見る。偽のHOMEでも実物のCLIが動き、ログインは要らない。
3. **入ったもの**: `CLAUDE_CONFIG_DIR=$T/.claude-<name> claude plugin list --json` と `CODEX_HOME=$T/.codex-<name> codex plugin list` で、入って有効になっていることを見る。OpenCodeは、`OPENCODE_CONFIG_DIR=$T/.opencode-<name>` を付けた `opencode debug config --standalone`・`opencode plugin list --standalone`・`opencode debug agents --standalone` で、読まれる設定、plugin、agentを見る。
4. **Codexに見えるskill**: 目印のskillを `$T/.agents/skills/<目印>/SKILL.md` として置く。空のディレクトリで `HOME=$T zsh -c 'source <checkoutのroot>/config/dot_config/zsh/agents.zsh; eval "codex-<name> debug prompt-input hi"'` を実行する。モデルに見えるpromptが出るので、読み込まれたskillが分かる。ログインは要らない。目印のskillが出ず、`### Skill roots` に `.agents/skills` で終わるrootが無ければ、ホームのskillを切り離せている。関数を通さずに `CODEX_HOME` だけを変えて実行すると、無効の指定が付かず、確かめたことにならない。
5. **OpenCodeに見えるskill**: `$T/.dotfiles` をcheckoutへlinkし、目印のskillを `$T/.agents/skills/<目印>/SKILL.md` として置く。`HOME=$T` で `agents.zsh` を読み込み、関数の `--standalone` を外したもの(`eval "$(functions _run_agent_profile | sed 's/--standalone //')"`)で `serve` を立て、skillの一覧のAPIを見る。目印のskillが無く、残すskillとpluginのskillだけが並んでいれば、ホームのskillを切り離せている。
6. **関数**: `mise which` が環境変数と引数だけを出力する偽のCLIを返すようにして `agents.zsh` を読み込み、関数を呼ぶ。
7. **マージとの両立**: 展開の後にinstallを行い、もう一度 `deploy_to_temp.sh '<pattern>' $T` を実行する。`all edits are applied` と出れば、installがbareのキーを消していない。

Claude Codeに読み込まれるskillとruleは、sessionを起動しないと見られない。モデルを呼ぶ確認(`claude -p` など)とログインは、実行する前にユーザーへ確認する。環境にAPIキーがあると、ログインしていなくても実行できて課金される。OpenCodeは `XDG_DATA_HOME` が設定されていると、偽のHOMEでも本体の認証とsessionのDBを使うので、モデルを呼ぶと本体の一覧にsessionが残る(`opencode run --archived` で一覧から外せる)。確認が取れなければ、人間が確かめる項目として報告に残す。

## よくある間違い

- 偽のHOMEへmiseの設定をlinkして `mise dot apply` を全体に実行する。偽のHOMEでのmiseの挙動は確かめておらず、全部の宣言を展開することになる。同梱のscriptを使う。
- bareのテンプレートを写したprofile用の `settings.json` や `config.toml` を置く。
- profileを足したのに、`AGENTS.md` のmodの展開先を直し忘れる。
