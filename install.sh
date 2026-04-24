#!/usr/bin/env bash
# Встановлює промпти в:
#   ~/.claude/commands/    — slash-команди Claude Code (як /bug-investigate)
#   ~/.codex/skills/       — skills Codex v0.124+ (implicit + explicit invocation через $name)
# Додатково регенерує prompts/help.md зі списком команд.

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROMPTS_DIR="$REPO_DIR/prompts"

CLAUDE_DIR="$HOME/.claude/commands"
CODEX_SKILLS_DIR="$HOME/.codex/skills"
CODEX_PROMPTS_DIR="$HOME/.codex/prompts"

echo "📁 Repo: $REPO_DIR"
echo "📁 Prompts source: $PROMPTS_DIR"
echo ""

# ──────────────────────────────────────────────────────────────
# Генерація help.md (працює і як slash-команда в Claude Code,
# і як skill у Codex — один файл для обох)
# ──────────────────────────────────────────────────────────────
generate_help() {
  local help_file="$PROMPTS_DIR/help.md"
  echo "📝 Генерую $help_file"

  {
    echo "---"
    echo "description: Показати список доступних AI-команд/skills з цього репо. Використовувати коли користувач питає 'help', 'список команд', 'що ти вмієш', 'які команди доступні', 'які skills є', або явно викликає /help чи \$help. Не виконуй інші команди зі списку — просто покажи таблицю."
    echo "---"
    echo ""
    echo "Виведи користувачу таблицю нижче як є, без змін чи скорочень."
    echo "**Зберігай плейсхолдери в квадратних дужках поруч з командами** — вони показують, які аргументи приймає команда."
    echo "**Не виконуй жодної з команд зі списку** — цей skill призначений ТІЛЬКИ для показу списку. Якщо користувач хоче виконати одну з команд, він викличе її окремо."
    echo ""
    echo "## Доступні команди"
    echo ""
    echo "| Команда | Опис |"
    echo "|---|---|"

    for f in "$PROMPTS_DIR"/*.md; do
      [ -e "$f" ] || continue
      local name
      name="$(basename "$f" .md)"
      [ "$name" = "help" ] && continue

      local desc
      desc="$(grep -m1 '^description:' "$f" | sed 's/^description:[[:space:]]*//' || true)"

      local hint
      hint="$(grep -m1 '^argument-hint:' "$f" | sed 's/^argument-hint:[[:space:]]*//' || true)"

      if [ -n "$hint" ]; then
        echo "| \`$name $hint\` | $desc |"
      else
        echo "| \`$name\` | $desc |"
      fi
    done

    echo "| \`help\` | Показати цей список команд |"
    echo ""
    echo "## Як викликати"
    echo ""
    echo "**У Claude Code:** через слеш, напр. \`/bug-investigate опис бага\`"
    echo ""
    echo "**У Codex:** природним текстом (Codex сам вибере skill на основі опису) або явно через \`\$\`:"
    echo ""
    echo "> \$bug-investigate юзер не може залогінитись"
    echo ""
    echo "Також: у Codex можна подивитись усі skills (разом із вбудованими) через \`/skills\`."
    echo ""
    echo "## Типовий workflow"
    echo ""
    echo "- **Баг:** \`bug-investigate\` → (обговорення root cause) → \`bug-fix\` → \`bug-review\`"
    echo "- **Фіча:** \`feat-plan\` → (корегування плану) → \`feat-impl\` → \`feat-review\`"
    echo "- **Рефакторинг:** \`ref-plan\` → \`ref-do\` → \`ref-review\`"
    echo "- **Коміт:** \`commit-msg [опційний контекст]\`"
    echo "- **Новий проєкт:** \`onboard\` або \`onboard [фокус]\`"
    echo "- **Перед PR:** \`review-pr\`, для складних змін — \`review-arch\`"
  } > "$help_file"
}

# ──────────────────────────────────────────────────────────────
# Claude Code: symlinks в ~/.claude/commands/
# ──────────────────────────────────────────────────────────────
install_claude_commands() {
  echo "🔗 Claude Code → $CLAUDE_DIR"
  mkdir -p "$CLAUDE_DIR"

  local count=0
  for f in "$PROMPTS_DIR"/*.md; do
    [ -e "$f" ] || continue
    local name
    name="$(basename "$f")"
    local dst="$CLAUDE_DIR/$name"

    # Завжди перезаписуємо — і symlinks, і копії (Windows-friendly)
    if [ -e "$dst" ] || [ -L "$dst" ]; then
      rm -f "$dst"
    fi

    ln -s "$f" "$dst"
    count=$((count + 1))
    echo "   ✓ $name"
  done
  echo "   Всього: $count"
  echo ""
}

# ──────────────────────────────────────────────────────────────
# Codex: skills у ~/.codex/skills/<n>/SKILL.md
# ──────────────────────────────────────────────────────────────
generate_codex_skill() {
  local src="$1"
  local name
  name="$(basename "$src" .md)"

  local skill_dir="$CODEX_SKILLS_DIR/$name"
  local skill_file="$skill_dir/SKILL.md"

  mkdir -p "$skill_dir"

  local desc
  desc="$(grep -m1 '^description:' "$src" | sed 's/^description:[[:space:]]*//' || true)"

  local hint
  hint="$(grep -m1 '^argument-hint:' "$src" | sed 's/^argument-hint:[[:space:]]*//' || true)"

  # Body = все після другого --- рядка (після закриття frontmatter)
  local body
  body="$(awk 'BEGIN{c=0} /^---$/{c++; next} c>=2{print}' "$src")"

  # Розширений опис для implicit matching у Codex
  local full_desc="$desc"
  if [ -n "$hint" ]; then
    full_desc="$full_desc. Очікуваний вхід: $hint."
  fi
  # Help-skill має власний самодостатній опис — не додаємо стандартну підказку
  if [ "$name" != "help" ]; then
    full_desc="$full_desc Використовуй, коли користувач описує відповідну задачу в повідомленні, явно просить виконати цей крок, або згадує \$$name."
  fi

  {
    echo "---"
    echo "name: $name"
    # YAML folded block scalar (>-): ігнорує двокрапки, лапки, дужки всередині тексту.
    # Згортає кілька рядків в один — якщо description одно-рядковий, видача не зміниться.
    echo "description: >-"
    echo "  $full_desc"
    echo "---"
    echo ""
    # У skill-форматі аргументи беруться з контексту чату, не з $ARGUMENTS
    echo "$body" | sed 's/\$ARGUMENTS/деталі задачі з повідомлення користувача/g'
  } > "$skill_file"
}

install_codex_skills() {
  echo "🎯 Codex skills → $CODEX_SKILLS_DIR"
  mkdir -p "$CODEX_SKILLS_DIR"

  # Чистимо застарілі custom prompts — у Codex v0.124+ вони не працюють
  if [ -d "$CODEX_PROMPTS_DIR" ]; then
    local old_count
    old_count="$(find "$CODEX_PROMPTS_DIR" -maxdepth 1 -name '*.md' 2>/dev/null | wc -l | tr -d ' ')"
    if [ "$old_count" -gt 0 ]; then
      echo "   🗑  Видаляю $old_count застарілих custom prompts з $CODEX_PROMPTS_DIR"
      rm -f "$CODEX_PROMPTS_DIR"/*.md
    fi
  fi

  local count=0
  for f in "$PROMPTS_DIR"/*.md; do
    [ -e "$f" ] || continue
    local name
    name="$(basename "$f" .md)"
    # help тепер теж skill — щоб працювало в обох інструментах

    generate_codex_skill "$f"
    count=$((count + 1))
    echo "   ✓ $name/SKILL.md"
  done
  echo "   Всього skills: $count"
  echo ""
}

# ──────────────────────────────────────────────────────────────
# Main
# ──────────────────────────────────────────────────────────────
generate_help
install_claude_commands
install_codex_skills

echo "✅ Готово."
echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Як користуватись:"
echo ""
echo "  Claude Code:  /bug-investigate опис бага"
echo "                /help  (покаже список)"
echo "                (перезапусти: exit → claude)"
echo ""
echo "  Codex:        Розслідуй баг: опис бага"
echo "                або: \$bug-investigate опис бага"
echo "                \$help  (покаже список наших команд)"
echo "                /skills (вбудований — покаже всі skills)"
echo "                (перезапусти: /exit → codex)"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Доступні шаблони:"
for f in "$PROMPTS_DIR"/*.md; do
  [ -e "$f" ] || continue
  name="$(basename "$f" .md)"
  desc="$(grep -m1 '^description:' "$f" | sed 's/description: //' | cut -c1-80)"
  printf "   %-20s %s\n" "$name" "$desc"
done
