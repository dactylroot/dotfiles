#!/usr/bin/env bash
# Backward-compatibility shim. The top-level install.sh now installs the
# agent config (claude + opencode) along with all other dotfiles. This script
# just delegates to it so older instructions still work.
#
# The CLAUDE.md/AGENTS.md/RTK.md files here are the canonical content; the
# top-level installer symlinks them into ~/.claude and ~/.config/opencode via
# the shared install root (~/.config/dotfiles).
exec "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/install.sh" "$@"
