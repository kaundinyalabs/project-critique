# kaundinya-labs — checkout / update scripts

Clone the Kaundinya Labs tree onto a new machine, and keep it current. Mirrors the
WeGoFwd `project-critique` github scripts, adapted for this entity's layout.

## Bootstrap on a new machine

This folder is **not itself a git repo**, so copy it over first (scp / USB / a gist),
then run from inside it:

```sh
mkdir -p ~/Documents/code/projects/kaundinya-labs
# ...copy this project-critique/ folder into that path...
cd ~/Documents/code/projects/kaundinya-labs/project-critique
sh github_checkout.sh     # one-time clone of all repos + git-backed memory
```

`BASE` (the hub) is derived as the **parent of the current directory**, so the tree can
live anywhere — always run the scripts *from inside this folder*.

## Keep it current

```sh
cd ~/Documents/code/projects/kaundinya-labs/project-critique
sh github_update.sh       # re-runnable; ff-only pull, skips dirty repos
```

## Repos (note the entity split)

| local dir | GitHub repo | org | branch |
|---|---|---|---|
| `vaippu` | `vaippu` | **kaundinyalabs** | `master` |
| `MarketingTools` | `MarketingTools` | **kaundinyalabs** | `main` |
| `kaundinyalabs-package` | `kaundinyalabs-website` | **wegofwd2020-hub** | `main` |

⚠ **Entity boundary is blurred** — the website repo lives under the *WeGoFwd* org, and its
local dir name (`kaundinyalabs-package`) differs from the repo name (`kaundinyalabs-website`).
Both facts are encoded in the scripts. Tracked for cleanup in the WeGoFwd memory note
`kaundinya-wegofwd-boundary`.

## Memory (`~/.claude/projects/<encoded-path>/memory`)

| project | memory | synced? |
|---|---|---|
| `MarketingTools` | `wegofwd2020-hub/MarketingTools-memory` | ✅ git-backed — cloned + pulled |
| `vaippu` | local-only | ❌ dir + symlink created, **not** synced across machines |
| `kaundinyalabs-package` | local-only | ❌ dir + symlink created, **not** synced |

Local-only memories exist only on the origin machine. To sync vaippu/package memory across
machines, first create a `*-memory` GitHub repo and push, then move it to the git-backed row
in `github_checkout.sh` (URL) and add it to `MEM_PROJECTS` in `github_update.sh`.
