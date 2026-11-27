# Dotfiles

Vlad's macOS setup, managed with [chezmoi](https://chezmoi.io). It supports Apple Silicon Macs only.

[Dotfiles are meant to be forked](https://zachholman.com/2010/08/dotfiles-are-meant-to-be-forked), but these are personal. Copy what you need.

## What it sets up

- **Terminal:** [Ghostty](https://ghostty.org), with [herdr](https://herdr.dev) to run agents and [tmux](https://github.com/tmux/tmux) with tmuxinator for sessions. `tm` creates or attaches to a tmux session, and `tp` picks one with fzf.
- **Windows and keys:** [AeroSpace](https://github.com/nikitabobko/AeroSpace) tiles windows. [Karabiner-Elements](https://karabiner-elements.pqrs.org) remaps the keyboard, and [Hammerspoon](https://www.hammerspoon.org) binds Hyper+letter to open apps. [docs/keyboard.md](./docs/keyboard.md) explains the Karabiner layout.
- **Shell:** zsh with [sheldon](https://sheldon.cli.rs) plugins and the [pure](https://github.com/sindresorhus/pure) prompt.
- **Tools and runtimes:** [mise](https://mise.jdx.dev) installs node and the other runtimes. It also installs the Homebrew formulae, casks, and Mac App Store apps listed in `home/.chezmoidata/packages.yaml`.
- **Nix:** installed only for [devenv](https://devenv.sh), which some projects use for their dev shells. Nothing else in this repo uses nix.
- **Secrets:** 1Password holds every secret. chezmoi reads the SSH key, npm token, and GitHub token from 1Password with `onepasswordRead`. Shell variables such as `GITHUB_TOKEN` come from the macOS Keychain, because a Keychain read takes about 25 ms and an `op read` takes about 3 s. Run `sync-secrets` to copy them from 1Password into the Keychain.
- **Theme:** one `theme` value, Catppuccin Mocha by default, sets the colors of Ghostty, delta, bat, and fzf.
- **macOS defaults:** keyboard, Finder, and Dock preferences, and the computer name.

## Install on a new Mac

1. Install [1Password 8](https://1password.com/downloads/mac) and the [1Password CLI](https://developer.1password.com/docs/cli/get-started/).
2. Sign in to 1Password. Turn on **Settings > Developer > Integrate with 1Password CLI**, so `op` can read secrets.
3. Run the install script:

	```shell
	sh -c "$(curl -fsSL https://raw.githubusercontent.com/vladucu/dotfiles/main/install.sh)"
	```

	The script installs the Xcode Command Line Tools and chezmoi. It then runs `chezmoi init --apply vladucu`.

4. Answer the `chezmoi init` prompts. It asks for your name and email, the computer name, the GPG key, the 1Password account ID (from `op account list`), the theme, and whether this Mac needs Smile's secrets. The answers stay in `~/.config/chezmoi/chezmoi.toml`, outside this public repo.

The first apply runs the scripts in `home/.chezmoiscripts/darwin/`. They install Homebrew, Rosetta 2, nix, and the package list, which includes gnupg. Then they clone agent-config, rebuild the bat cache, and set the macOS defaults.

The gpg-encrypted `encrypted_*` files fail on the first apply, because the new Mac has no GPG key yet. `install.sh` passes `--keep-going`, so every other target still applies. Afterwards, do these steps by hand:

1. Import your GPG private key with `gpg --import`.
2. Run `chezmoi apply` again to write the encrypted files.
3. Run `sync-secrets` to copy the shell secrets into the Keychain.
4. In **System Settings > Keyboard > Keyboard Shortcuts**, move Spotlight from Command-Space to Option-Space.

## Change the dotfiles

`home/` is the chezmoi source state. Edit a file there, then check it:

```shell
S=$PWD/home
chezmoi -S "$S" diff --no-pager <target>
scripts/verify
```

`scripts/verify` renders every target into a temporary home with a stub `op`, so it reads no secret. It then runs shellcheck, `zsh -n`, a parse of each TOML, JSON, and YAML file, and gitleaks. Add `--local` to list the targets that differ from the live home and to time shell startup in a pseudo-terminal.

[AGENTS.md](./AGENTS.md) has the full workflow. It applies to people and coding agents alike.

This repo is public. Turn on the gitleaks pre-commit hook once per clone, so a staged secret blocks the commit:

```shell
git config core.hooksPath .githooks
```

## Inspirations

- [narze/dotfiles](https://github.com/narze/dotfiles)
- [twpayne/dotfiles](https://github.com/twpayne/dotfiles)
