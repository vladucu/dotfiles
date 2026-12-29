# Dotfiles

Vlad's macOS dotfiles, managed with [chezmoi](https://chezmoi.io). `.chezmoiroot` makes `home/` the **source state**. Only `home/` reaches `~`, and the rest of the repo root is tooling and reference: `scripts/`, `docs/`, `data/`, `Brewfile`, `install.sh`.

Use the words in [GLOSSARY.md](./GLOSSARY.md): **source state**, **target**, **target state**, **live file**, **drift**.

## Change a target

1. Find the source file with `chezmoi -S "$S" source-path <target>`, where `S=$PWD/home`. Pass `-S` on every chezmoi command, so chezmoi reads your checkout and not `~/.local/share/chezmoi`.
2. Edit the source file. A `.tmpl` file is a Go template. Keep its template logic, and read values from `.chezmoi.toml.tmpl` data such as `.theme` and `.smile`.
3. Check the result on that one target:

   ```bash
   chezmoi -S "$S" cat <target>                    # the target state
   chezmoi -S "$S" diff --no-pager <target>        # live file (-) against target state (+)
   chezmoi -S "$S" execute-template '{{ .theme }}' # one template expression
   ```

   The step is done when `cat` shows the file you meant and `diff` shows only your change.

4. Run `scripts/verify`. It renders every target into a temp home with a stub `op`, so it reads no secret, then runs shellcheck, `zsh -n`, a parse of each TOML, JSON and YAML file, the behaviour tests in `tests/`, and gitleaks. The lander runs it too, and so does GitHub CI (`.github/workflows/verify.yml`) on every push to main and every pull request. The step is done when it exits 0.

   Every fixed bug gets a test in `tests/` that fails without the fix: one small script per behaviour, on `tests/lib.bash`. `tests/run <name>` runs one.

`diff` and `cat` print a secret target's value: `.npmrc`, `.gemrc`, the ssh keys, and every `encrypted_*` file. Check those with `chezmoi -S "$S" status <target>`, which names drift without printing content.

Name a target on every `cat`, `diff` and `apply --dry-run`. A whole-tree run renders every template, so it reaches the `onepasswordRead` calls. With 1Password locked, `op` waits on a sign-in until it times out, and with it unlocked each read can raise a biometric prompt. The reads are in `home/.chezmoi.toml.tmpl`, `home/private_dot_npmrc.tmpl` and `home/private_dot_ssh/private_readonly_vladucu*`. `chezmoi init` needs 1Password for the first one.

Leave `chezmoi apply` to Vlad. It writes the live home and can run install scripts.

## Drift

Vlad often changes a live file first, or an app rewrites its own config. Copy the change into the source state. For a plain file, `chezmoi -S "$S" re-add <target>` copies it. For a `.tmpl` file, edit the template by hand, since `re-add` skips templates. The drift is gone when `chezmoi -S "$S" diff --no-pager <target>` prints nothing. To reconcile several drifted targets, with Vlad choosing which copy wins for each, follow [.agents/skills/chezmoi-reconcile/SKILL.md](./.agents/skills/chezmoi-reconcile/SKILL.md).

A live file the source state stops managing stays in `~`: chezmoi never deletes it. When you remove or rename a target, tell Vlad which live file to delete by hand. Example: `~/.local/bin/gh-npm-token` is orphaned, since the repo's `.npmrc` no longer calls it and npm 11 ignores `tokenHelper`.

`scripts/verify --local` lists every drifted target by name, and starts an interactive zsh in a pseudo-terminal through `scripts/shell-startup`. That check times the first prompt and the first command, against budgets of 250 ms and 600 ms. It also fails when a deferred file stops early or a secret is missing from the first command. When you add a deferred file, add a check for its last definition to `IDLE` in that script. It reads the live home and your gpg key, never 1Password. In a worktree, the Karabiner symlink always shows as drift, because it points at the worktree's `data/` and the live link points at `~/.local/share/chezmoi`.

## Gotchas

- `home/.chezmoiscripts/darwin/` holds the install scripts. The `run_onchange_` package scripts render `home/.chezmoidata/packages.yaml` into their body, so a change to that list reinstalls packages on the next apply. Script 10 installs the list with `mise bootstrap packages apply`, through `home/.chezmoitemplates/bootstrap-packages.toml`. mise resolves no Homebrew aliases, so list canonical names (`gnupg`, not `gpg`) and write third-party taps as `owner/tap/name`. `mise bootstrap packages status` shows what is missing, from the same list deployed to `~/.config/mise/conf.d/bootstrap-darwin.toml`. The root `Brewfile` is a `brew bundle dump` that nothing installs from.
- The source makes `~/.config/karabiner/karabiner.json` a symlink to `data/karabiner/karabiner.json`, so Karabiner's edits land in the repo. Karabiner can replace the symlink with a plain file, and then `diff` shows the whole file as drift. Ask Vlad which copy wins before you touch either.
- A non-interactive zsh that an agent starts behaves like bash and runs mise's shims. `home/dot_zshenv` detects the agent from its variables: Claude Code, Codex, Pi, and `ULTIMATE_PROJECT` for every process the old Ultimate app starts. Pi Roam sets none, so there it looks for the session's worker, `pi-roam/dist/worker.js`, among the shell's parents. `PI_ROAM` is no marker: Pi loses it when it starts at login. Interactive shells and zsh scripts stay plain zsh. The vendored `home/dot_local/bin/executable_ai-aligned-zsh` comes from upstream; change its behaviour from `.zshenv`, not by editing the file. `tests/agent-shell.sh` checks both in a rendered temp home.
- zsh-defer runs each deferred file under `emulate -L zsh`, so a `setopt` there is undone when the file ends. Set options in `init.zsh`, which `.zshrc` inlines.
- `~/.tmux/plugins/tpm` is an archive from `home/.chezmoiexternal.toml`, replaced whole on refresh. Change the URL there to change it.

## Secrets

Source files hold a 1Password reference, `onepasswordRead "op://…"`, or a gpg-encrypted `encrypted_*.asc` file. Secret values stay out of the repo. Shell secrets reach the shell through the macOS Keychain. To add one, add a row to `SECRETS` in `home/dot_local/bin/executable_sync-secrets.tmpl` and its name to `_secrets_keys` in `home/dot_local/share/shell/env.zsh.tmpl`. A background job reads them while the first prompt draws, and the first command waits for them.

## Commits

Conventional commits, scoped by tool, with a body that says why when the reason is not obvious: `fix(zsh): keep bun completions and the Docker PATH across applies`. A commit that copies drift into the source says so in the summary: `chore(zsh): sync aliases and the devenv hook removal from live`.

## Read first, by task

- **Theme** changes, or a tool joining the theme: [docs/plans/2026-02-13-unified-theming-design.md](./docs/plans/2026-02-13-unified-theming-design.md) maps each theme to each tool's own name for it.
- **Keyboard** changes, in Karabiner or Hammerspoon: [docs/keyboard.md](./docs/keyboard.md).
- **Bootstrap** of a new machine: [README.md](./README.md) and `install.sh`. Rehearse a change to it in a fresh VM with `scripts/rehearse-bootstrap`, per [docs/bootstrap-rehearsal.md](./docs/bootstrap-rehearsal.md).
