# 色の管理

色の値はテーマファイルにしか書かない。各ツールの config は
[vanadis](https://github.com/torabit/vanadis) がテンプレートから生成する。

```
vanadis/.config/vanadis/     dotter でリンクする。git 管理する
├── config.toml              [auto] [cycle] と [[targets]]
├── templates/<target>/      テンプレート
└── themes/*.toml            パレット

~/.config/<tool>/...         vanadis が生成する。リンクしない。git 管理しない
~/.claude/themes/            同上。Claude Code のカスタムテーマだけここ
~/.local/state/vanadis/      どのテーマを適用中か。git 管理しない
```

生成物はリポジトリに入らない。テーマを切り替えても dotfiles に差分は出ない。
逆に、vanadis を入れていないマシンでは dotter deploy しても色付きの config は手に入らない。

## 色を変える

1. `vanadis/.config/vanadis/themes/<theme>.toml` を編集する
2. `vanadis apply <theme> --diff` で差分を見る
3. `vanadis apply <theme>` を実行する

`vanadis check` は生成物がテンプレートの出力と一致するかを検証する。生成物を直接
編集してしまった場合はここで落ちる。編集はテンプレートに移す。

## テーマを切り替える

```zsh
vanadis apply papercolor-dark
vanadis apply --variant dark    # config.toml の [auto] を引く
vanadis cycle                   # [cycle] の順に 1 つ進める
```

## テーマ

| id | variant | 出どころ |
| --- | --- | --- |
| `papercolor-light` | light | PaperColor Light を手で書き起こしたもの |
| `papercolor-dark` | dark | `vanadis import base24/papercolor-dark` |

`papercolor-dark` は import したままではテンプレートが読むトークンを持たない。
`colors.purple` / `brown` / `slate`、`[diff]` の 4 つ、`[text]` の 3 つを足してある。
テーマを増やすときも同じ 10 個が要る。`vanadis check <新テーマ>` が名前を列挙する。

## 生成物とテンプレートの 2 つの型

テンプレートには 2 つの型がある。どちらに属するかで、手書きの設定を隣に置けるかが
変わる。

**型 A（色だけの生成物）**: 色だけを持つ生成物を作り、手書きの設定ファイルから読む。
生成物は編集しない。読む側は自由に編集してよい。

| target | 生成物 | 読む側（手書き、自由に編集可） |
| --- | --- | --- |
| nvim | `~/.config/nvim/lua/vanadis.lua` | 手書きの `lua/palette.lua` だけが読む |
| zsh | `~/.config/zsh/fzf.opts` | `.zshrc` の `FZF_DEFAULT_OPTS_FILE` が指す |
| lazygit | `~/.config/lazygit/theme.yml` | `LG_CONFIG_FILE` で `config.yml` とマージ |
| ghostty (macOS) | `~/.config/ghostty/theme.conf` | `config` の `config-file = theme.conf` |
| rio (WSL) | `~/.config/rio/themes/vanadis.toml` | `rio/config.toml` が `theme = "vanadis"` で引く |

**型 B（全文生成）**: ファイル全体が生成される。ツールに include 機構が無いか、
元々ほぼ色だけのファイルがこれになる。

| target | 生成物 |
| --- | --- |
| bat | `~/.config/bat/themes/vanadis.tmTheme` |
| btop | `~/.config/btop/themes/vanadis.theme` |
| hunk | `~/.config/hunk/config.toml` |
| starship | `~/.config/starship.toml` |
| claude | `~/.claude/themes/vanadis.json` |

型 B のファイルは先頭付近に「生成物。編集は対応するテンプレートを直す」を持つ
(bat の tmTheme は XML 宣言と DOCTYPE が先に来るため 3 行目)。JSON はコメントを
持てないので、claude だけ `_generated` キーで同じことを書いている。Claude Code の
パーサは `name` / `base` / `overrides` しか読まないため、他のキーは無視される。

型 B のツールは dotfiles にパッケージを持たない。config 全体が生成物なので、
リンクする対象が残らない。

**型 C（モードだけ渡す）**: Rex (macOS) は配色をアプリの設定に持ち、ファイルから読まない。
ライトとダークで別のテーマを選べるので、配色は Settings > Themes に一度だけ取り込み、
切り替えでは表示モードだけを渡す。生成物は `{{meta.variant}}` を展開した 1 語である。

| target | 生成物 | 読む側 |
| --- | --- | --- |
| rex | `~/.local/state/vanadis/rex-appearance` | reload が読み、`rex do client.appearance.switch_mode` に渡す |

取り込みは `client.theme.import` で行う。同じファイルでも毎回別のテーマとして追加
されるので、reload には入れない。パレットを変えたときは、次のように描画して取り込み
直し、古いテーマを Settings から消す。

```sh
vanadis render templates/ghostty/theme.conf.in --theme papercolor-dark > /tmp/papercolor-dark.conf
rex do client.theme.import path=/tmp/papercolor-dark.conf
```

`rex do` でアプリを操作するには、Settings > General > Remote Control が要る。

## 出力名にテーマ名を入れない

bat と btop の生成物は `vanadis.tmTheme` と `vanadis.theme` である。btop はテーマ
ディレクトリを列挙して中身を一覧に出すので、`papercolor-light.theme` のままだと
gruvbox に切り替えた後もその名前で並ぶ。

bat はファイル名ではなく tmTheme 内の `name` でテーマを選ぶ。ここは固定名 `vanadis`
を書いてあるので、テーマを切り替えても `.zshrc` の `BAT_THEME` は追随させなくてよい。

Claude Code も同じ形にしてある。カスタムテーマは `~/.claude/themes/<slug>.json` から
読まれ、slug はファイル名である。dotclaude 側の `settings.json` は
`"theme": "custom:vanadis"` を固定で持つので、テーマを切り替えても dotclaude に差分は
出ない。テーマファイルの `base` に `{{meta.variant}}` が入るため、override していない
キーは Claude Code の light / dark 既定に従う。`diff*Dimmed` と `*Shimmer` は対応する
色がパレットに無いので base に任せている。

`overrides` の 25 キーが実際に効いているかは未確認。原色を入れた検証用テーマを
`overrides` / トップレベル平置き / `colors` の 3 通りで試したが、いずれも画面に出な
かった。`base` の light / dark は効く。バイナリの文字列には `name` / `defaultBase` /
`colors` という並びがあり、そちらが正しい形の可能性がある。

## 反映

生成しただけでは効かないツールがある。

| target | 反映方法 | vanadis が走らせるか |
| --- | --- | --- |
| bat | `bat cache --build` が必須。省くとキャッシュ済みのテーマを配り続ける | する |
| starship | 次のプロンプトで反映される | 走らせるものが無い |
| claude | テーマディレクトリを監視している様子。効かなければ再起動 | 未確認のため空にしてある |
| zsh (fzf) | 次に fzf を起動したとき。`FZF_DEFAULT_OPTS_FILE` を毎回読む | 走らせるものが無い |
| ghostty | `pkill -USR2 -x ghostty`。設定ファイルは監視しない。1.2 以降は SIGUSR2 で読み直す。他の signal は落とすので送らない | する |
| nvim | 走っている nvim の socket へ貼り直しを投げる | する (`vanadis-reload-nvim`) |
| rex | `rex do client.appearance.switch_mode`。Rex が起動していなければ何もしない | する |
| rio | `rio-sync` で Windows 側へコピー。Rio が保存を検知して再読み込みする | する |
| btop / hunk / lazygit | 再起動 | コマンドが無い |

## Rio は Windows 側にある

Rio は Windows ネイティブアプリで、`%LOCALAPPDATA%\rio\` を読む。symlink では繋げない
(WSL2 が VHD 方式になった影響で、WSL 起動前は Windows 側からリンク先を解決できない)。
だから WSL 側に置くだけでは届かず、コピーが要る。

```
dotfiles/rio/config.toml            手書き。hex を持たない
~/.config/rio/themes/vanadis.toml   vanadis が生成する
        |
        | rio-sync
        v
%LOCALAPPDATA%\rio\{config.toml, themes\vanadis.toml}
```

`rio-sync` は WSL だけで有効にする `bin-wsl` パッケージにある。vanadis の rio target が `reload` でこれを呼ぶ
ので、`vanadis apply` と `vanadis cycle` は Rio まで自動で届く。`rio/config.toml` を
手で編集したときは自分で走らせる。

送る順序は theme が先、config.toml が後。理由が 2 つある。順序が逆だと Rio が theme の
無い状態で config を読み、theme の読み込みに失敗する。そして Rio の監視は
`%LOCALAPPDATA%\rio` 直下しか見ておらず (`RecursiveMode::NonRecursive`)、`themes/` の中を
書いても発火しない。config.toml を置き直すことが発火を兼ねる。

`vanadis check` が見るのは WSL 側の `~/.config/rio/themes/vanadis.toml` だけである。
Windows 側のコピーは範囲外で、`rio-sync` が `diff -q` で照合する。

Rio の theme ファイルが差し替えるのは `colors` だけで、`fonts` や `bindings` には
触らない。だから config.toml 側の手書き設定は theme を切り替えても動かない。

## 生成物を選ぶポインタはツール側にある

vanadis はテーマのファイルを書く。そのファイルを選ぶポインタはツール側にあり、
vanadis の管理外に置かれる。ポインタが既定値のままだと、生成物は誰にも読まれずに
置かれ続ける。テーマを切り替えても何も起きないのはたいていこれ。

| target | ポインタ | 置き場 |
| --- | --- | --- |
| bat | `BAT_THEME='vanadis'` | `.zshrc` |
| zsh (fzf) | `FZF_DEFAULT_OPTS_FILE` | `.zshrc` |
| lazygit | `LG_CONFIG_FILE` にカンマ区切りで `theme.yml` を並べる | `.zshenv` |
| nvim | `require("palette")` して `&background` と colorscheme に渡す | `lua/palette.lua` と `lua/plugins/colorscheme.lua` |
| claude | `"theme": "custom:vanadis"` | dotclaude の `settings.json` |
| btop | `color_theme = "vanadis"` | `btop/.config/btop/btop.conf` |

btop は `.theme` を拡張子なしの名前でも照合するので、値は `vanadis` でよい。
btop は終了のたびに `btop.conf` 全体を書き戻す。設定を変えると repo に差分が出る。

## ANSI 16 色と端末背景に乗るものは vanadis では動かせない

ツールの色は 2 種類ある。truecolor で自分の色を持つもの (starship, nvim, fzf, bat) は
vanadis がそのまま動かせる。ANSI 16 色名と端末の既定背景に乗るものは動かせない。
16 色名は端末エミュレータのパレットを引くため。

SSH 先で vanadis を回しても、端末は手元にあるので届かない。手元の端末側にも vanadis を
入れて同じ variant を適用しないと、明るい背景に暗いツール配色が乗る形になる。

見落としやすい形が 2 つある。

starship はセクションを書かないモジュールに既定のスタイルを使う。`[username]` の
`bold yellow` と `[hostname]` の `bold dimmed green` がそれで、どちらも ANSI 色名。
`style` を明示するまでテーマに追随しない。

lazygit の既定テーマも `green` `blue` `default` のような ANSI 色名で書かれている。
`theme.yml` が上書きしているキー以外は端末のパレットが決める。

## 色ではない値もテーマに追随させる

variant で切り替わるのは色だけではない。`--color=light` や、別ツールが持つ自前の
テーマ名がそのまま残ると、dark を適用しても fzf と delta だけ light のままになる。

| 場所 | テンプレートの書き方 |
| --- | --- |
| fzf の `--color=light` | `--color={{meta.variant}}` |
| delta の `--light` | `--{{meta.variant}}` |
| delta の `--syntax-theme` | `{{text.delta-syntax-theme}}` |
| hunk の `base` | `{{text.hunk-base}}` |
| nvim の `&background` | `{{meta.variant}}` |
| nvim の colorscheme 名 | `{{text.nvim-base}}` |
| hunk の `theme` / `label` | `{{meta.id}}` / `{{meta.name}}` |

`vanadis check` はこれを拾えない。どれも有効な値なので、生成物は clean のまま通る。
テンプレートを書くときに一度掃く。

## トークンを追加する

1. テーマの `[colors]` に生の hex を足す。既にある色なら足さない
2. 用途に応じて `[role]` に `{{colors.x}}` 参照を足す
3. テンプレートから `{{role.y}}` で参照する
4. 全テーマに同じトークンを足す。足し忘れは `vanadis check <そのテーマ>` が
   `undefined tokens` として行番号付きで出す

`[colors]` の名前は ANSI ロール名ではなく見た目の名前にする。PaperColor は ANSI
スロットの意味を守っておらず、`ansi.10` (Bright Green) はピンクである。ロール名で
命名するとテンプレートが嘘になる。

## ツールを追加する

include 機構を持つなら型 A を選ぶ。手書き設定が生成物にならないので、生成物を直接
編集して次の apply で失う事故が起きない。

1. テンプレートを `vanadis/.config/vanadis/templates/<target>/` に置く。ツールが読む
   ディレクトリには置かない。btop のようにテーマディレクトリを列挙するツールが
   `.in` をテーマとして拾う
2. `config.toml` に `[[targets]]` を足す。`output` は `~/.config/...` を指す
3. `vanadis check <theme> --only <target>` が clean になるまでテンプレートを直す
4. `dotter deploy` でテンプレートをリンクする

`output` がリポジトリの中に解決してはいけない。ディレクトリごとリポジトリへの
symlink になっていると (`.dotter/global.toml` で `recurse = true` を付けていないディレクトリ)、
`~/.config/bat/themes/x` のような普通のパスがリポジトリの中を指す。vanadis は
生成物を rename で被せるので、そのままだとリポジトリが書き換わる。

## 手書きファイルに hex が残っていないか確認する

この設計が成り立つ前提は「手書きファイルに hex を 1 つも書かない」ことである。
生成物はリポジトリに入らないので、除外するものは無い。

```bash
grep -rnIE '#[0-9a-fA-F]{6}' . --exclude-dir=.git --exclude-dir=vanadis
```

`vanadis/` はテンプレートとテーマなので hex を持つのが正しい。それ以外にヒットが
出たら、コメントであっても hex をトークン参照に置き換える。パレットを変えたときに
コメントだけが嘘になるのを防ぐため、値を直接書いた説明文はコメントであっても残さない。
