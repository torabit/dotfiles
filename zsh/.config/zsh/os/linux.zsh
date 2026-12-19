# ネイティブ Linux 固有。.zshrc が DOTFILES_OS=linux のときに読む。

export PATH="$HOME/bin:$PATH" # dotagents が配る client-os / client-theme
export PNPM_HOME="$HOME/.local/share/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac

if (( $+commands[wl-copy] )); then
  alias clip='wl-copy'
elif (( $+commands[xclip] )); then
  alias clip='xclip -selection clipboard'
else
  # OSC 52: let the terminal emulator own the clipboard (works over SSH)
  clip() { printf '\e]52;c;%s\a' "$(base64 | tr -d '\n')" }
fi

# ssh クライアントの端末の色に合わせる。クライアントの ssh_config が
# `SetEnv LC_CLIENT_THEME` で送り、ここの sshd が `AcceptEnv LC_*` で受ける。
# このホストにシステムテーマは無いので、追従の起点はクライアントしかない。
#
# 値は client-theme から取る。$LC_CLIENT_THEME を直接読んではいけない。zshrc は
# 対話シェルのたびに走り、Rex が block に spawn する zsh は sshd ではなく server
# (systemd --user が起動する) の environ を継ぐので、そこにクライアントの値は届かない。
# client-theme は生きている sshd セッションのうち最も新しいものから読む。
#
# 比べる相手は「前回追従した値」であって、今あたっているテーマではない。手で
# vanadis cycle してもこのキャッシュは動かないため、次の pane 起動で巻き戻らない。
# 追従するのはクライアント側で light/dark を変えたときと、別の端末へ移ったときだけ。
#
# apply が失敗したらキャッシュを書かない。次のシェルでやり直す。
#
# セッションを復元すると pane が数ミリ秒の間に一斉に開く。全部が同じ結論に達して
# apply を並行に走らせると、vanadis が staged file (<output>.vanadis-new) を奪い合って
# 落ちる。flock を取れなかった側は何もしない。勝った側がキャッシュを書くので、
# 次に開くシェルはそもそもここへ来ない。fd はプロセスの終了で閉じるため、
# 途中で殺されても lock は残らない。
#
# クライアントが 2 つあって別のモードなら、生成物は後から来た方に倒れる。ファイルは
# マシンに 1 つ、テーマはセッションごとなので、両方を満たす形はない。
() {
  local want cache last lock fd
  want="$(client-theme 2>/dev/null)" || return
  cache="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/client-theme"
  [[ -r $cache ]] && last="$(<$cache)"
  [[ $want == "$last" ]] && return

  mkdir -p "${cache:h}" || return
  lock="$cache.lock"
  : >>"$lock"                       # zsystem flock は既存のファイルしか開けない
  zmodload -F zsh/system b:zsystem || return
  zsystem flock -t 0 -f fd "$lock" 2>/dev/null || return
  {
    vanadis apply --variant "$want" >/dev/null && print -r -- "$want" >| "$cache"
  } always {
    zsystem flock -u $fd
  }
}
