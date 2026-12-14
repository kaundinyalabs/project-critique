# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Commands

No build, lint, or test tooling. Only checks available:

- Syntax check: `sh -n github_checkout.sh && sh -n github_update.sh`
- Run from inside this folder only. `BASE` is `dirname "$PWD"`, so running from elsewhere clones or pulls into the wrong parent.
  - One-time setup: `sh github_checkout.sh`
  - Re-run to pull everything: `sh github_update.sh`
- Both scripts clone or pull real GitHub repos and create symlinks in the parent directory. Don't run them casually; they are not dry-run.

## Architecture

This folder is a hub-level bootstrap, not an application. The two scripts manage sibling repos that live *outside* this git repo, at `$BASE/<dir>`.

**Two GitHub orgs.** `vaippu` and `MarketingTools` are under `kaundinyalabs`. `kaundinyalabs-package` (local dir) is the `kaundinyalabs-website` repo under `wegofwd2020-hub`. The local dir name intentionally differs from the repo name. Preserve this mapping when editing; see README.md for the entity-boundary note.

**Repo list is duplicated by hand.** Adding or removing a project means editing both scripts:
- `github_checkout.sh`: `PROJECTS` (clone URL + branch) and `MEM` (memory source + symlink name)
- `github_update.sh`: `PROJECT_DIRS` and `MEM_PROJECTS`

Nothing checks that these agree.

**Memory is per-project and path-encoded.** Claude's memory for a project lives at `~/.claude/projects/<enc(abs path)>/memory`, where `enc` turns `/` and `_` into `-`. Checkout places git-backed memory repos there and symlinks `$BASE/_claude-memory-<proj>` to them. Entries marked `LOCAL` only create the directory; they are not synced across machines. Symlink targets are absolute, so they are tied to the machine's path layout.

**Auth preflight must stay in both scripts.** `gh` and `git` authenticate separately. Without `gh auth setup-git` registered as git's credential helper, `git` prompts for a username and hangs the loop. `GIT_TERMINAL_PROMPT=0` turns that into an error. Keep both in place when editing.

**Update semantics.** `github_update.sh` fetches with `--prune`, skips dirty repos, does `pull --ff-only`, and reports `MERGED`/`ORPHANED` when the upstream branch was deleted on the remote. It reports; it does not repair.

## Open items

- The website repo sits under the WeGoFwd org while the rest are under kaundinyalabs. Tracked for cleanup in the WeGoFwd memory note `kaundinya-wegofwd-boundary`.
- `vaippu` and `kaundinyalabs-package` memory are local-only and need a `*-memory` GitHub repo before they can sync (see README.md).
