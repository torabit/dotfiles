# OS を 1 回だけ判定する。.zprofile と .zshrc はこの値で分岐する。
# WSL は OSTYPE が linux なので、カーネルのバージョン文字列で見分ける。
# 判定はファイルを 1 つ読むだけで、外部コマンドを起こさない。
if [[ $OSTYPE == darwin* ]]; then
  DOTFILES_OS=darwin
elif [[ -r /proc/version && "$(</proc/version)" == *[Mm]icrosoft* ]]; then
  DOTFILES_OS=wsl
else
  DOTFILES_OS=linux
fi

if [[ $DOTFILES_OS == darwin ]]; then
  export HOMEBREW_PREFIX=/opt/homebrew
else
  export HOMEBREW_PREFIX=/home/linuxbrew/.linuxbrew
fi

# WSL は LANG を /etc/default/locale から pam_env 経由で渡すため、
# 非ログインシェルでは未設定になる。LANG が空だと less が UTF-8 を
# 判別できず、日本語を含むファイルを binary 扱いして表示を拒む。
# git の pager も less なので diff や log が読めなくなる。
[[ $DOTFILES_OS == wsl ]] && export LANG=${LANG:-C.UTF-8}

# rustup 未導入の環境では env が存在しないので、あれば読む。
[[ -f "$HOME/.cargo/env" ]] && . "$HOME/.cargo/env"

# claude のように自己更新するツールと手書きのスクリプトは ~/.local/bin に入る。
# 非対話の ssh や systemd 経由のシェルは .zshrc を読まないため、ここで足す。
export PATH="$HOME/.local/bin:$PATH"

# lazygit は後のファイルが前を上書きする形でマージする。テーマを分離しておく。
# 非ログイン非対話シェルから起動されても効くよう .zshrc ではなくここに置く。
export LG_CONFIG_FILE="$HOME/.config/lazygit/config.yml,$HOME/.config/lazygit/theme.yml"

[ -f ~/.zshenv.local ] && source ~/.zshenv.local
