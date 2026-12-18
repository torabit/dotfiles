# dotfiles
My dotfiles

Symlinks into `~` are managed with [dotter](https://github.com/SuperCuber/dotter).

## Setup

```zsh
brew bundle
cd ~/ghq/github.com/torabit/dotfiles
cp .dotter/local.example.toml .dotter/local.toml  # pick the packages for this machine
dotter deploy
vanadis apply papercolor-light
```

Colors are generated from a single palette by [vanadis](https://github.com/torabit/vanadis).
Generated files are not committed, so run `vanadis apply` once after `dotter deploy`.
See `docs/COLORS.md` for details.

bat / btop / herdr / hunk / starship have no package here for their colors, because their
color configs are entirely generated. `vanadis apply` writes them directly into `~/.config`.

## Config files

| File | Tracked | Contents |
| --- | --- | --- |
| `.dotter/global.toml` | yes | Per package: "path in this repo = target path" |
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
