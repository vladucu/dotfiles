# Bootstrap rehearsal

`scripts/rehearse-bootstrap` runs `install.sh` on a brand-new macOS in a [tart](https://tart.run) VM, from this checkout's committed HEAD. Then it checks that `chezmoi status` lists nothing, so a second apply has nothing to do, and runs that second apply. Run it after any change to `install.sh`, `home/.chezmoiscripts/`, `home/.chezmoidata/packages.yaml` or `home/.chezmoi.toml.tmpl`.

```shell
git commit ...                      # the VM inits from HEAD, not the working tree
scripts/rehearse-bootstrap          # about 30 minutes, then deletes its VM
scripts/rehearse-bootstrap --keep   # leaves the VM running, to look around
```

It exits 0 when the status is clean and the second apply exits 0. install.sh's own exit code doesn't count, since the encrypted files always fail it. The full log goes to `$TMPDIR/boot-rehearsal-<time>.log`.

## The VM

The VM is a clone of `boot-base`: cirruslabs' `macos-tahoe-vanilla` image, with no Xcode Command Line Tools and no Homebrew, and its disk grown to 100 GB. The vanilla image leaves only 18 GB free, too little for the package list. The first run builds `boot-base`, and every run clones it, so the base stays clean. The user is `admin`, password `admin`.

Don't use `fresh-mac-2`. It already has Homebrew, gh, mise, and Chrome, so it hides every first-install failure.

## What it stubs

- **1Password.** A stub `op` stands in for the CLI. It reports no account until the driver answers install.sh's sign-in pause, then reports one, and answers every `op read` with a placeholder. So the pause and the reads run, but no real secret does: the SSH key, the npm token, and the GitHub token in the VM are placeholders.
- **GitHub.** Script 40 clones the private agent-config over SSH. The driver forwards the host's ssh-agent with `ssh -A`, since the placeholder `~/.ssh/vladucu` can't authenticate.
- **The repo.** `chezmoi init` clones a git bundle of HEAD from a shared folder, not GitHub, so unpushed commits are rehearsed.
- **Prompts.** The driver answers `chezmoi init` with `--promptDefaults`, the account ID `rehearsal`, and Smile on.
- **Names.** The VM shares the host's network, so it is named `rehearsal-vm`: with the default names, macOS renamed the host on the clash (`vladucu's macbook (2)`), and Tailscale followed. `tests/rehearsal.sh` guards the override, and the run fails if the host's ComputerName changed.

## What it leaves untested

- The real 1Password sign-in and its CLI integration, and the real secret values.
- The gpg-encrypted files. The VM has no GPG key, so the second apply excludes them.
- The Mac App Store apps. mas needs an Apple ID, so `mise bootstrap packages status` lists them as missing.
- Anything that needs a GUI grant: notifications for alerter, Accessibility for AeroSpace, Hammerspoon, and Karabiner, and Karabiner's driver extension.
