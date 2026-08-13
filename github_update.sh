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

# --- auth preflight (see github_checkout.sh for the full explanation) --------
# gh's token is invisible to plain `git pull` unless gh is registered as git's
# credential helper. Without it `git pull` BLOCKS on a username prompt rather
# than erroring, which would hang this loop indefinitely.
if ! git config --get-all 'credential.https://github.com.helper' 2>/dev/null \
     | grep -q 'gh auth git-credential'; then
  if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
    echo "Registering gh as git's credential helper (one-time): gh auth setup-git"
    gh auth setup-git
  else
    echo "WARNING: no GitHub credential helper and gh is unavailable/unauthenticated." >&2
    echo "         Fetches of private repos will be reported as ERROR. Run: gh auth login" >&2
  fi
fi
GIT_TERMINAL_PROMPT=0; export GIT_TERMINAL_PROMPT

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
    # Don't assume 'main': vaippu's default is 'master'. Prefer refs/remotes/<remote>/HEAD,
    # but these clones don't have it set, so fall back to whichever of main/master the
    # remote actually has. (`git remote set-head -a origin` would populate HEAD permanently.)
    def=$(git -C "$d" symbolic-ref -q --short "refs/remotes/$remote/HEAD" 2>/dev/null)
    def=${def#"$remote/"}
    if [ -z "$def" ]; then
      for cand in main master; do
        if git -C "$d" rev-parse --verify -q "refs/remotes/$remote/$cand" >/dev/null 2>&1; then
          def="$cand"; break
        fi
      done
    fi
    if [ -z "$def" ]; then
      printf '  ORPHANED   %s (%s) — upstream deleted on remote, no %s/main or %s/master to compare against\n' \
        "$label" "$br" "$remote" "$remote"
      return
    fi
    if git -C "$d" merge-base --is-ancestor HEAD "$remote/$def" 2>/dev/null; then
      printf '  MERGED     %s (%s) — upstream deleted on remote; switch back: git -C %s checkout %s\n' "$label" "$br" "$d" "$def"
    else
      printf '  ORPHANED   %s (%s) — upstream deleted on remote, NOT in %s/%s\n' "$label" "$br" "$remote" "$def"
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
