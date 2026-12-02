#!/usr/bin/env bash
# Modern symlink-based dotfiles installer.
#
# Design
# ------
# A standard install root (default ~/.config/dotfiles) holds symlinks into the
# dotfiles repo. Every consumer link (~/.gitconfig, ~/.claude/CLAUDE.md,
# ~/.config/opencode/AGENTS.md, ...) points into the install root, NOT directly
# into the repo checkout. This makes consumer symlinks portable across machines
# and independent of where the repo was cloned: moving the repo only requires
# re-running this script, which re-points the single install-root layer.
#
#   ~/.gitconfig            -> ~/.local/share/dotfiles/.gitconfig      -> <repo>/.gitconfig
#   ~/.claude/CLAUDE.md     -> ~/.local/share/dotfiles/claude/CLAUDE.md -> <repo>/claude/CLAUDE.md
#
# Files with personal/machine-specific content use an overlay pattern: the
# shared base is symlinked, and a gitignored sidecar in $HOME (*.local) holds
# per-machine overrides. git identity/credentials -> ~/.gitconfig.local.
#
# AGENTS.md is the canonical agent-instruction file. CLAUDE.md is a one-line
# `@AGENTS.md` stub so Claude Code still loads it; OpenCode reads
# ~/.config/opencode/AGENTS.md as its user-global instructions. Both point at
# the same canonical AGENTS.md via the install root.
#
# Idempotent: re-running is safe. Existing real files are backed up to
# <file>.bak before being replaced; an existing .bak is never clobbered.
#
# Usage
# -----
#   ./install.sh                 install everything (all profiles)
#   ./install.sh --no-profiles   skip ~/.claude-personal / ~/.claude-work
#   ./install.sh --help
#
#   DOTFILES_INSTALL_ROOT=/foo/bar ./install.sh   override the install root

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
install_root="${DOTFILES_INSTALL_ROOT:-$HOME/.local/share/dotfiles}"

with_profiles=true
while [ $# -gt 0 ]; do
  case "$1" in
    --no-profiles) with_profiles=false; shift ;;
    -h|--help) sed -n '2,33p' "$0"; exit 0 ;;
    *) echo "unknown arg: $1" >&2; exit 1 ;;
  esac
done

echo "dotfiles repo:   $repo_root"
echo "install root:    $install_root"
echo "profiles:        $with_profiles"
echo

# --- helpers ----------------------------------------------------------------

# Make $dst a symlink to $src (absolute). Backs up an existing non-symlink dst
# to <dst>.bak (never clobbering an existing .bak). Idempotent for symlinks.
link() {
  local src="$1" dst="$2"
  mkdir -p "$(dirname "$dst")"
  if [ -L "$dst" ]; then
    rm "$dst"
  elif [ -e "$dst" ]; then
    if [ ! -e "$dst.bak" ]; then
      mv "$dst" "$dst.bak"
      echo "    backed up $(basename "$dst") -> $(basename "$dst").bak"
    else
      rm "$dst"
    fi
  fi
  ln -s "$src" "$dst"
}

# Ensure the install-root entry for a repo-relative path points at the repo.
# Call before linking consumers. $1 = repo-relative path (e.g. ".gitconfig").
seed() {
  local rel="$1"
  local src="$repo_root/$rel"
  local dst="$install_root/$rel"
  if [ ! -e "$src" ]; then
    echo "  skip: $rel (not in repo)"
    return 1
  fi
  mkdir -p "$(dirname "$dst")"
  [ -L "$dst" ] && rm "$dst"
  ln -s "$src" "$dst"
}

# Install a repo file as a consumer symlink: consumer -> install_root -> repo.
# $1 = repo-relative path, $2 = consumer absolute path.
install_link() {
  local rel="$1" consumer="$2"
  seed "$rel" || return 0
  link "$install_root/$rel" "$consumer"
  echo "  linked $consumer"
}

# Overlay install: symlink the shared base, and on first migration copy any
# existing real consumer file's content into a *.local sidecar so nothing is
# lost. $1 = repo-relative base, $2 = consumer path, $3 = sidecar path.
install_overlay() {
  local rel="$1" consumer="$2" sidecar="$3"
  seed "$rel" || return 0
  if [ -f "$consumer" ] && [ ! -L "$consumer" ] && [ ! -e "$sidecar" ]; then
    cp "$consumer" "$sidecar"
    echo "    migrated existing content -> $sidecar"
    echo "    (trim it to personal bits only; base is now managed)"
  fi
  link "$install_root/$rel" "$consumer"
  echo "  linked $consumer  (base; overrides in $sidecar)"
}

# Link a repo subdir into a consumer parent dir. Ensures the parent is a real
# dir (backs up a symlinked parent so runtime artifacts stay out of the repo).
install_subdir() {
  local rel="$1" consumer="$2"
  seed "$rel" || return 0
  local parent
  parent="$(dirname "$consumer")"
  if [ -L "$parent" ]; then
    if [ ! -e "$parent.bak" ]; then
      mv "$parent" "$parent.bak"
      echo "    backed up $(basename "$parent") -> $(basename "$parent").bak"
    else
      rm "$parent"
    fi
  fi
  mkdir -p "$parent"
  link "$install_root/$rel" "$consumer"
  echo "  linked $consumer"
}

# --- prep -------------------------------------------------------------------

# Populate git submodules (vim plugins) on fresh clones.
if [ -f "$repo_root/.gitmodules" ]; then
  git -C "$repo_root" submodule update --init --recursive
fi
mkdir -p "$install_root"

# --- classic dotfiles -------------------------------------------------------

echo "== classic dotfiles =="

# Safe to symlink directly (identical across machines, no personal content).
install_link ".inputrc" "$HOME/.inputrc"
install_link ".psqlrc"  "$HOME/.psqlrc"
install_link ".vimrc"   "$HOME/.vimrc"
install_link ".screenrc" "$HOME/.screenrc"

# Overlay: shared base (aliases, settings) + per-machine identity/credentials.
install_overlay ".gitconfig" "$HOME/.gitconfig" "$HOME/.gitconfig.local"

# Vim: symlink the plugin dirs individually so runtime files like .netrwhist
# stay in ~/.vim and never pollute the repo.
install_subdir ".vim/autoload" "$HOME/.vim/autoload"
install_subdir ".vim/bundle"   "$HOME/.vim/bundle"
install_subdir ".vim/colors"    "$HOME/.vim/colors"

# ipython: only profile_default is version-controlled.
install_subdir ".ipython/profile_default" "$HOME/.ipython/profile_default"

# NOTE: ~/.bashrc is intentionally NOT managed. It carries both OS defaults
# (e.g. the stock Ubuntu /etc/skel .bashrc) and per-machine personal additions
# that do not overlay cleanly onto the repo's standalone .bashrc. The repo's
# .bashrc is kept as a reference; manage ~/.bashrc by hand if desired.

# --- agent config (Claude Code + OpenCode) ----------------------------------

echo
echo "== agent config (claude + opencode) =="

# AGENTS.md = canonical. CLAUDE.md = one-line @AGENTS.md stub (Claude Code).
# RTK.md content is inlined into AGENTS.md (kept in the repo as reference but
# no longer imported, since the @file syntax is Claude Code-specific and
# OpenCode does not support it).
AGENT_FILES=(claude/AGENTS.md claude/CLAUDE.md)

# Claude Code profile dirs sharing the config.
CLAUDE_DIRS=("$HOME/.claude")
if [ "$with_profiles" = true ]; then
  [ -d "$HOME/.claude-personal" ] && CLAUDE_DIRS+=("$HOME/.claude-personal")
  [ -d "$HOME/.claude-work" ]    && CLAUDE_DIRS+=("$HOME/.claude-work")
fi

for d in "${CLAUDE_DIRS[@]}"; do
  echo "  profile: $d"
  for f in "${AGENT_FILES[@]}"; do
    install_link "$f" "$d/$(basename "$f")"
  done
done

# OpenCode reads ~/.config/opencode/AGENTS.md as its user-global instructions.
echo "  opencode: $HOME/.config/opencode/AGENTS.md"
install_link "claude/AGENTS.md" "$HOME/.config/opencode/AGENTS.md"

# --- skills (Claude Code + OpenCode) ----------------------------------------

echo
echo "== skills =="

# Skills in claude/skills/<id>/SKILL.md are symlinked into ~/.claude/skills/.
# OpenCode discovers ~/.claude/skills/ as a compatibility source, so one set
# of skill files serves both tools.
#
# Only skills present in the repo are managed. Existing entries in
# ~/.claude/skills/ that don't correspond to a repo skill are left alone
# (this includes ~/.claude/skills/synced/ and .trash/ which are Claude Code
# internals, and project-managed symlinks like program-strategy -> <project>).
if [ -d "$repo_root/claude/skills" ]; then
  for skill_dir in "$repo_root"/claude/skills/*/; do
    [ -d "$skill_dir" ] || continue
    skill_id="$(basename "$skill_dir")"
    # Skip Claude Code's own managed dirs if they ever appear in the repo.
    case "$skill_id" in
      synced|.trash) continue ;;
    esac
    install_subdir "claude/skills/$skill_id" "$HOME/.claude/skills/$skill_id"
  done
else
  echo "  (no claude/skills/ in repo - skipping)"
fi

# --- done -------------------------------------------------------------------

echo
echo "Done. Backups (if any) are beside each linked file as <name>.bak."
echo
echo "Sync workflow:"
echo "  edit in $repo_root -> git commit && git push"
echo "  on other machines: git pull && ./install.sh   (re-points install root)"
echo
echo "Per-machine overlay files (NOT version controlled):"
echo "  ~/.gitconfig.local   git identity, credentials, URL rewrites"
