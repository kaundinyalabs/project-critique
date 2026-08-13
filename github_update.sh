#!/bin/sh
# github_update.sh — pull latest in every Kaundinya Labs project repo and git-backed memory repo.
# Companion to github_checkout.sh (one-time clone). Safe to re-run; never touches dirty repos.
# Each repo is fetched with --prune first; if the current branch's upstream was deleted on the
# remote (merged PR whose branch was removed) it is reported MERGED / ORPHANED, not a hard ERROR.
#
#   RUN FROM INSIDE THIS FOLDER:  cd kaundinya-labs/project-critique && sh github_update.sh
#   BASE (the hub) = parent of CWD. See github_checkout.sh / README.md for the entity split.
#   vaippu is on 'master', the others on 'main' — upd() reads each repo's actual branch, so no
#   per-repo branch config is needed here.
set -u
BASE="$(dirname "$PWD")"          # one level above CWD = the hub folder
PROOT="$HOME/.claude/projects"
enc() { echo "$1" | sed 's|[/_]|-|g'; }

PROJECT_DIRS="vaippu MarketingTools kaundinyalabs-package"
# memory dirs that are git-backed (pullable). vaippu + kaundinyalabs-package memory are
# LOCAL-only (no remote) so they are intentionally NOT listed here.
MEM_PROJECTS="MarketingTools"

upd() {  # $1 = repo dir, $2 = label
  d="$1"; label="$2"
  if [ ! -d "$d/.git" ]; then printf '  MISSING    %s  (run github_checkout.sh)\n' "$label"; return; fi
  if [ -n "$(git -C "$d" status --porcelain 2>/dev/null)" ]; then
    printf '  DIRTY      %s  (skipped — commit/stash first)\n' "$label"; return
  fi
  br=$(git -C "$d" rev-parse --abbrev-ref HEAD 2>/dev/null)
  git -C "$d" fetch --prune origin >/dev/null 2>&1

  remote=$(git -C "$d" config --get "branch.$br.remote")
  merge=$(git -C "$d" config --get "branch.$br.merge")
  if [ -n "$remote" ] && [ -n "$merge" ] && \
     ! git -C "$d" rev-parse --verify -q "refs/remotes/$remote/${merge#refs/heads/}" >/dev/null 2>&1; then
    if git -C "$d" merge-base --is-ancestor HEAD "$remote/main" 2>/dev/null; then
      printf '  MERGED     %s (%s) — upstream deleted on remote; switch to main: git -C %s checkout main\n' "$label" "$br" "$d"
    else
      printf '  ORPHANED   %s (%s) — upstream deleted on remote, NOT in %s/main\n' "$label" "$br" "$remote"
    fi
    return
  fi

  out=$(git -C "$d" pull --ff-only 2>&1)
  if echo "$out" | grep -q 'Already up to date'; then
    printf '  up-to-date %s (%s)\n' "$label" "$br"
  elif echo "$out" | grep -qE 'Fast-forward|Updating'; then
    rng=$(echo "$out" | grep -oE '[0-9a-f]{7,}\.\.[0-9a-f]{7,}' | head -1)
    printf '  UPDATED    %s (%s) %s\n' "$label" "$br" "$rng"
  else
    printf '  ERROR      %s (%s): %s\n' "$label" "$br" "$(echo "$out" | tail -1)"
  fi
}

echo "Project repos:"
for n in $PROJECT_DIRS; do upd "$BASE/$n" "$n"; done

echo "Memory repos:"
for n in $MEM_PROJECTS; do upd "$PROOT/$(enc "$BASE/$n")/memory" "${n}-memory"; done
