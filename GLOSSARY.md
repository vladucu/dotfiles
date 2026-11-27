# Dotfiles

Vlad's macOS machine setup kept as a chezmoi source directory. These are the words for where a config lives, what a machine renders, and how secrets reach it.

## Language

### States

**Source state**:
The repo's `home/` directory, the declared version of every managed file and script.
_Avoid_: repo files, dotfiles dir

**Target**:
A path in the home directory that the **Source state** manages, named by its home path such as `~/.config/git/config`.
_Avoid_: destination, output

**Rendered state**:
What `chezmoi apply` would write to a **Target** on this machine, after templates run with the **Machine data**.
_Avoid_: target state, expected file

**Live file**:
The file currently at a **Target** in the home directory, whatever wrote it.
_Avoid_: installed file, local copy

**Drift**:
A difference between a **Live file** and its **Rendered state**, usually from editing the live file or an app rewriting its own config.
_Avoid_: out of sync, dirty

**Sync from live**:
Copying **Drift** back into the **Source state** so the next apply keeps it.
_Avoid_: re-add, backport

**Apply**:
Writing the **Rendered state** over every **Live file** and running each **Install script** that is due.
_Avoid_: deploy, install

### Machine data

**Machine data**:
The per-machine values chosen at init that every template reads, such as name, email, hostname, the **Theme** and each **Feature tag**.
_Avoid_: config, variables

**Feature tag**:
A boolean in **Machine data** that turns a group of configs on for one machine. `smile` is the only one, and it adds Smile work tooling.
_Avoid_: flag, profile

**Theme**:
The one colour scheme name in **Machine data** that Ghostty, delta, bat and fzf all follow.
_Avoid_: colorscheme, palette

**Package list**:
The curated list of Homebrew formulae, casks and App Store apps in `packages.yaml`, which an **Install script** installs with `mise bootstrap`.
_Avoid_: Brewfile

**Brewfile snapshot**:
The root `Brewfile`, a dump of what Homebrew had installed at one point, kept for reference and never installed from.
_Avoid_: Brewfile alone, package list

### Scripts

**Install script**:
A script in the **Source state** that runs during **Apply** to install software or set macOS preferences, either once per machine or whenever its rendered content changes.
_Avoid_: hook, setup script

### Secrets

**Secret reference**:
An `op://` path that names a 1Password item field, written in place of a secret's value.
_Avoid_: secret, token (when the reference is meant)

**Keychain mirror**:
The copy of shell secrets in the macOS Keychain, filled from 1Password by `sync-secrets` so a shell starts without calling 1Password.
_Avoid_: cache, keychain secrets

**Encrypted file**:
A **Source state** file stored gpg-encrypted to Vlad's key. **Apply** decrypts it.
_Avoid_: secret file, vault
