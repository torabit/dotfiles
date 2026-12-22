# dotfiles
My dotfiles

Symlinks into `~` are managed with [dotter](https://github.com/SuperCuber/dotter).
One branch (`main`) serves macOS, native Linux and WSL.

## Setup

```zsh
ghq get git@github.com:torabit/dotfiles.git
cd ~/ghq/github.com/torabit/dotfiles
brew bundle
cp .dotter/local.darwin.toml .dotter/local.toml  # or local.linux.toml / local.wsl.toml
dotter deploy -y
mise install
vanadis apply papercolor-light
```

Machine-specific values go in `~/.zshrc.local`, which is not tracked. On macOS this holds
the 1Password SSH agent socket:

```zsh
export SSH_AUTH_SOCK="$HOME/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"
```

On WSL, enable the theme follower once: `systemctl --user enable --now heimdallr`.

## OS differences

| Kind | Where |
| --- | --- |
| Files that only one OS needs (rex, tinycast, WSL scripts, heimdallr unit) | dotter packages, picked in `.dotter/local.<os>.toml` |
| zsh | `.zshenv` sets `DOTFILES_OS` (`darwin` / `linux` / `wsl`). `.zshrc` sources `~/.config/zsh/os/$DOTFILES_OS.zsh` |
| nvim | checked at runtime with `vim.fn.has("mac")` / `has("wsl")` |
| Brewfile | `if OS.mac?` / `if OS.linux?` / `if wsl` blocks |
| Values that differ per machine | `~/.zshrc.local`, `~/.zprofile.local`, `~/.zshenv.local` |

On WSL the terminal is Rex for Windows, a Windows app. `rex/windows/config.ini` and
`rex/.config/rex/init.lua` are not linked by dotter; `rex-sync` copies them to the Windows side.
See `docs/COLORS.md`.

Colors are generated from a single palette by [vanadis](https://github.com/torabit/vanadis).
Generated files are not committed, so run `vanadis apply` once after `dotter deploy`.
See `docs/COLORS.md` for details.

bat / hunk / starship have no package here for their colors, because their
color configs are entirely generated. `vanadis apply` writes them directly into `~/.config`.

## Tailscale

Every machine runs Tailscale, but only macOS can install it from the Brewfile.

| OS | Install |
| --- | --- |
| macOS | `cask "tailscale-app"` in the Brewfile |
| Linux, WSL | `curl -fsSL https://tailscale.com/install.sh \| sh`, then `sudo tailscale up` |
| Windows | `winget install Tailscale.Tailscale` |

On Linux and WSL, use the official apt repository that `install.sh` adds, not brew.
`tailscaled` runs as root under systemd, and the brew formula installs no unit for it.
A brew `tailscale` also shadows the apt one on `PATH`, and the CLI then warns that its
version differs from the daemon's. WSL is its own node, separate from the Windows host,
and needs systemd enabled in `/etc/wsl.conf`.

## AI agent CLIs

Claude Code and Codex are not in the Brewfile. Install them with their official installers,
which update themselves.

```bash
curl -fsSL https://claude.ai/install.sh | bash
curl -fsSL https://chatgpt.com/codex/install.sh | sh
```

Both put the command in `~/.local/bin`. The installers append a `PATH` line to a shell
profile only when `~/.local/bin` is missing from `PATH`. That profile is a link into this
repository, so check `git status` afterwards.

A Homebrew cask does not update until you run `brew upgrade`. Codex also keeps a
background app-server daemon in `~/.codex/packages/` that updates itself. A brew-installed
`codex` 0.165 against a 0.179 daemon failed at startup with "This conversation is
read-only or unavailable". The standalone install updates the CLI and the daemon together
(`codex update`). Their settings live in the private dotagents repository.

## Config files

| File | Tracked | Contents |
| --- | --- | --- |
| `.dotter/global.toml` | yes | Per package: "path in this repo = target path" |
| `.dotter/local.<os>.toml` | yes | Package list for each OS, copied to `local.toml` |
| `.dotter/local.toml` | no | Packages enabled on this machine |
| `.dotter/cache.toml` | no | Record of the links dotter created |

Follow these two rules in `global.toml`:

- Always set `type = "symbolic"`. The default `automatic` type treats any file containing
  `{{` as a template and deploys a copy instead of a symlink.
- Set `recurse = true` on directories. Each file inside is linked individually, so the target
  directory stays a real directory. Without it, the whole directory becomes a symlink, and
  anything vanadis (or another tool) writes there ends up inside this repo.

## Usage

```zsh
dotter deploy             # create links; links in the cache but removed from config are deleted
dotter deploy --dry-run   # only show what would happen
```

- Run `dotter deploy` after adding a file to the repo. Even under a `recurse = true`
  directory, new files are not linked until the next deploy.
- To drop a package, remove it from `local.toml` and run `dotter deploy`. Its links are removed.
- If a different file already exists at a target, dotter skips it with an error. Inspect it,
  then delete or move it aside. Do not use `--force`; it overwrites real files too.
- dotter asks before removing empty directories. Pass `-y` when running non-interactively.
