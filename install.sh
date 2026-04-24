#!/usr/bin/env bash
# Встановлює промпти з цього репо в ~/.claude/commands/ та ~/.codex/prompts/
# через symlinks, щоб редагування в репо відразу було видно в обох інструментах.

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROMPTS_DIR="$REPO_DIR/prompts"

CLAUDE_DIR="$HOME/.claude/commands"
CODEX_DIR="$HOME/.codex/prompts"

echo "📁 Repo: $REPO_DIR"
echo "📁 Prompts source: $PROMPTS_DIR"
echo ""

mkdir -p "$CLAUDE_DIR"
mkdir -p "$CODEX_DIR"

link_all() {
  local target_dir="$1"
  local label="$2"
  echo "🔗 Linking → $target_dir ($label)"
  local count=0
  for f in "$PROMPTS_DIR"/*.md; do
    [ -e "$f" ] || continue
    local name
    name="$(basename "$f")"
    local dst="$target_dir/$name"

    if [ -L "$dst" ]; then
      rm "$dst"
    elif [ -e "$dst" ]; then
      echo "   ⚠️  $name вже існує як файл (не symlink) — пропускаю. Видали вручну, якщо хочеш перезаписати."
      continue
    fi

    ln -s "$f" "$dst"
    count=$((count + 1))
    echo "   ✓ $name"
  done
  echo "   Всього: $count"
  echo ""
}

link_all "$CLAUDE_DIR" "Claude Code"
link_all "$CODEX_DIR" "Codex"

echo "✅ Готово."
echo ""
echo "Перевір у Claude Code:  запусти 'claude' і набери /"
echo "Перевір у Codex:        запусти 'codex' і набери /"
echo ""
echo "Доступні команди:"
for f in "$PROMPTS_DIR"/*.md; do
  [ -e "$f" ] || continue
  name="$(basename "$f" .md)"
  desc="$(grep -m1 '^description:' "$f" | sed 's/description: //')"
  printf "   /%-20s %s\n" "$name" "$desc"
done
