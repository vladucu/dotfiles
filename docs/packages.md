# Packages

`home/.chezmoidata/packages.yaml` is the single list of Homebrew formulae, casks and Mac App Store apps. Script 10 renders it into `~/.config/mise/conf.d/bootstrap-darwin.toml`, which `mise bootstrap packages` reads. To add a package, add it to `packages.yaml` and run `chezmoi apply`. Use its canonical Homebrew name, and `owner/tap/name` for a third-party tap.

## Updating packages

```shell
mise bootstrap packages upgrade               # every listed package that is installed
mise bootstrap packages upgrade -m brew       # formulae only (-m brew-cask: casks)
mise bootstrap packages upgrade brew:neovim   # one package
brew upgrade --cask --greedy                  # casks that update themselves, like Slack or Chrome
mise upgrade                                  # language tools in ~/.config/mise/config.toml
```

After an upgrade of `zoxide` or `direnv`, run `chezmoi apply`. `.zshrc` bakes their shell hooks in at apply time.

Add `--dry-run` to any `mise bootstrap packages` command to see what it would change.

## Import and prune

- Never let `mise bootstrap packages import` write to `~/.config/mise/conf.d/bootstrap-darwin.toml`. chezmoi owns that file and overwrites it on the next apply. Run `import --dry-run` to list what is installed but unlisted, then add the keepers to `packages.yaml` by hand.
- `mise bootstrap packages prune` uninstalls every formula that `packages.yaml` doesn't list and that no listed package depends on, including formulae installed with `brew install`. Run it with `--dry-run` first.
- A dependency that Homebrew marks as installed on request shows up in `import`. Mark it with `brew tab --no-installed-on-request <formula>`.
