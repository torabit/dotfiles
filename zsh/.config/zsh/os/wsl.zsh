# WSL 固有。.zshrc が DOTFILES_OS=wsl のときに読む。

export PNPM_HOME="$HOME/.local/share/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac

# クリップボードは Windows 側が持つ。win32yank で橋渡しする。
# X も Wayland も無いので wl-copy と xclip は使えない。
alias clip='/mnt/c/Tools/win32yank/win32yank.exe -i --crlf'

# ConPTY が起動時に設定したタイトル (wsl.exe のパス) が更新されずに残る。
# zsh が OSC 2 を送らないためで、precmd と preexec で直接送って解決する。
_title_precmd() { print -P -n '\e]2;%~\a' }
_title_preexec() { print -P -n '\e]2;%~ | '"${1%% *}"'\a' }
add-zsh-hook precmd _title_precmd
add-zsh-hook preexec _title_preexec

# git の ssh は Windows の ssh.exe に任せ、鍵を 1Password のエージェントから取る。
# WSL には秘密鍵を置かない。
export GIT_SSH_COMMAND=/mnt/c/Windows/System32/OpenSSH/ssh.exe
