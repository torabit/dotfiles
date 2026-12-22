# macOS 固有。.zshrc が DOTFILES_OS=darwin のときに読む。
# 1Password の SSH agent のソケットはマシンごとに ~/.zshrc.local へ書く。

export PNPM_HOME="$HOME/Library/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac

alias clip='pbcopy'
