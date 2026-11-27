# Dotfiles

Vlad's macOS machine setup, kept as a chezmoi source state. These are the words for where a config lives, what a machine gets, and how secrets reach it.

## Language

### States

**Source state**:
The repo's `home/` directory, the declared version of every managed file and script.
_Avoid_: repo files, dotfiles dir

**Target**:
A path in the home directory that the **Source state** manages, named by its home path such as `~/.config/git/config`.
_Avoid_: destination, output

**Target state**:
What a **Target** would contain on this machine, the **Source state** rendered with its **Machine data**.
_Avoid_: rendered state, expected file

**Live file**:
The file at a **Target** right now, whatever wrote it.
_Avoid_: destination state, installed file

**Drift**:
A difference between a **Live file** and its **Target state**.
_Avoid_: out of sync, dirty

**Sync from live**:
Copying **Drift** into the **Source state** so the next **Apply** keeps it.
_Avoid_: backport

**Apply**:
Writing each **Target state** over its **Live file** and running each **Install script** that is due.
_Avoid_: deploy, install

### Machine data

**Machine data**:
The values one machine chose at init that every template reads, such as its name, email, hostname, **Theme** and **Feature tag**s.
_Avoid_: config, variables

**Feature tag**:
A yes-or-no value in **Machine data** that turns on a group of configs for one machine. `smile` adds Smile work tooling.
_Avoid_: flag, profile

**Theme**:
The colour scheme name in **Machine data** that the terminal, the git pager, bat and fzf all follow.
_Avoid_: colorscheme, palette

### Packages

**Package list**:
The curated Homebrew and App Store list that **Install script**s install from.
_Avoid_: Brewfile

**Brewfile snapshot**:
The root `Brewfile`, a record of what Homebrew once had installed. Nothing installs from it.
_Avoid_: Brewfile alone, package list

**Install script**:
A script in the **Source state** that **Apply** runs to install software or set macOS preferences, once per machine or whenever its content changes.
_Avoid_: hook, setup script

### Secrets

**Secret reference**:
An `op://` path naming a 1Password field, written where the secret's value would go.
_Avoid_: secret, token

**Keychain mirror**:
The copy of shell secrets in the macOS Keychain, which `sync-secrets` fills from 1Password so a shell starts without calling 1Password.
_Avoid_: cache, keychain secrets

**Encrypted file**:
A **Source state** file stored gpg-encrypted to Vlad's key, decrypted by **Apply**.
_Avoid_: secret file, vault
