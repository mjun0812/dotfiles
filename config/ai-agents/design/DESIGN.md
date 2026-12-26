---
version: alpha
name: mjun
description: shadcn/uiを基にした白黒のデザイン。ドキュメントサイト、ツールの紹介ページ、小さなWebアプリに使う。
colors:
  light:
    background: "#ffffff"
    surface: "#fafafa"
    muted: "#f4f4f5"
    foreground: "#09090b"
    body: "#18181b"
    muted-foreground: "#606069"
    border: "#e4e4e7"
    border-strong: "#d4d4d8"
    primary: "#09090b"
    primary-foreground: "#ffffff"
    destructive: "#e7000b"
  dark:
    background: "#09090b"
    surface: "#151517"
    muted: "#27272a"
    foreground: "#fafafa"
    body: "#f4f4f5"
    muted-foreground: "#a1a1aa"
    border: "#29292d"
    border-strong: "#3f3f46"
    primary: "#fafafa"
    primary-foreground: "#09090b"
    destructive: "#ff6467"
typography:
  display:
    fontFamily: sans-serif
    fontSize: 3.25rem
    fontWeight: 650
    lineHeight: 1.25
    letterSpacing: -0.045em
  h1:
    fontFamily: sans-serif
    fontSize: 2rem
    fontWeight: 600
    lineHeight: 1.7
    letterSpacing: -0.035em
  h2:
    fontFamily: sans-serif
    fontSize: 1.5rem
    fontWeight: 600
    lineHeight: 1.7
    letterSpacing: -0.035em
  h3:
    fontFamily: sans-serif
    fontSize: 1.2rem
    fontWeight: 600
    lineHeight: 1.7
    letterSpacing: -0.035em
  lead:
    fontFamily: sans-serif
    fontSize: 1.1rem
    fontWeight: 400
    lineHeight: 1.7
  body:
    fontFamily: sans-serif
    fontSize: 1rem
    fontWeight: 400
    lineHeight: 1.75
  card-title:
    fontFamily: sans-serif
    fontSize: 1rem
    fontWeight: 600
    lineHeight: 1.5
    letterSpacing: -0.025em
  card-body:
    fontFamily: sans-serif
    fontSize: 0.89rem
    fontWeight: 400
    lineHeight: 1.6
  label:
    fontFamily: sans-serif
    fontSize: 0.9rem
    fontWeight: 550
    lineHeight: 1.5
  nav:
    fontFamily: sans-serif
    fontSize: 0.875rem
    fontWeight: 400
    lineHeight: 1.7
  caption:
    fontFamily: sans-serif
    fontSize: 0.8125rem
    fontWeight: 400
    lineHeight: 1.55
  metric:
    fontFamily: sans-serif
    fontSize: 1.75rem
    fontWeight: 650
    lineHeight: 1
    letterSpacing: -0.03em
  code:
    fontFamily: monospace
    fontSize: 0.8125rem
    fontWeight: 400
    lineHeight: 1.75
rounded:
  sm: 0.4rem
  md: 0.55rem
  lg: 0.8rem
  xl: 0.875rem
  full: 9999px
spacing:
  xs: 0.25rem
  sm: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  card: 1.3rem
  stage: 3.6rem
  page-max: 70rem
  nav-max: 78rem
  nav-height: 4rem
motion:
  state-change:
    duration: 150ms
    delay: 0ms
    timingFunction: ease
components:
  button-primary:
    backgroundColor: "{colors.light.primary}"
    textColor: "{colors.light.primary-foreground}"
    typography: "{typography.label}"
    rounded: "{rounded.md}"
    height: 2.5rem
    padding: 0 1.1rem
  button-outline:
    backgroundColor: "{colors.light.background}"
    textColor: "{colors.light.foreground}"
    typography: "{typography.label}"
    rounded: "{rounded.md}"
    height: 2.5rem
    padding: 0 1.1rem
  button-outline-hover:
    backgroundColor: "{colors.light.surface}"
  search:
    backgroundColor: "{colors.light.muted}"
    textColor: "{colors.light.muted-foreground}"
    rounded: "{rounded.md}"
    height: 2.125rem
  nav-item-active:
    backgroundColor: "{colors.light.muted}"
    textColor: "{colors.light.foreground}"
    rounded: "{rounded.sm}"
    padding: 0.25rem 0.75rem
  card:
    backgroundColor: "{colors.light.background}"
    textColor: "{colors.light.foreground}"
    rounded: "{rounded.lg}"
    padding: "{spacing.card}"
  card-hover:
    backgroundColor: "{colors.light.surface}"
  figure-card:
    backgroundColor: "{colors.light.background}"
    textColor: "{colors.light.body}"
    rounded: "{rounded.xl}"
    padding: "{spacing.lg}"
  code-inline:
    backgroundColor: "{colors.light.muted}"
    textColor: "{colors.light.body}"
    rounded: "{rounded.sm}"
    padding: 3px 6px
  code-block:
    backgroundColor: "{colors.light.surface}"
    textColor: "{colors.light.body}"
    typography: "{typography.code}"
    rounded: "{rounded.md}"
---

# DESIGN.md

## Overview

白い紙に黒いインクで刷ったような、静かで読みやすい画面にする。
配色と形はshadcn/uiのzincに近い無彩色を使い、UIにアクセントカラーを持たない。
色が付くのは、製品のロゴ、実際の出力、エラーなど、色そのものに意味がある箇所だけにする。

画面で最も目立つのは、そのツールが何をするかを示す1枚の図である。
見出し、ボタン、カードは図を引き立てる側に回り、装飾を持たない。

手本は[BookmarkBridgeのサイト](https://mjunya.com/BookmarkBridge/ja/)とする。
判断に迷ったら、このサイトの見え方に合わせる。
各要素の実物は`@design-preview.html`で確かめられる。

## Colors

階層は色相ではなく明度で作る。

- **foreground**: 見出し、選択中の項目、主ボタンの塗りに使う。
- **body**: 本文に使う。見出しよりわずかに弱い。
- **muted-foreground**: 説明文、選択していないナビゲーション、表の見出し、単位に使う。これより薄い文字は使わない。
- **surface**: hoverしたカード、コードブロック、プレビュー欄の背景に使う。
- **muted**: 検索欄、選択中の項目、インラインコード、グラフの溝に使う。
- **border**: カード、表、ナビゲーションの境界に使う。
- **border-strong**: 点の背景、図の接続線、hoverした入力欄に使う。
- **destructive**: エラーと取り消せない操作だけに使う。値はshadcn/uiの標準から取った。

初回はOSの設定によらずライトモードで開く。
利用者がダークモードを選んだら、その選択を次回以降も保つ。
ダークモードではカードの背景をページと同じ色にし、境界線だけで区切る。
主ボタンは白い塗りに黒い文字へ反転する。

グラフでは注目する系列をforeground、比較対象を`#8e8e8e`で塗る。

## Typography

Webフォントは読み込まず、OSの書体を使う。
トークンの`sans-serif`と`monospace`は次の並びを指す。

```css
--font-sans: "Inter var", -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
--font-mono: Menlo, Monaco, Consolas, "Courier New", monospace;
```

- 大きい文字ほど字間を詰める。本文の字間は変えない。
- displayは画面幅に応じて`clamp(2rem, 4.2vw, 3.25rem)`で縮める。欧文が多い短い見出しは、字間を-0.06emまで詰めてよい。
- 太さは400、550、600、650の4つに絞る。550はボタンと選択中の項目、650はdisplayとmetricだけに使う。
- 日本語の見出しと短い説明文には`word-break: auto-phrase`を指定し、文節の途中で改行させない。
- 中央揃えの文章には`text-wrap: balance`を指定する。
- 数値を並べる表やグラフには`font-variant-numeric: tabular-nums`を指定する。
- 単位は数値より小さくし、muted-foregroundで添える。

## Layout

トップページは次の順に並べる。

1. 中央揃えの見出し、1〜2文の説明、ボタン2つ
2. ツールの動作を示す図
3. 必要なら、図の根拠になる表
4. 次に読むページへのカード2〜3枚

トップページの幅は最大70rem、上の余白は`clamp(3rem, 6vw, 5rem)`とする。
説明文は40remで折り返す。
ナビゲーションの中身は78remに収め、製品名と項目を左、検索と切り替えを右に置く。

文書ページは、左にサイドバー、中央に本文、右に目次を置く3列にする。
本文は700px前後の行長に保つ。
h2の上は3rem、下は1.25rem空け、段落の間は1.25rem空ける。

設定画面のように入力と結果が対になるページは、左に入力、右に結果を置く。
結果の欄は`position: sticky`で追従させる。

幅760px以下ではカードを1列にし、左右の余白を1remに縮める。
図は縦に積まず、余白と文字を縮めて横の関係を保つ。
幅390pxで横にはみ出さないことを確かめる。

## Elevation & Depth

奥行きは1pxの境界線で示し、影は輪郭を補う程度に抑える。

| 対象               | 影                                                 |
| ------------------ | -------------------------------------------------- |
| ボタン、カード、表 | `0 1px 2px #00000005, 0 1px 0 #0000000f`           |
| 図の中のカード     | `0 12px 25px -12px #18181b20, 0 2px 5px #18181b07` |
| 図の中の端末       | `0 20px 40px -20px #18181b60`                      |

ナビゲーションと文書ページの本文には影を付けない。

## Shapes

角丸は要素の大きさに合わせて広げる。

- **sm**: サイドバーの項目、インラインコード、小さな入力欄
- **md**: ボタン、検索欄、コードブロック、選択肢
- **lg**: カード、表、フォームの区画
- **xl**: 図の中のカードと端末
- **full**: グラフの棒、スイッチ、状態を示す点

## Motion & Micro-interaction

hoverでは背景色か境界線だけを変え、要素を動かしたり拡大したりしない。
主ボタンはhoverで`opacity: 0.85`にする。
スイッチのつまみなど、位置で状態を示す要素に限り150msで動かす。
`prefers-reduced-motion`が有効なら、その動きを省く。
スクロールに合わせた出現や、ループする動きは使わない。

## Voice & Content Strategy

- **見出し**: 何をするツールかを1行で書く。例は「SafariとChromeのブックマークを同期」「日本語に特化した高速なtextlint」。
- **説明文**: 利用者に起きることを具体的に書く。例は「どちらのブラウザで編集しても、もう一方に反映。」。
- **ボタン**: 行き先か操作の名前を短く書く。例は「インストール」「ルール一覧」。「詳しくはこちら」とは書かない。
- **カードの題名**: 利用者がしたいことを書く。例は「バックアップから戻す」。
- **数値**: 計測した値だけを載せ、条件を書いたページへリンクする。
- **エラー**: 何が起きたかと、次にする操作を書く。

誇張、感嘆符、絵文字は使わない。
日本語と英語のページでは、同じ構成と情報量を保つ。

## Components

- **ボタン**: 主ボタンは1画面に1つだけ置き、隣にはoutlineを添える。進む操作のアイコンは文字の右、種類を示すアイコンは文字の左に置く。
- **ナビゲーション**: 高さ4remで、下に境界線を引く。選択していない項目はmuted-foregroundにする。
- **検索欄**: mutedの塗りで枠線を見せず、右端にショートカットキーを示す。hoverでborder-strongの枠を出す。
- **サイドバー**: 項目の高さは2rem。選択中の項目はmutedの背景と太さ550で示し、左の縦線にforegroundの印を重ねる。
- **カード**: 全体を1つのリンクにする。左上にアイコン、右上に斜めの矢印、その下に題名と1〜2文の説明を置く。
- **表**: 外枠と行の境界だけに線を引き、縦線と縞模様は使わない。数値は右揃えにし、注目する列だけ太さ600にする。
- **フォームの区画**: カードと同じ枠に入れ、題名を枠の内側に置く。補足はcaptionで題名か項目の直下に書く。
- **選択肢**: 選択中はforegroundの枠線とmutedの背景で示す。
- **リンク**: 文章中ではforegroundの文字に下線を付ける。下線はmuted-foregroundとし、`text-underline-offset: 0.22em`で離す。
- **フォーカス**: `outline: 2px solid`をforegroundで描き、3px離す。

### 主役の図

図は画像を貼らず、HTMLとCSSとSVGで描く。
文字が拡大しても読め、テーマの切り替えにも追従するためである。

- ツールが扱う実物を小さく再現する。BookmarkBridgeは同じブックマークを持つ2つのブラウザ、jafixは実際の出力を映した端末を描く。
- 仕組みを示す中心の1点だけをforegroundで塗り、残りは白いカードと細い線で描く。
- 背景には16px間隔の点を敷き、周囲へ向けて消す。
- 端末の出力は本来の色で描く。サービスのアイコンはIconographyの節に従う。
- `role="img"`と`aria-label`で、図が示す内容を文章でも伝える。

```css
.stage::before {
  content: "";
  position: absolute;
  inset: 0;
  z-index: -1;
  background: radial-gradient(var(--border-strong) 0.9px, transparent 1px) center / 16px 16px;
  mask-image: radial-gradient(ellipse, black 36%, transparent 74%);
}
```

端末は両テーマで暗いままにする。
背景は`#18181b`、文字は`#e4e4e7`、枠は`#3f3f46`とする。

## Do's and Don'ts

- Do: 最初に、ツールの動作を示す図の題材を決める。
- Do: 強調には、太さ、明度、余白を使う。
- Do: ライトとダークの両方、幅1440pxと390pxで表示を確かめる。
- Do: 本文と背景のコントラスト比を4.5:1以上に保つ。
- Don't: 青や紫のアクセント、グラデーションの塗り、光る影を足さない。
- Don't: 見出しの上に、製品名の繰り返しや小さなラベルを置かない。
- Don't: アプリ画面のスクリーンショットを縮小して、主役の図の代わりにしない。
- Don't: カードを入れ子にしない。
- Don't: アイコンを色付きの丸や四角の背景に載せない。

## Logo

ロゴはツールの働きを表す単純な図形1〜2個で作る。

- 角丸の四角に図形を置く。角の半径は一辺の約23%とする。
- 地の色`#f7f6f3`と、ごく薄い黒の縁(`#000`の18%)は全ツールで共通にする。
- 図形の色はツールごとに1〜2色を選ぶ。BookmarkBridgeは青`#1a5fe0`とオレンジ`#f2a11c`を使う。
- ダークモードでも色を変えない。
- アプリ、拡張機能、サイトで同じ図形を使う。
- ロゴの色をボタン、リンク、グラフに広げない。
- 16pxでも図形を見分けられることを確かめる。

## Iconography

アイコンは役割で3種類に分け、入手元を変える。

| 種類                   | 入手元                               | 色                     |
| ---------------------- | ------------------------------------ | ---------------------- |
| 操作や種類を示すグリフ | [lucide](https://lucide.dev)         | 文字色(`currentColor`) |
| 実在するサービス       | 下のアイコン集か各社のブランドページ | 公式の色               |
| 自分のツール           | Logoの節に従って自作                 | ツールごとに決めた色   |

- グリフは1rem、線幅2とする。カードの先頭に置くものだけは1.25rem、線幅1.7にする。
- Reactでは`lucide-react`、それ以外では`lucide-static`のSVGを使う。形を手で書き写さない。
- サービスのアイコンは、まずアイコン集から公式のSVGを探す。色と縦横比は変えない。
- 図の中に置く24px以下のアイコンは、CSSで似せて描いてもよい。それより大きいものと、ロゴとして単独で置くものには公式のSVGを使う。
- VercelやGitHubのように単色のものは、テーマに合わせて黒と白を切り替える。
- サービスのアイコンは、そのサービスを指す箇所だけに置く。飾りや提携を示す目的では使わない。
- サービスのアイコンを使う前に、各社の利用条件を確かめる。
- アイコンだけのボタンには`aria-label`を付け、文字に添えるアイコンは`aria-hidden="true"`にする。

サービスのアイコンは、次の順に探す。

1. [svgl](https://svgl.app): 有名なサービスのロゴ。`npx shadcn@latest add @svgl/<name>`でも取り込める。
2. [SVG Logos](https://icon-sets.iconify.design/logos/): svglに無いサービスのロゴ。
3. [Devicon](https://icon-sets.iconify.design/devicon/): プログラミング言語と開発ツール。
4. [Simple Icons](https://icon-sets.iconify.design/simple-icons/): 文字色に揃える単色のロゴ。

2から4は[Iconify](https://iconify.design)でまとめて検索できる。

## shadcn/ui Mapping

色のトークン名はshadcn/uiの変数名に合わせてあり、`light`は`:root`、`dark`は`.dark`へそのまま移せる。
次の項目はshadcn/uiの標準と異なるため、個別に設定する。

| 対象                                        | 設定                                                               |
| ------------------------------------------- | ------------------------------------------------------------------ |
| `--card`、`--popover`                       | `background`と同じ値。ダークモードでも明るくしない                 |
| `--secondary`、`--accent`                   | `muted`と同じ値                                                    |
| `--input`                                   | `border`と同じ値                                                   |
| `--ring`                                    | `foreground`と同じ値。半透明の輪ではなく、離した実線で描く         |
| `--surface`、`--body`、`--border-strong`    | 標準に無いため、変数を追加して`@theme inline`に登録する            |
| `--radius-md`、`--radius-lg`、`--radius-xl` | 順に`rounded.sm`、`rounded.md`、`rounded.lg`                       |
| `--radius-2xl`                              | `rounded.xl`                                                       |
| `Button`                                    | `default`を`button-primary`、`outline`を`button-outline`に合わせる |

shadcn/uiを使わないサイトでは、使っているテーマの変数へ同じ役割で割り当てる。
Rspressでの割り当ては、BookmarkBridgeの`website/style.css`にある。
