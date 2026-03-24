# Minerals

`Minerals` это CLI-приложение для установки и управления Git hooks:

- `pre-commit` с quality gate и spinner UI
- безопасная инъекция в любой git-репозиторий по абсолютному или относительному пути
- автоматическое сохранение резервных копий существующих хуков

Основная команда:

```bash
minerals
```

В проекте также есть thin wrapper `bin/git-minerals`, если захочешь использовать git-style entrypoint.

## Быстрый старт

Сделать команду доступной глобально:

```bash
./bin/minerals install-cli
```

Если `~/.local/bin` ещё не в `PATH`, добавь:

```bash
export PATH="$HOME/.local/bin:$PATH"
```

После этого можно инжектить хуки в любой проект:

```bash
minerals inject \
  --target /absolute/path/to/other-repo \
  --project-dir . \
  --staged-pattern '^(src/|package.json|tsconfig.json)' \
  --check 'Lint::npm run lint' \
  --check 'Format check::npm run format:check' \
  --check 'Type check::npm run type-check' \
  --check 'Build::npm run build'
```

## Команды

### `minerals inject`

Устанавливает в целевой репозиторий:

- `.git/hooks/pre-commit`
- `.git/hooks/.minerals/common.sh`
- `.git/hooks/.minerals/ui.sh`
- `.minerals.conf`

Если в репозитории уже был `pre-commit`, он сохраняется как:

- `.git/hooks/pre-commit.minerals-backup`

Установленный hook после своей логики вызывает сохранённую backup-версию.

Пример для текущего репозитория:

```bash
minerals inject \
  --target . \
  --project-dir frontend \
  --staged-pattern '^frontend/' \
  --check 'Lint::npm run lint' \
  --check 'Format check::npm run format:check' \
  --check 'Type check::npm run type-check' \
  --check 'Build::npm run build'
```

### `minerals uninstall`

Удаляет управляемые хуки и восстанавливает оригинальные backup-файлы:

```bash
minerals uninstall --target /absolute/path/to/other-repo
```

### `minerals install-cli`

Создаёт symlink команды в `~/.local/bin`:

```bash
minerals install-cli
```

Можно выбрать другой каталог:

```bash
minerals install-cli --bin-dir /usr/local/bin
```

## Совместимость

Старый сценарий через `install.sh` сохранён. Теперь это wrapper, который проксирует вызов в:

```bash
./bin/minerals inject ...
```

## Конфиг

Файл `.minerals.conf` остаётся Bash-конфигом. Пример:

```bash
HOOK_PROJECT_DIR=frontend
HOOK_STAGED_PATTERN='^frontend/'
HOOK_CHECK_LABELS=(
  Lint
  "Format check"
  "Type check"
  Build
)
HOOK_CHECK_COMMANDS=(
  "npm run lint"
  "npm run format:check"
  "npm run type-check"
  "npm run build"
)
```

## Поведение хуков

- `pre-commit` запускается только если staged-файлы совпали с `HOOK_STAGED_PATTERN`
