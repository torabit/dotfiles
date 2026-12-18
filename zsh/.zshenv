[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"

# claude のように自己更新するツールと手書きのスクリプトは ~/.local/bin に入る。
# 非対話の ssh や systemd 経由のシェルは .zshrc を読まないため、ここで足す。
export PATH="$HOME/.local/bin:$PATH"

# lazygit は後のファイルが前を上書きする形でマージする。テーマを分離しておく。
# 非ログイン非対話シェルから起動されても効くよう .zshrc ではなくここに置く。
export LG_CONFIG_FILE="$HOME/.config/lazygit/config.yml,$HOME/.config/lazygit/theme.yml"

[ -f ~/.zshenv.local ] && source ~/.zshenv.local
