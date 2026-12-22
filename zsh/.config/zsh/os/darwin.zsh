# macOS 固有。.zshrc が DOTFILES_OS=darwin のときに読む。
# 1Password の SSH agent のソケットはマシンごとに ~/.zshrc.local へ書く。

export PNPM_HOME="$HOME/Library/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac

alias clip='pbcopy'

# Dock を実質非表示にする。autohide-delay を 100 秒にして、ポインタを当てても出てこないようにする
dock-hide() {
  defaults write com.apple.dock autohide -bool true
  defaults write com.apple.dock autohide-delay -float 100
  killall Dock
}

# dock-hide を取り消して、既定の表示に戻す
dock-show() {
  defaults delete com.apple.dock autohide-delay
  killall Dock
}
