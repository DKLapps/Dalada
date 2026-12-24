#!/usr/bin/env bash
# Возвращает базу из копии в НОВЫЙ пустой проект и сверяет число строк в каждой таблице с копией.
#
#   backup_restore.sh <папка с roles.sql, schema.sql, data.sql, cron.sql> <строка подключения>
#
# Один и тот же скрипт каждую ночь проверяет копию и возвращает базу после настоящего сбоя
# (docs/architecture-infra.md, «Как вернуть базу после сбоя»). В базу, где уже есть таблицы Dalada,
# не пишет: поверх рабочей базы копию не разворачиваем никогда.
#
# Логи публичные: при ошибке печатаем только строки ERROR без DETAIL и CONTEXT — там бывают значения.
set -euo pipefail

dump="${1:?папка с копией}"
target="${2:?строка подключения к новой базе}"
here="$(cd "$(dirname "$0")" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

run() { psql "$target" -qtAX -v ON_ERROR_STOP=1 "$@"; }

tables=$(run -c "select count(*) from pg_tables where schemaname in ('public', 'private')")
if [ "$tables" != "0" ]; then
  echo "::error::В этой базе уже есть таблицы ($tables). Копию возвращаем только в новый пустой проект."
  exit 1
fi

# Права на параметры сервера выдаёт платформа, сама их не принимает.
grep -v '^GRANT SET ON PARAMETER' "$dump/roles.sql" > "$work/roles.sql"

psql --single-transaction --variable ON_ERROR_STOP=1 --quiet \
  --file "$work/roles.sql" --file "$dump/schema.sql" \
  --command 'SET session_replication_role = replica' --file "$dump/data.sql" \
  --dbname "$target" > "$work/restore.log" 2>&1 \
  || { grep -o 'ERROR: .*' "$work/restore.log" | cut -c1-160 | head -3; echo "::error::Копия не восстанавливается"; exit 1; }
run -f "$dump/cron.sql" > /dev/null

python3 "$here/backup_check.py" counts "$dump/data.sql" | LC_ALL=C sort > "$work/dump.txt"
python3 "$here/backup_check.py" sql "$dump/data.sql" > "$work/counts.sql"
run -f "$work/counts.sql" | LC_ALL=C sort > "$work/restored.txt"
if ! cmp -s "$work/dump.txt" "$work/restored.txt"; then
  echo "::error::После восстановления число строк не совпадает с копией в таблицах:"
  diff "$work/dump.txt" "$work/restored.txt" | grep '^[<>]' | cut -d'|' -f1 | sort -u || true
  exit 1
fi
echo "Восстановление: таблиц — $(wc -l < "$work/dump.txt"), число строк в каждой совпадает с копией"

# Рабочая база: в копии есть каждая её таблица. Строки сверяем тоже, но люди пользуются приложением и
# ночью, поэтому разница — предупреждение, а не ошибка.
[ -f "$dump/live.txt" ] || exit 0
LC_ALL=C sort "$dump/live.txt" > "$work/live.txt"
missing=$(LC_ALL=C comm -23 <(cut -d'|' -f1 "$work/live.txt" | LC_ALL=C sort) <(cut -d'|' -f1 "$work/dump.txt" | LC_ALL=C sort))
if [ -n "$missing" ]; then
  echo "::error::Этих таблиц рабочей базы нет в копии:"; echo "$missing"
  exit 1
fi
changed=$(LC_ALL=C comm -23 "$work/live.txt" "$work/restored.txt" | cut -d'|' -f1)
total=$(wc -l < "$work/live.txt")
if [ -z "$changed" ]; then
  echo "Рабочая база: число строк совпадает во всех таблицах ($total)"
else
  echo "Рабочая база: число строк совпадает в $((total - $(wc -l <<<"$changed"))) таблицах из $total; пока шла копия, менялись:"
  echo "$changed"
fi
