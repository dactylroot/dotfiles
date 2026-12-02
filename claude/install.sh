#!/usr/bin/env bash
# Install agent-config symlinks into ~/.claude (and ~/.claude-personal, ~/.claude-work if present).
#
# Canonical content lives in this dotfiles repo under claude/. The live ~/.claude/
# files are replaced with symlinks so edits in the repo flow through immediately
# and `git pull` is the only sync step needed across machines.
#
# Usage:
#   ./claude/install.sh                 # default: target ~/.claude
#   ./claude/install.sh ~/.claude       # explicit target
#   ./claude/install.sh --all           # also link ~/.claude-personal and ~/.claude-work if they exist
#
# Existing files at the target are backed up to <file>.bak before being replaced.
# Idempotent: re-running won't clobber an existing .bak, and re-links cleanly.

set -euo pipefail

# Resolve the repo root (parent of this script's dir, i.e. the dotfiles repo root).
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo_root="$(cd "$script_dir/.." && pwd)"

FILES=(AGENTS.md CLAUDE.md RTK.md)

link_into() {
  local target_dir="$1"
  if [ ! -d "$target_dir" ]; then
    echo "skip: $target_dir (does not exist)"
    return 0
  fi
  echo "linking into $target_dir"
  for f in "${FILES[@]}"; do
    local src="$repo_root/claude/$f"
    local dst="$target_dir/$f"
    if [ -L "$dst" ]; then
      rm "$dst"
    elif [ -e "$dst" ]; then
      if [ ! -e "$dst.bak" ]; then
        mv "$dst" "$dst.bak"
        echo "  backed up $f -> $f.bak"
      else
        rm "$dst"
      fi
    fi
    ln -s "$src" "$dst"
    echo "  linked $f"
  done
}

all=false
target="${HOME}/.claude"
while [ $# -gt 0 ]; do
  case "$1" in
    --all) all=true; shift ;;
    -h|--help)
      sed -n '2,16p' "$0"; exit 0 ;;
    *) target="$1"; shift ;;
  esac
done

link_into "$target"
if [ "$all" = true ]; then
  link_into "${HOME}/.claude-personal"
  link_into "${HOME}/.claude-work"
fi

echo
echo "Done. Files linked: ${FILES[*]}"
echo "Sync workflow: edit in $repo_root/claude/ -> git commit && git push -> git pull on other machines."
