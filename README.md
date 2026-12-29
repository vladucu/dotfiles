# Dotfiles

[![Verify](https://github.com/vladucu/dotfiles/actions/workflows/verify.yml/badge.svg?branch=main)](https://github.com/vladucu/dotfiles/actions/workflows/verify.yml)

Vlad's macOS setup, managed with [chezmoi](https://chezmoi.io). It supports Apple Silicon Macs only.

[Dotfiles are meant to be forked](https://zachholman.com/2010/08/dotfiles-are-meant-to-be-forked), but these are personal. Copy what you need.

## What it sets up

- **Terminal:** [Rex](https://superlogical.com/rex) (Ghostty's config stays for a switch back), with [herdr](https://herdr.dev) to run agents and [tmux](https://github.com/tmux/tmux) with tmuxinator for sessions. `tm` creates or attaches to a tmux session, and `tp` picks one with fzf.
- **Windows and keys:** [AeroSpace](https://github.com/nikitabobko/AeroSpace) tiles windows across monitors. [SketchyBar](https://github.com/FelixKratz/SketchyBar) can replace the menu bar with each monitor's workspaces. It is parked for now, so the macOS menu bar shows: `sketchybar: true` in `home/.chezmoidata/sketchybar.yaml` brings it back. [JankyBorders](https://github.com/FelixKratz/JankyBorders) outlines the focused window. [Karabiner-Elements](https://karabiner-elements.pqrs.org) remaps the keyboard, and [Hammerspoon](https://www.hammerspoon.org) binds Hyper+letter to open apps and places floating windows. [docs/keyboard.md](./docs/keyboard.md) has the full key map.
- **Shell:** zsh with [sheldon](https://sheldon.cli.rs) plugins and the [pure](https://github.com/sindresorhus/pure) prompt.
- **Tools and runtimes:** [mise](https://mise.jdx.dev) installs node and the other runtimes. It also installs the Homebrew formulae, casks, and Mac App Store apps listed in `home/.chezmoidata/packages.yaml`. [docs/packages.md](./docs/packages.md) covers adding, upgrading and pruning them.
- **Nix:** installed only for [devenv](https://devenv.sh), which some projects use for their dev shells. Nothing else in this repo uses nix.
- **Secrets:** 1Password holds every secret. chezmoi reads the SSH key, npm token, and GitHub token from 1Password with `onepasswordRead`. Shell variables such as `GITHUB_TOKEN` come from the macOS Keychain, because a Keychain read takes about 25 ms and an `op read` takes about 3 s. Run `sync-secrets` to copy them from 1Password into the Keychain.
- **Theme:** one `theme` value, Catppuccin Mocha by default, sets the colors of Ghostty, delta, bat, fzf, SketchyBar, and JankyBorders.
- **Agent-history backup:** a LaunchAgent runs `~/.ultimate/backup-sync/sync.sh` at 03:30. It syncs the Claude Code, Pi and Codex sessions and each Ultimate project's `backups/` to S3, with a snapshot of every Pi Roam session that changed, and on Sundays uploads snapshots of the old Ultimate app's databases. From Pi Roam's server store, which also holds sign-ins, it takes these and nothing else, so settings are not backed up:
  - `pi-roam/memories.json`: every project's memories.
  - `pi-roam/session-names.json`: each session's name and project. Its `session` is the snapshot's file name.
  - `pi-roam/documents.json`: each Markdown document with its place and whole text. The store keeps that as a log of edits, which `document-text.jq` replays; it reads version 1 of that format and refuses any other.
  - `pi-roam/automations.json`: each automation with its trigger, its message, the session it wakes and whether it is on. The script and the sign-in command of one that looks for news stay out, as a token can stand in them.

  The files people attached to chats go to `pi-roam/uploads/<session or project id>/`, and stay there when they are deleted on the Mac. An update of Pi Roam can change the store; an export then writes a `FAIL` line to `~/.ultimate/backup-sync/sync.log` and keeps the last good file. Having no documents, automations or attached files is no failure. It authenticates as the `agent-history-sync` profile in `~/.aws/config`, through aws-vault. The bucket name lives only in `~/.ultimate/backup-sync/bucket`, outside this public repo.
- **macOS defaults:** keyboard, Finder, and Dock preferences, and the computer name.

## Install on a new Mac

1. Run the install script in Terminal:

	```shell
	sh -c "$(curl -fsSL https://raw.githubusercontent.com/vladucu/dotfiles/main/install.sh)"
	```

	It installs Homebrew, which brings the Xcode Command Line Tools, then 1Password and the 1Password CLI. Each step skips what is already there, so a rerun is safe.

2. When the script pauses, sign in to 1Password and turn on **Settings > Developer > Integrate with 1Password CLI**. Then press Return. The script goes on once `op account list` shows your account.
3. Answer the `chezmoi init` prompts. It asks for your name and email, the computer name, the GPG key, the 1Password account ID (from `op account list`), the theme, and whether this Mac needs Smile's secrets. The answers stay in `~/.config/chezmoi/chezmoi.toml`, outside this public repo.

The first apply runs the scripts in `home/.chezmoiscripts/darwin/`. They install Rosetta 2, nix, the package list, and the mise runtimes. Then they clone agent-config into `~/code`, rebuild the bat cache, install the herdr plugins, and set the macOS defaults and the computer name. The defaults show the macOS menu bar while SketchyBar is parked (and hide it for the bar when `sketchybar` is true), and set Rex to open its quick terminal on the display with the mouse and to send Alt from the left Option key.

The gpg-encrypted `encrypted_*` files fail on the first apply, because the new Mac has no GPG key yet. The script passes `--keep-going`, so every other target still applies. Then finish by hand, in this order:

1. Open a new terminal, so the shell loads the new config.
2. Import your GPG private key from 1Password with `gpg --import`.
3. Run `chezmoi apply` to write the encrypted files.
4. Run `sync-secrets` to copy the shell secrets into the Keychain.
5. Sign in to the App Store, then run `mise bootstrap packages apply` to install the App Store apps. `mise bootstrap packages status` lists anything still missing.
6. In **System Settings > Keyboard > Keyboard Shortcuts**, move Spotlight from Command-Space to Option-Space.
7. For the agent-history backup, run `aws-vault add vlad-personal` with the personal AWS access key. Write the bucket name as one line to `~/.ultimate/backup-sync/bucket`, then run `~/.ultimate/backup-sync/setup-bucket.sh`, which creates the bucket or reconfigures it. Until the file exists, the nightly run fails into `~/.ultimate/backup-sync/launchd.err`.
8. Open AeroSpace, Hammerspoon, and Karabiner-Elements once each, and grant the permissions they ask for. Grant Accessibility to `borders` too when it asks. The first <kbd>⌥</kbd><kbd>`</kbd> asks to let Hammerspoon control Rex.

[docs/bootstrap-rehearsal.md](./docs/bootstrap-rehearsal.md) runs this install in a fresh macOS VM.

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
