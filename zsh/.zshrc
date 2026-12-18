
# ── Environment ──────────────────────────────────────────────
export XDG_CONFIG_HOME="$HOME/.config"
export EDITOR=nvim
# 1Password SSH agent (ssh_config を読まないツール向け)
export SSH_AUTH_SOCK="$HOME/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"
export HOMEBREW_PREFIX=/opt/homebrew
eval "$(/opt/homebrew/bin/brew shellenv)"

# ── PATH ─────────────────────────────────────────────────────
export PATH="$HOME/.local/bin:$PATH"
PATH=~/.console-ninja/.bin:$PATH
export PNPM_HOME="/Users/toranosukeujike/Library/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac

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
fpath=(~/.zfunc ~/.zsh/completions $fpath)
autoload -Uz compinit
if [[ -n ~/.zcompdump(#qN.mh+24) ]]; then
  compinit
else
  compinit -C
fi

# ── Plugins ──────────────────────────────────────────────────
source ${HOMEBREW_PREFIX}/opt/zsh-fast-syntax-highlighting/share/zsh-fast-syntax-highlighting/fast-syntax-highlighting.plugin.zsh
source ${HOMEBREW_PREFIX}/share/zsh-autosuggestions/zsh-autosuggestions.zsh
source ${HOMEBREW_PREFIX}/opt/fzf/shell/key-bindings.zsh
source ${HOMEBREW_PREFIX}/opt/fzf/shell/completion.zsh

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
if [[ -n "$CLAUDECODE" ]]; then
  eval "$(mise activate zsh --shims)"
else
  eval "$(mise activate zsh)"
fi
export FZF_DEFAULT_COMMAND='rg --files --hidden --smart-case --glob "!.git/*"'
[ -s "$HOME/.config/zsh/palette.zsh" ] && source "$HOME/.config/zsh/palette.zsh"
export BAT_THEME='vanadis'
[ -s "/Users/toranosukeujike/.bun/_bun" ] && source "/Users/toranosukeujike/.bun/_bun"

# ── Aliases ──────────────────────────────────────────────────
alias ls='ls --color=auto'
alias ll='eza -l -h -@ -mU --icons --git --time-style=long-iso --color=automatic --group-directories-first'
alias l='ll -aa'
alias v='nvim'
alias vi='nvim'
alias vim='nvim'
alias herdrs='herdr server reload-config'
# ssh 先の herdr へ繋ぐ。使い方は `hr lura`。
# 通知音は client 側で鳴るため、ssh 先で herdr を立ち上げるのではなくこちらから繋ぐ。
# --remote は既定で手元の keybinding を送るが、[[keys.command]] だけは送られない。
# server を指定して ssh 先の config をそのまま使い、popup と plugin action を残す。
alias hr='herdr --remote-keybindings server --remote'
alias clip='pbcopy'
alias clearbuff="clear && printf '\e[3J'"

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

# ── Local overrides ─────────────────────────────────────────
[ -f ~/.zshrc.local ] && source ~/.zshrc.local

# ── Init (must be at the end of .zshrc) ─────────────────────
eval "$(starship init zsh)"
eval "$(zoxide init zsh)"
eval "$(atuin init zsh)"
