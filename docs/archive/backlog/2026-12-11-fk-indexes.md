---
status: done
type: chore
priority: 2
size: s
created: 2026-12-11
updated: 2026-12-11
branch: claude/fk-indexes
pr: 93
---
# Индексы для внешних ключей

Зачем: Supabase advisor (lint `unindexed_foreign_keys`) нашёл 17 внешних ключей без индекса.
Удаление профиля, места, вида рыбы или поста проверяет такие ссылки полным проходом по таблице.

Готово, когда:
- У всех 17 ключей есть индекс (миграция `20270119100000_fk_indexes.sql`).
- Тест pgTAP `78_fk_indexes.test.sql` проверяет, что у каждого внешнего ключа в `public` и
  `private` есть индекс; CI зелёный.
- После выкатки advisor не показывает `unindexed_foreign_keys`.

Заметки: 15 неиспользуемых индексов (lint `unused_index`) оставлены: проект молодой, нагрузка мала.
