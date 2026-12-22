
# ── Environment ──────────────────────────────────────────────
export XDG_CONFIG_HOME="$HOME/.config"
export EDITOR=nvim
# HOMEBREW_PREFIX と DOTFILES_OS は .zshenv が決める。
eval "$(${HOMEBREW_PREFIX}/bin/brew shellenv)"

# ── PATH ─────────────────────────────────────────────────────
# .zshenv でも入れている。brew shellenv がこの上で brew を前に積むので、
# 対話シェルで ~/.local/bin を brew より前に戻すためにここでもう一度置く。
export PATH="$HOME/.local/bin:$PATH"
export PATH="$HOME/go/bin:$PATH" # go install targets (gopls, staticcheck, ...)
PATH=~/.console-ninja/.bin:$PATH

# ── Options ──────────────────────────────────────────────────
setopt correct
setopt extendedglob
setopt nocaseglob
setopt rcexpandparam
setopt nocheckjobs
setopt numericglobsort
setopt auto_cd

# ── History ──────────────────────────────────────────────────
HISTFILE=~/.zhistory
HISTSIZE=1000
SAVEHIST=500
setopt inc_append_history
setopt histignorealldups
unsetopt share_history

# ── Completion ───────────────────────────────────────────────
zstyle ':completion:*' completer _complete
zstyle ':completion:*' matcher-list '' 'm:{[:lower:][:upper:]}={[:upper:][:lower:]}' '+l:|=* r:|=*'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' rehash true
zstyle ':completion:*' accept-exact '*(N)'
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path ~/.zsh/cache
WORDCHARS=${WORDCHARS//\/[&.;]}
# brew の zsh 5.9.2 は既定の fpath に Cellar/zsh/5.9 を焼き込んでいるが、その
# バージョンのディレクトリは存在しない。旧バージョンが Cellar に残っている間は
# 解決できるため気づかないが、brew cleanup で消えた時点で compinit や
# add-zsh-hook などの autoload 関数が一切引けなくなる。share/zsh/functions は
# バージョンに依存しないので明示的に足す。
fpath=(~/.zfunc ~/.zsh/completions ${HOMEBREW_PREFIX}/share/zsh/functions(N) $fpath)
autoload -Uz compinit
if [[ -n ~/.zcompdump(#qN.mh+24) ]]; then
  compinit
else
  compinit -C
fi

# bash 形式の補完 (complete -C) を使うツール向け。
autoload -U +X bashcompinit && bashcompinit
(( $+commands[aws_completer] )) && complete -C aws_completer aws
# terraform 自身が COMP_LINE/COMP_POINT を読んで候補を返す。
# terraform -install-autocomplete が書く Cellar の絶対パスは
# バージョン更新で切れるため、PATH 上の名前で参照する。
(( $+commands[terraform] )) && complete -o nospace -C terraform terraform

# ── Plugins ──────────────────────────────────────────────────
for _plugin in \
  ${HOMEBREW_PREFIX}/opt/zsh-fast-syntax-highlighting/share/zsh-fast-syntax-highlighting/fast-syntax-highlighting.plugin.zsh \
  ${HOMEBREW_PREFIX}/share/zsh-autosuggestions/zsh-autosuggestions.zsh \
  ${HOMEBREW_PREFIX}/opt/fzf/shell/key-bindings.zsh \
  ${HOMEBREW_PREFIX}/opt/fzf/shell/completion.zsh
do
  [[ -r $_plugin ]] && source $_plugin
done
unset _plugin

# ── Key bindings ─────────────────────────────────────────────
KEYTIMEOUT=1
# 矢印キーは意図的に未バインド: ↑ は atuin が init 時に奪い、↓ は zsh 既定の
# down-line-or-history が残る。どちらも複数行バッファ内では行移動として動く。

# コマンドライン全体を $EDITOR で編集する (長い複数行コマンドの修正用)。
# 保存して閉じるとバッファに戻る。実行はされないので Enter は自分で押す。
autoload -Uz edit-command-line
zle -N edit-command-line
bindkey -M viins '^G'   edit-command-line  # 既定の list-expand を置き換え
bindkey -M vicmd '^G'   edit-command-line
# vi の挿入モードは ^K が未割り当てで、^U は挿入開始位置より前を消せない。emacs モードに寄せる。
bindkey -M viins '^K' kill-line
bindkey -M viins '^U' backward-kill-line

# vi のモードはプロンプト記号ではなくカーソル形状で示す。starship は zsh の visual
# mode を判別できず (starship#6390)、記号を出すには再描画のたびに starship と
# git status を走らせることになる。形状なら描画コストがかからない。
# visual mode の範囲は fast-syntax-highlighting が反転させるので、形状は vicmd と
# 同じでよい。ohmyzsh#8004 と同じ割り当て。
_vi_cursor_shape() {
  case $KEYMAP in
    vicmd|visual) print -n '\e[2 q' ;;  # 塗りつぶし
    *)            print -n '\e[6 q' ;;  # 縦棒
  esac
}
# starship も zle-keymap-select を張る。zle -N で直接束ねると片方が落ちるので
# add-zle-hook-widget を使う。starship 側は既存の widget を見つけて包む実装。
autoload -Uz add-zle-hook-widget
add-zle-hook-widget keymap-select _vi_cursor_shape
add-zle-hook-widget line-init _vi_cursor_shape

# 実行するコマンドに vicmd の形状を引き継がせない。
_vi_cursor_reset() { print -n '\e[6 q' }
autoload -Uz add-zsh-hook
add-zsh-hook preexec _vi_cursor_reset

# ── Tools ────────────────────────────────────────────────────
# Claude Code は起動時の PATH を固定して非対話で実行するため、cd で切り替える hook が効かない。
# shims にして、実行のたびにそのディレクトリの .node-version から版を決める
if (( $+commands[mise] )); then
  if [[ -n "$CLAUDECODE" ]]; then
    eval "$(mise activate zsh --shims)"
  else
    eval "$(mise activate zsh)"
  fi
fi
export FZF_DEFAULT_COMMAND='rg --files --hidden --smart-case --glob "!.git/*"'
# fzf の色。vanadis が書くファイルを fzf 自身が起動のたびに読むので、テーマを
# 切り替えても走っているシェルは触らなくてよい。変数は固定で、中身だけが動く。
# FZF_DEFAULT_OPTS はファイルより後に適用されて勝つ。以前ここが色を export して
# いた頃の値が exec zsh で引き継がれ続けるので、明示的に落とす。
unset FZF_DEFAULT_OPTS
export FZF_DEFAULT_OPTS_FILE="$HOME/.config/zsh/fzf.opts"
# bat は tmTheme の中の name でテーマを選ぶ。vanadis が固定名を書くので、
# テーマを切り替えてもここは動かない。
export BAT_THEME='vanadis'

# ssh 先へ今のテーマを渡す。~/.ssh/config の `SendEnv LC_CLIENT_THEME` が運び、
# 相手の sshd は既定の `AcceptEnv LC_*` で受ける。追従は相手の .zshrc がやる。
#
# 送る値は OS のモードではなく vanadis が適用済みの variant にする。端末の色も
# vanadis の生成物なので、apply が着く前のモードを送ると、端末が dark のまま
# 相手だけ light になる。
#
# prompt ごとに読み直す。起動済みのシェルは apply を知らないので、zshrc で 1 回
# だけ読むと古い値が焼き付く。WSL では heimdallr が起きてから初回 apply が着く
# までに間があり、開いた直後のシェルがその隙間を拾う。`$(<file)` は fork しない
# ので prompt に載せてよい。
_theme_variant_precmd() {
  [ -r "$HOME/.config/zsh/variant" ] && export LC_CLIENT_THEME="$(<$HOME/.config/zsh/variant)"
}
add-zsh-hook precmd _theme_variant_precmd
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

# ── Aliases ──────────────────────────────────────────────────
alias ls='ls --color=auto'
alias ll='eza -l -h -@ -mU --icons --git --time-style=long-iso --color=auto --group-directories-first'
alias l='ll -aa'
alias v='nvim'
alias vi='nvim'
alias vim='nvim'
alias dot='cd $(ghq root)/github.com/torabit/dotfiles'
alias clearbuff="clear && printf '\e[3J'"
# 端末で画像を見る。-f symbols を明示して、端末を変えても挙動が変わらないようにする。
# 既定の auto は端末の申告で sixel などを選ぶが、Windows 版 Rex で画像プロトコルが
# 使えるかは未確認。文字で描くので粗い。
alias img='chafa -f symbols'
# clip は OS ごとに zsh/os/<os>.zsh が定義する。

# ── Functions ────────────────────────────────────────────────
function create() {
  mkdir -p $1 && cd $1
}

function g() {
  local repo=$(ghq list | fzf --preview "bat --color=always --style=header,grid --line-range :50 $(ghq root)/{}/README.md 2>/dev/null || ls $(ghq root)/{}")
  if [ -n "$repo" ]; then
    cd "$(ghq root)/$repo"
  fi
}

# カレントディレクトリ配下のディレクトリを選んで claude を起動
function cclaude() {
  local dir
  dir=$( (echo "."; fd --type d --hidden --exclude .git) | fzf --preview 'eza -la --icons {} 2>/dev/null || ls -la {}' ) || return
  [ -n "$dir" ] || return
  cd "$dir" && claude
}

# ── OS ───────────────────────────────────────────────────────
# OS ごとの差分。mise の後に読むので、mise で入れたツール (vanadis など) を呼べる。
[[ -r $XDG_CONFIG_HOME/zsh/os/$DOTFILES_OS.zsh ]] && source $XDG_CONFIG_HOME/zsh/os/$DOTFILES_OS.zsh

# ── Local overrides ─────────────────────────────────────────
[ -f ~/.zshrc.local ] && source ~/.zshrc.local

# ── Init (must be at the end of .zshrc) ─────────────────────
(( $+commands[starship] )) && eval "$(starship init zsh)"
(( $+commands[zoxide] )) && eval "$(zoxide init zsh)"
(( $+commands[atuin] )) && eval "$(atuin init zsh)"
(( $+commands[wt] )) && eval "$(wt config shell init zsh)"
