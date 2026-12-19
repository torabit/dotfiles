# macOS、ネイティブ Linux、WSL2 で共有する。OS で分かれるものは末尾の節に置く。
# WSL は OS.linux? が真になるので /proc/version で見分ける。
wsl = OS.linux? && File.exist?("/proc/version") && File.read("/proc/version").match?(/microsoft/i)

# Taps
tap "bufbuild/buf"
tap "ktr0731/evans"

# CLI tools
brew "atuin"
brew "awscli"
brew "bat"
brew "btop"
brew "chafa" # 端末へ画像をインライン表示する
brew "dotter"
brew "dust"
brew "eza"
brew "fd"
brew "fzf"
brew "gh"
brew "ghq"
brew "git"
brew "git-delta"
brew "go"
brew "hunk"
brew "jq"
brew "lazygit"
brew "mise"
brew "pre-commit"
brew "ripgrep"
brew "starship"
brew "the_silver_searcher"
brew "tree"
brew "typos-cli"
brew "watch"
brew "zoxide"

# Zsh plugins
brew "zsh-autosuggestions"
brew "zsh-completions"
brew "zsh-fast-syntax-highlighting"

# Language tools
brew "rust-analyzer"
brew "just"
brew "hyperfine"
brew "sccache"
brew "lua-language-server"
brew "bufbuild/buf/buf"
brew "ktr0731/evans/evans"
brew "protobuf"
brew "protolint"

# cargo でビルドするツールが openssl-sys などを通すのに pkg-config を要求する。
brew "pkgconf"

# Runtimes: node / ruby / rust / pnpm / bun と、npm 由来の yarn / prettierd / eslint_d は
# mise で管理する (~/.config/mise/config.toml)。brew と二重に持つと PATH の解決順で
# brew 側が勝ち、mise の固定が効かなくなる。
brew "node-build"
brew "ruby-build"

# Services
brew "redis"

# Libraries (explicit dependencies)
brew "ffmpeg"
brew "vips"

# Go tools
go "golang.org/x/tools/gopls"
go "github.com/pseudomuto/protoc-gen-doc/cmd/protoc-gen-doc"
go "honnef.co/go/tools/cmd/staticcheck"

if OS.mac?
  brew "neovim", args: ["HEAD"]
  brew "pam-reattach"

  cask "cursor"
  cask "gcloud-cli"
  cask "ghostty"
  cask "gitify"
  cask "macskk"
  cask "rex-app"
  cask "rubymine"
  cask "tailscale-app" # Linux と Windows は Brewfile の外で入れる。README の Tailscale 節
  cask "visual-studio-code"

  vscode "apollographql.vscode-apollo"
  vscode "bradgashler.htmltagwrap"
  vscode "christian-kohler.path-intellisense"
  vscode "dbaeumer.vscode-eslint"
  vscode "eamodio.gitlens"
  vscode "esbenp.prettier-vscode"
  vscode "github.copilot"
  vscode "github.copilot-chat"
  vscode "graphql.vscode-graphql"
  vscode "graphql.vscode-graphql-syntax"
  vscode "hediet.vscode-drawio"
  vscode "mquandalle.graphql"
  vscode "mrworkman.papercolor-vscode-redux"
  vscode "ms-ceintl.vscode-language-pack-ja"
  vscode "ms-vscode-remote.remote-containers"
  vscode "ms-vsliveshare.vsliveshare"
  vscode "orta.vscode-jest"
  vscode "pkief.material-icon-theme"
  vscode "rooveterinaryinc.roo-cline"
  vscode "rozbo.papercolor-vscode"
  vscode "shopify.ruby-lsp"
  vscode "styled-components.vscode-styled-components"
  vscode "vscodevim.vim"
  vscode "wallabyjs.console-ninja"
end

if OS.linux?
  brew "neovim"
  brew "unzip"
  brew "wget"
  brew "zsh" # distro zsh is often outdated
  # nvim-treesitter のパーサ生成に要る。
  brew "gcc"

  # Clipboard bridge for nvim. Only needed with a GUI session;
  # on headless boxes OSC 52 is used instead (see options.lua).
  # brew "wl-clipboard"
  # brew "xclip"
end

if wsl
  tap "hashicorp/tap" # terraform は core から外れた

  brew "direnv"
  brew "hashicorp/tap/terraform"
  brew "kubernetes-cli"
  brew "minikube"

  # Claude Code は brew に置かない。cask は自動更新せず、upgrade を打たないまま
  # 2.1.236 で 116 リリース遅れた。native installer (claude.ai/install.sh) が入れる
  # ~/.local/bin/claude は自分で更新する。バージョンはこのファイルの管理外になる。

  # クリップボードは Windows 側が持つ。WSL には X も Wayland も無いので
  # wl-clipboard と xclip は入れない。/mnt/c/Tools/win32yank/win32yank.exe が
  # nvim と zsh の橋渡しをする (zsh/os/wsl.zsh と nvim の options.lua を参照)。
end
