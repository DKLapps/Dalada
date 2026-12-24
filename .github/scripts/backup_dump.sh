#!/usr/bin/env bash
# Снимает копию базы: роли, схема, данные, расписание pg_cron и число строк в рабочих таблицах.
#
#   backup_dump.sh <папка>
#
# Запускать в папке, связанной с проектом (supabase link). Пароль базы не нужен: по токену
# SUPABASE_ACCESS_TOKEN CLI сам заводит временную роль cli_login_postgres, она живёт несколько минут.
# Базу только читает. BACKUP_LOCAL_URL — вместо облака взять локальную базу (проба на своей машине).
#
# Логи публичные: печатаем только имена файлов и размеры.
set -euo pipefail

out="${1:?папка для копии}"
mkdir -p "$out"

sql() {
  if [ -n "${BACKUP_LOCAL_URL:-}" ]; then
    psql "$BACKUP_LOCAL_URL" -qtAX -v ON_ERROR_STOP=1 -c "$1"
    return
  fi
  # Ответ с ошибкой — объект, а не массив строк: jq на нём падает, и ночь заканчивается ошибкой.
  curl -sS --fail -X POST "https://api.supabase.com/v1/projects/$SUPABASE_PROJECT_REF/database/query" \
    -H "Authorization: Bearer $SUPABASE_ACCESS_TOKEN" -H "Content-Type: application/json" \
    -d "$(jq -n --arg q "$1" '{query: $q}')" | jq -r '.[].line'
}

dump() {
  local file="$1"; shift
  if [ -n "${BACKUP_LOCAL_URL:-}" ]; then set -- --db-url "$BACKUP_LOCAL_URL" "$@"; else set -- --linked "$@"; fi
  supabase db dump "$@" -f "$out/$file" > /dev/null 2> "$out/dump.err" \
    || { echo "::error::Не снялась часть копии $file: $(grep -oiE 'error: .*' "$out/dump.err" | cut -c1-160 | head -1)"; exit 1; }
  rm -f "$out/dump.err"
}

# Число строк в рабочей базе до дампа: так видно, что в дамп попали все таблицы и все строки.
sql "select format('\"%s\".\"%s\"|%s', schemaname, relname, (xpath('/row/n/text()',
       query_to_xml(format('select count(*) as n from %I.%I', schemaname, relname), false, true, '')))[1]) as line
     from pg_stat_user_tables
     where schemaname in ('public', 'private') or (schemaname, relname) in (('auth', 'users'), ('auth', 'identities'), ('storage', 'objects'))
     order by 1" > "$out/live.txt"
[ -s "$out/live.txt" ] || { echo "::error::Рабочая база не отдала список таблиц"; exit 1; }

dump roles.sql --role-only
dump schema.sql
# Векторные таблицы Storage не нужны (мы их не используем), а в новый проект postgres в них писать не
# может — с ними восстановление падает. Так же их исключает инструкция Supabase.
dump data.sql --use-copy --data-only -x storage.buckets_vectors -x storage.vector_indexes
# Расписание pg_cron лежит в схеме расширения и в дамп не попадает.
sql "select format('select cron.schedule(%L, %L, %L);', jobname, schedule, command) as line from cron.job order by jobname" > "$out/cron.sql"

du -h "$out"/* | sed "s|$out/||"
