---
status: ready
type: chore
priority: 3
size: s
created: 2026-11-26
updated: 2026-12-30
---
# Старые пути документов в комментариях кода и в миграциях

Зачем: при переезде документов на стандарт (2026-11-26) три файла не тронуты, потому что их
изменение в `main` само запускает отправку текстов в App Store Connect или деплой функций:
`appstore/listing.py`, `.github/workflows/appstore-listing.yml`, `.github/workflows/functions.yml`.
В их комментариях остались пути вида `docs/05-release/…` и `docs/04-beta/…`. В `appstore/release.py` комментарии
ссылаются на «docs/release.md, R3» и «решение 2»: этап R3 теперь в `docs/archive/release-history.md`, решение — в
`docs/decisions/2026-10-09-kazakhstan-only.md`.

Готово, когда:
- пути в комментариях и в тексте ошибок этих файлов заменены на новые (`docs/release.md`, `docs/promotion.md`,
  `docs/testflight.md`, `docs/archive/plans/M6-beta-readiness.md`).

Можно делать сейчас: 1.0.4 в App Store, правка `listing.py` в `main` ничего на странице не изменит,
`functions.yml` заново выложит ту же функцию. Пути в файлах прежние (проверено 2026-12-30).

Заметки: применённые миграции SQL (`supabase/migrations/`) не правятся по правилу репозитория; их
комментарии со старыми путями остаются как есть. Соответствие старых путей новым — в описании PR #85.
