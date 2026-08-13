#!/bin/sh
# github_checkout.sh — one-time clone of every Kaundinya Labs repo (+ git-backed memory)
# onto a fresh machine. Companion to github_update.sh (re-runnable pull).
#
#   RUN FROM INSIDE THIS FOLDER:  cd kaundinya-labs/project-critique && sh github_checkout.sh
#   BASE (the hub folder) is derived as the parent of the current working directory, so it
#   works wherever the kaundinya-labs tree lives.
#
# ENTITY SPLIT (see README.md): repos span TWO GitHub orgs.
#   - vaippu, MarketingTools        -> github.com/kaundinyalabs
#   - kaundinyalabs-package (site)  -> github.com/wegofwd2020-hub/kaundinyalabs-website
#     (local dir name intentionally differs from the repo name)
# Cloning over HTTPS (repos' current remotes; gh CLI is authed). For SSH, swap the URLs to
# git@github.com:<org>/<repo>.git.
set -e
BASE="$(dirname "$PWD")"                 # hub = parent of CWD
PROOT="$HOME/.claude/projects"
enc() { echo "$1" | sed 's|[/_]|-|g'; }  # project abs path -> ~/.claude/projects encoding

# local_dir | clone_url | default_branch (branch is informational; clone takes the remote default)
PROJECTS="
vaippu|https://github.com/kaundinyalabs/vaippu.git|master
MarketingTools|https://github.com/kaundinyalabs/MarketingTools.git|main
kaundinyalabs-package|https://github.com/wegofwd2020-hub/kaundinyalabs-website.git|main
"

echo "Project repos:"
echo "$PROJECTS" | while IFS='|' read -r dir url br; do
  [ -z "$dir" ] && continue
  P="$BASE/$dir"
  if [ -d "$P/.git" ]; then echo "  skip (exists): $dir"; else
    git clone "$url" "$P"
    echo "  cloned: $dir -> $P (branch $br)"
  fi
done

# project_dir | memory_source | symlink_name
#   memory_source = a clone URL (git-backed memory) OR the literal LOCAL (local-only, no remote).
#   LOCAL memories exist only on the origin machine; here we just create the dir + symlink so
#   Claude has a place to write. They are NOT synced across machines.
MEM="
MarketingTools|https://github.com/wegofwd2020-hub/MarketingTools-memory.git|_claude-memory-MarketingTools
vaippu|LOCAL|_claude-memory-vaippu
kaundinyalabs-package|LOCAL|_claude-memory-kaundinyalabs-package
"

echo "Memory repos:"
echo "$MEM" | while IFS='|' read -r proj src sym; do
  [ -z "$proj" ] && continue
  M="$PROOT/$(enc "$BASE/$proj")/memory"
  if [ "$src" = "LOCAL" ]; then
    mkdir -p "$M"
    echo "  local-only (not cloned): $proj -> $M"
  elif [ -d "$M/.git" ]; then
    echo "  skip (exists): ${proj}-memory"
  else
    mkdir -p "$(dirname "$M")"
    git clone "$src" "$M"
    echo "  cloned: ${proj}-memory -> $M"
  fi
  SYM="$BASE/$sym"
  [ -e "$SYM" ] || ln -s "$M" "$SYM"
done
