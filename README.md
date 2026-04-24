# ai-prompts

Глобальна бібліотека промптів для **Claude Code** і **Codex** — один файл працює в обох.

## Що всередині

```
prompts/           ← джерело правди, один файл = одна slash-команда
templates/         ← шаблони CLAUDE.md та AGENTS.md для проєктів
brainstorm/        ← довші промпти для Claude.ai web chat (думання, не код)
install.sh         ← symlink-ить prompts/ в обидва інструменти
```

## Встановлення

```bash
git clone <url> ~/code/ai-prompts
cd ~/code/ai-prompts
./install.sh
```

Скрипт створить symlinks у `~/.claude/commands/` і `~/.codex/prompts/`.
Редагуєш файл у `prompts/` → зміни видно обом інструментам одразу.

Після встановлення **перезапусти** Claude Code / Codex, щоб вони перечитали команди.

## Команди

| Команда | Коли використовувати |
|---|---|
| `/bug-investigate <опис>` | Знайти root cause бага, БЕЗ фіксу |
| `/bug-fix <опис>` | Виправити баг мінімальними змінами + regression test |
| `/bug-test <опис>` | Написати regression test окремо |
| `/bug-review` | Ревʼю багфіксу (staged / PR) |
| `/commit-msg [контекст]` | Згенерувати commit message для staged changes або поточного diff |
| `/feat-plan <опис>` | Спланувати реалізацію фічі перед кодом |
| `/feat-impl <опис>` | Реалізувати фічу згідно з планом і архітектурою |
| `/feat-review` | Ревʼю реалізації фічі |
| `/ref-plan <ціль>` | Спланувати рефакторинг — що і як безпечно |
| `/ref-do <ціль>` | Зробити рефакторинг без зміни поведінки |
| `/ref-review` | Ревʼю рефакторингу |
| `/review-pr` | Загальне ревʼю перед PR (баги, безпека, перфоманс) |
| `/review-arch` | Архітектурне ревʼю підходу |
| `/onboard [фокус]` | Онбординг — пройтися по архітектурі і ризиках |

## Типовий workflow

**Баг:**
```
/bug-investigate юзер не може залогінитись після reset password
→ обговорюємо root cause
→ /bug-fix підтверджений root cause
→ /bug-review
```

**Фіча:**
```
/feat-plan дозволити імпорт CSV з мапінгом колонок
→ корегуємо план
→ /feat-impl згідно з планом
→ /feat-review
```

**Рефакторинг:**
```
/ref-plan модуль notifications — забагато дублювання
→ вибираємо, що чіпати
→ /ref-do
→ /ref-review
```

## CLAUDE.md / AGENTS.md у проєктах

Твій промпт "онбординг" перестає бути потрібним, якщо в корені кожного проєкту є `CLAUDE.md` (для Claude Code) або `AGENTS.md` (для Codex). Обидва читаються автоматично при старті сесії.

Скопіюй шаблон і заповни:
```bash
cp ~/code/ai-prompts/templates/CLAUDE.md /path/to/project/CLAUDE.md
cp ~/code/ai-prompts/templates/AGENTS.md /path/to/project/AGENTS.md
```

Codex також читає `~/.codex/AGENTS.md` (глобальний) — туди можна покласти спільні правила для всіх проєктів (стиль коду, working agreements).

## Як додати нову команду

1. Створи `prompts/моя-команда.md` з frontmatter:
   ```markdown
   ---
   description: Що робить команда
   argument-hint: [які аргументи]
   ---

   Тіло промпту з $ARGUMENTS (або $1, $2, $FILE, $TICKET тощо).
   ```
2. `./install.sh` (тільки при першому додаванні — symlinks потім оновлюються автоматично).
3. Перезапусти Claude Code / Codex.

## Плейсхолдери

Однакові в обох інструментах:

- `$ARGUMENTS` — все, що користувач набрав після команди
- `$1` … `$9` — позиційні аргументи (розділені пробілами)
- `$FILE`, `$TICKET`, `$FOCUS` … — іменовані (`KEY=value`, значення з пробілами в лапках)
- `$$` — літеральний `$`

Приклад виклику з іменованими: `/bug-fix TICKET=#1234 FOCUS="race condition"`

## Далі

- Додати MCP-сервери (GitHub / Linear / Sentry) → команди зможуть самі витягувати issues, stack traces, PRs
- Налаштувати hooks у `.claude/settings.json` (pre-commit лінтер, post-edit форматер)
- `/install-github-app` у Claude Code → автоматичні ревʼю PR-ів за `review-pr.md`
