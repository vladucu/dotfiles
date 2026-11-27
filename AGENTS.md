# Dotfiles

Vlad's macOS dotfiles, managed with [chezmoi](https://chezmoi.io). `.chezmoiroot` names `home/` as the source directory, so only `home/` becomes files in `~`. Everything else at the repo root stays out of the home directory: this file, `docs/`, `data/`, `Brewfile`, `install.sh` and `tmp/`.

## Layout

- `home/` is the source state. Its file names carry chezmoi attributes: `dot_` becomes a leading `.`, `private_` sets mode 0600 or 0700, `executable_` sets +x, `encrypted_*.asc` is gpg-encrypted, `symlink_` is a symlink whose target is the file's content, and `.tmpl` renders as a Go template. `chezmoi target-path <source file>` and `chezmoi source-path <target>` map between the two.
- `home/.chezmoiscripts/darwin/` holds the install scripts. `run_onchange_` scripts rerun when their rendered content changes, and `run_once_` scripts run once per machine. The package scripts render `home/.chezmoidata/packages.yaml` into their body, so editing that list reruns the install on the next apply.
- `home/.chezmoidata/packages.yaml` is the package list the install scripts read. `home/.chezmoitemplates/bootstrap-packages.toml` renders it as mise `[bootstrap.packages]`. Script 10 applies that with `mise bootstrap packages apply`, and `~/.config/mise/conf.d/bootstrap-darwin.toml` holds the same render, so `mise bootstrap packages status` shows what is missing. mise resolves no Homebrew aliases, so list canonical names (`gnupg`, not `gpg`) and `owner/tap/name` for third-party taps. The root `Brewfile` is a `brew bundle dump` kept only for reference.
- `data/karabiner/karabiner.json` lives outside `home/` on purpose. The source makes `~/.config/karabiner/karabiner.json` a symlink to it, so Karabiner's own edits land in the repo.

## Verify a change

Point chezmoi at the source you are editing. In a worktree, pass it with `-S`, or chezmoi reads `~/.local/share/chezmoi` instead. For a target with no 1Password read, these commands only read and never prompt:

```bash
S=$PWD/home
chezmoi -S "$S" cat ~/.config/git/config                  # render one target as apply would write it
chezmoi -S "$S" diff --no-pager ~/.config/ghostty/config  # live file against rendered, one target
chezmoi -S "$S" apply --dry-run -v ~/.config/git/config   # what apply would do to one target
chezmoi -S "$S" execute-template '{{ .theme }} {{ .smile }}'  # evaluate template data
chezmoi -S "$S" managed --include=files                   # list every target path
```

Name the targets every time. A whole-tree `diff`, `status` or `apply` renders every template, which runs each `onepasswordRead` and decrypts the gpg files. With the 1Password app locked, `op` waits on a sign-in until the call times out. With it unlocked, each read can raise a biometric prompt. These templates call `onepasswordRead`: `home/.chezmoi.toml.tmpl`, `home/private_dot_npmrc.tmpl` and the two `home/private_dot_ssh/private_readonly_vladucu*` keys. The first one reads the GitHub token, so `chezmoi init` needs 1Password too.

Run `chezmoi apply` only when Vlad asks. It writes to the live home and can run install scripts.

## Secrets

A secret lives in 1Password or in a gpg-encrypted `encrypted_*.asc` file. Source files name it by reference, as `onepasswordRead "op://…"`, never by value. Shell secrets go through `home/dot_local/bin/executable_sync-secrets`, which copies them from 1Password into the macOS Keychain, and the shell reads them from the Keychain at startup. To add one, add a row to the script's `SECRETS` list and a matching read in `home/dot_local/share/shell/env.zsh.tmpl`.

## Drift

Vlad often changes a live file first, or an app rewrites its own config. Copy the change back into the source by hand and keep the template logic intact. Then check that `chezmoi diff <target>` prints nothing. In `diff` output, `-` lines are in the live file and `+` lines are what the source would write.

## Commits

Use conventional commits with the tool as scope, a one-line summary, and a body that says why when the reason is not obvious: `fix(zsh): keep bun completions and the Docker PATH across applies`. A commit that copies live edits into the source says so: `chore(zsh): sync aliases and the devenv hook removal from live`. The repo is a colocated jj and git repository.

## Read first, by task

- **Any change.** Use the words in [GLOSSARY.md](./GLOSSARY.md).
- **Theme.** [docs/plans/2026-02-13-unified-theming-design.md](./docs/plans/2026-02-13-unified-theming-design.md) lists the tools that follow the theme and each tool's name for it.
- **Keyboard, Karabiner, Hammerspoon.** [docs/keyboard.md](./docs/keyboard.md).
- **New machine bootstrap.** [README.md](./README.md) and `install.sh`.
