---
name: chezmoi-reconcile
description: Walk chezmoi drift target by target and settle which copy wins, the live file or the repo's. Use when Vlad asks to reconcile, sync from live, resolve drift, or explain why `chezmoi apply` or `scripts/verify --local` reports changes.
---

# Reconcile drift

Words follow the repo's `GLOSSARY.md`: **source state**, **target**, **target state**, **live file**, **drift**. Run every command from the repo root with `S=$PWD/home` and `-S "$S"` on every chezmoi call. Name one target on every `diff`, `cat` and `apply`, as `AGENTS.md` explains.

## 1. List the drift

```bash
scripts/verify --local
```

The `FAIL drift in N targets` block lists one target per line with two status columns. The list skips 1Password templates; check one of those by name with `chezmoi -S "$S" status <target>` once 1Password is unlocked.

Sort each target by its columns. They decide what the choice even means:

| Status | What happened | Usual answer |
|---|---|---|
| ` M`, ` A` | The live file is what chezmoi last wrote, or is missing. The repo moved ahead, usually landings Vlad has not applied yet. | **Take repo**. Keep live would revert landed repo work. |
| `MM` | The live file changed since the last apply, and the repo moved too. | Read both sides. The live edit may be an installer append the repo already absorbed. |
| `M ` | Only the live file changed. | Usually **keep live**. |

A worktree always lists `.config/karabiner/karabiner.json`: its symlink points at the worktree's `data/`. Skip it, unless the live link is a plain file (see Gotchas in `AGENTS.md`).

The step is done when every listed target has a status class and a source path from `chezmoi -S "$S" source-path ~/<target>`.

## 2. Read each change

A **secret target** is `.npmrc`, `.gemrc`, an ssh key, `.ssh/config`, or any target whose source path contains `encrypted_`. `diff` prints its value, so read it by shape only:

```bash
chezmoi -S "$S" diff --no-pager ~/<target> | grep -E '^(old|new) mode'
chezmoi -S "$S" diff --no-pager ~/<target> | grep -cE '^-[^-]'   # live-only lines
chezmoi -S "$S" diff --no-pager ~/<target> | grep -cE '^\+[^+]'  # repo-only lines
```

`.ssh/config` is on the list because the live copy can hold private hosts Vlad keeps out of this public repo on purpose. Those hosts are not drift to sync back.

For every other target, read `chezmoi -S "$S" diff --no-pager ~/<target>`. `-` lines exist only in the live file; `+` lines exist only in the target state. Check `git log --oneline -3 -- home/<source-path>` to see whether the repo side is recent, deliberate work.

The step is done when each target has a one-line summary of what differs and a recommended choice with its reason.

## 3. Ask once

Send Vlad one question card with one `choice` question per `MM` or `M ` target, options **Keep live**, **Take repo**, **Skip**, your pick marked `recommended`. Put the one-line summary in the question, and the reason in the recommended option's `detail`. Gather all ` M` and ` A` targets into one question that lists them, options **Take repo for all**, **Skip all**, **Pick per file**. A secret target's summary names line counts and mode changes only. Then end the turn and wait for the answer.

## 4. Apply each answer

- **Keep live**, plain file: `chezmoi -S "$S" re-add ~/<target>`. A template (`.tmpl` source): edit the source by hand and keep its template logic, since `re-add` skips templates. An encrypted source: `chezmoi -S "$S" add --encrypt ~/<target>`, then check that `source-path` is unchanged. Done when `chezmoi -S "$S" diff --no-pager ~/<target>` prints nothing.
- **Take repo**: hand Vlad the exact command, one target per command, and leave running it to him:

  ```bash
  chezmoi apply --force ~/<target>
  ```

  Vlad runs it against `~/.local/share/chezmoi`, so the change must have landed on main first.
- **Skip**: nothing.

Run `scripts/verify`. The step is done when it exits 0.

## 5. Commit

Commit only the keep-live changes, one commit per tool, named `chore(<tool>): sync <what> from live`, for example `chore(git): sync the nvim editor from live`.

Before the commit, run the **leak check**. Every commit message, branch name and PR text names a secret target by its path and a generic verb only: `chore(ssh): sync config from live`. Read the drafted messages and the branch name back against the values you saw in step 2 (hostnames, IPs, aliases, users, key names, tokens); none may appear. Then run `scripts/verify`, which includes gitleaks over the tree.

## 6. Report

List the targets by outcome: kept live with the commit, take-repo with each `chezmoi apply --force` command for Vlad, and skipped.
