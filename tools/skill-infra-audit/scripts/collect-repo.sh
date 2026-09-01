#!/usr/bin/env bash
# AIAS infra-audit · коллектор репозитория. ТОЛЬКО ЧТЕНИЕ.
# Запуск: collect-repo.sh <path> > raw/repos/<name>.md
# Печатает markdown. Из .env* берутся только имена ключей, значения не читаются.
set -u
R="${1:?path}"; R="${R%/}"
[ -d "$R/.git" ] || { echo "not a git repo: $R" >&2; exit 1; }
G() { git -C "$R" "$@" 2>/dev/null; }
S() { printf '\n## %s\n\n' "$1"; }
name=$(basename "$R")
now=$(date +%s)
last=$(G log -1 --format=%ct); first=$(G log --reverse --format=%ct | head -1)
days_since=$(( (now - ${last:-$now}) / 86400 ))
printf '# repo: %s · collected: %s\n' "$name" "$(date -u +%FT%TZ)"
S "identity"
echo "path: $R"
echo "remote: $(G remote get-url origin | sed -E 's#(https://|git@)github.com[:/]##; s#\.git$##')"
echo "branch: $(G rev-parse --abbrev-ref HEAD) · branches: $(G branch -r | grep -vc HEAD)"
echo "first commit: $(date -r "${first:-$now}" +%F 2>/dev/null || date -d @"${first:-$now}" +%F) · last commit: $(date -r "${last:-$now}" +%F 2>/dev/null || date -d @"${last:-$now}" +%F) · days since last: $days_since"
echo "commits: total $(G rev-list --count HEAD) · last 30d $(G rev-list --count --since='30 days ago' HEAD) · last 90d $(G rev-list --count --since='90 days ago' HEAD)"
echo "dirty working tree: $(G status --porcelain | wc -l | tr -d ' ') files"
S "authors (commits, share)"
total=$(G rev-list --count HEAD); G shortlog -sn --no-merges HEAD | head -8 | awk -v t="$total" '{c=$1; $1=""; sub(/^ /,""); printf "%s · %d · %d%%\n", $0, c, (t>0? c*100/t : 0)}'
S "size"
echo "tracked files: $(G ls-files | wc -l | tr -d ' ')"
echo "code lines (ts/tsx/js/py/php/sql/prisma): $(G ls-files | grep -E '\.(ts|tsx|js|jsx|py|php|sql|prisma)$' | grep -vE '(^|/)(node_modules|vendor|dist|build|\.next)/' | xargs -I{} sh -c 'cat "'"$R"'/{}" 2>/dev/null' | wc -l | tr -d ' ')"
S "stack"
[ -f "$R/package.json" ] && echo "node: $(jq -r '[.dependencies,.devDependencies] | add | keys | map(select(test("^(next|react|vue|nuxt|express|fastify|nestjs|@nestjs/core|prisma|@prisma/client|drizzle-orm|typeorm|sequelize|mongoose|zod|vitest|jest|playwright|@playwright/test|cypress|node-cron|bullmq|bull|agenda|pg|mysql2|ioredis|redis|tailwindcss|typescript|@anthropic-ai/sdk|openai|@google/generative-ai|telegraf|grammy|node-telegram-bot-api|axios|puppeteer|playwright-core|nodemailer|@aws-sdk/client-s3|minio|socket.io)$"))) | join(", ")' "$R/package.json" 2>/dev/null)"
[ -f "$R/package.json" ] && echo "scripts: $(jq -r '.scripts // {} | keys | join(", ")' "$R/package.json" 2>/dev/null | cut -c1-300)"
[ -f "$R/pyproject.toml" ] && echo "python: pyproject ($(grep -cE '^\s*"' "$R/pyproject.toml") lines of deps-ish)"
[ -f "$R/requirements.txt" ] && echo "python: requirements.txt $(grep -vcE '^\s*(#|$)' "$R/requirements.txt") deps: $(grep -ioE '^(django|fastapi|flask|celery|apscheduler|sqlalchemy|pandas|openai|anthropic|httpx|requests|telethon|aiogram|pytest)' "$R/requirements.txt" | tr '\n' ' ')"
[ -f "$R/composer.json" ] && echo "php: $(jq -r '.require // {} | keys | map(select(test("laravel|filament|symfony|guzzle"))) | join(", ")' "$R/composer.json" 2>/dev/null)"
[ -f "$R/Dockerfile" ] && echo "docker: Dockerfile"; ls "$R"/docker-compose*.y*ml "$R"/compose*.y*ml 2>/dev/null | xargs -n1 basename 2>/dev/null | sed 's/^/docker: /'
[ -f "$R/ecosystem.config.js" ] || [ -f "$R/ecosystem.config.cjs" ] && echo "pm2: ecosystem config"
[ -f "$R/prisma/schema.prisma" ] && echo "prisma models: $(grep -c '^model ' "$R/prisma/schema.prisma") · migrations: $(ls "$R/prisma/migrations" 2>/dev/null | grep -vc lock)"
S "ci / deploy"
if [ -d "$R/.github/workflows" ]; then
  for w in "$R"/.github/workflows/*.y*ml; do
    echo "[$(basename "$w")] on: $(grep -oE '^\s*(push|pull_request|schedule|workflow_dispatch|release):' "$w" | tr -d ' :' | sort -u | tr '\n' ' ')$(grep -qE 'cron:' "$w" && echo "· cron: $(grep -oE "cron:\s*['\"][^'\"]+['\"]" "$w" | head -2 | tr '\n' ' ')")$(grep -qiE 'ssh|rsync|scp|pm2|docker push|kubectl|vercel|fly ' "$w" && echo '· deploy step')"
  done
else echo "(нет .github/workflows)"; fi
[ -f "$R/.gitlab-ci.yml" ] && echo "gitlab-ci"
S "tests"
echo "test files: $(G ls-files | grep -cE '(\.test\.|\.spec\.|^tests?/|/tests?/|__tests__|_test\.py|test_.*\.py)')"
echo "e2e: $(G ls-files | grep -cE '(e2e|playwright|cypress)')"
S "schedules and integrations (heuristic, by names)"
echo "cron-like in code: $(G grep -lE 'node-cron|cron\.schedule|@Cron\(|schedule\.every|APScheduler|CronJob|setInterval\(' -- ':!node_modules' 2>/dev/null | wc -l | tr -d ' ') files"
envnames=$(cat "$R"/.env.example "$R"/.env.sample "$R"/.env.template 2>/dev/null | grep -oE '^[A-Za-z_][A-Za-z0-9_]*=' | tr -d '=' | sort -u)
echo "env keys (example files): $(echo "$envnames" | wc -l | tr -d ' ') → $(echo "$envnames" | tr '\n' ' ' | cut -c1-600)"
deps=$( { [ -f "$R/package.json" ] && jq -r '[.dependencies,.devDependencies] | add | keys | join(" ")' "$R/package.json" 2>/dev/null; cat "$R/requirements.txt" 2>/dev/null; jq -r '.require // {} | keys | join(" ")' "$R/composer.json" 2>/dev/null; } | tr 'A-Z' 'a-z')
hay="$(echo "$envnames $deps" | tr 'A-Z' 'a-z')"
for kw in wildberries wb_ ozon yandex ymarket market_ telegram tg_ bot_token 1c moysklab moysklad amocrm bitrix anthropic openai gemini claude s3 minio smtp sms whatsapp google_ sheets zabbix sentry stripe yookassa cloudpayments; do
  echo "$hay" | grep -q "$kw" && printf '%s ' "$kw"
done; echo
S "agent-readiness"
for f in CLAUDE.md AGENTS.md README.md docs/automation .claude/skills .claude/commands docs/superpowers; do [ -e "$R/$f" ] && echo "has: $f"; done
[ -d "$R/docs/automation" ] && echo "automation cards: $(ls "$R/docs/automation" 2>/dev/null | wc -l | tr -d ' ')"
printf '\n-- end --\n'
