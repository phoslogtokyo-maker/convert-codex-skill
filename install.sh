#!/bin/bash
set -e

SKILL_NAME="convert-codex-skill"
SKILL_SRC="$(cd "$(dirname "$0")/skills/$SKILL_NAME" && pwd)"
SKILL_DEST="$HOME/.claude/skills/$SKILL_NAME.md"

if [ ! -f "$SKILL_SRC/SKILL.md" ]; then
  echo "Error: SKILL.md not found at $SKILL_SRC/SKILL.md" >&2
  exit 1
fi

mkdir -p "$HOME/.claude/skills"

if [ -f "$SKILL_DEST" ]; then
  cp "$SKILL_DEST" "${SKILL_DEST}.bak"
  echo "Backed up existing skill to ${SKILL_DEST}.bak"
fi

cp "$SKILL_SRC/SKILL.md" "$SKILL_DEST"
echo "Installed: $SKILL_DEST"
echo "Trigger:   /$SKILL_NAME"
