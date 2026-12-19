# Browser
if [[ -z "$BROWSER" ]]; then
  case $DOTFILES_OS in
    darwin) export BROWSER='open' ;;
    # WSL には xdg-open が無い。wslview (wslu) が Windows の既定ブラウザへ渡す。
    wsl) (( $+commands[wslview] )) && export BROWSER='wslview' ;;
    linux) (( $+commands[xdg-open] )) && export BROWSER='xdg-open' ;;
  esac
fi

# Pager
if [[ -z "$PAGER" ]]; then
  export PAGER='less'
fi

# Language
if [[ -z "$LANG" ]]; then
  export LANG='en_US.UTF-8'
fi

# Paths
[[ -f ~/.zprofile.local ]] && source ~/.zprofile.local

case $DOTFILES_OS in
  darwin)
    export PATH=$HOME/.wantedly/bin:$PATH
    export PATH=/Applications/Postgres.app/Contents/Versions/latest/bin:$PATH
    export PATH=/opt/homebrew/opt/libpq/bin:$PATH
    ;;
  wsl)
    # Windows 側にインストールした VS Code の code コマンドを使う。
    # Windows のユーザー名を書かずに済むよう glob で引く。
    path+=(/mnt/c/Users/*/AppData/Local/Programs/Microsoft\ VS\ Code/bin(N))
    ;;
esac

eval "$(${HOMEBREW_PREFIX}/bin/brew shellenv)"

# Ensure path arrays do not contain duplicates.
typeset -gU cdpath fpath mailpath path

# Set the list of directories that Zsh searches for programs.
path=(
  $HOME/{,s}bin(N)
  ${HOMEBREW_PREFIX}/{,s}bin(N)
  /usr/local/{,s}bin(N)
  $path
)

# Less
if [[ -z "$LESS" ]]; then
  export LESS='-g -i -M -R -S -w -X -z-4'
fi

if [[ -z "$LESSOPEN" ]] && (( $#commands[(i)lesspipe(|.sh)] )); then
  export LESSOPEN="| /usr/bin/env $commands[(i)lesspipe(|.sh)] %s 2>&-"
fi

# Added by OrbStack: command-line tools and integration
# This won't be added again if you remove it.
[[ $DOTFILES_OS == darwin ]] && { source ~/.orbstack/shell/init.zsh 2>/dev/null || : }
