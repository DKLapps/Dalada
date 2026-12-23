# Бэкенд на Supabase

Как устроен сервер. Точная схема — миграции `supabase/migrations/` (в начале каждой написано, что она
делает и зачем), спецификации функций — [вехи беты](archive/plans/beta-milestones.md), план до
реализации — [в архиве](archive/plans/2026-09-29-architecture-backend.md). Правила для таблиц и
функций — `CLAUDE.md`, «База данных: правила»; как менять схему — навык `supabase-migration`
(`.claude/skills/`).

## Из чего состоит

Своего сервера нет: логика — в SQL, из приложения — обычные запросы к Supabase.

| Часть | Что делает |
|-------|------------|
| Postgres + PostGIS, `pg_trgm`, `unaccent` | Данные, геозапросы, бизнес-правила (функции и триггеры) |
| PostgREST | API: свои строки — таблицы, чужое и сложное — RPC |
| Auth | Apple, Google; почта и пароль — только аккаунты, которые завела редакция |
| Storage | Закрытый бакет `media`: фото отчётов и отзывов, фото профиля |
| Edge Function `push` (`supabase/functions/push`) | Единственная функция: отправка в APNs |
| `pg_cron`, `pg_net` | Расписания и вызов `push` |

Realtime и очереди pgmq не используются. Где что размещено, лимиты и бэкапы —
[architecture-infra.md](architecture-infra.md).

## Схемы и таблицы

- `public` — API: таблицы с RLS и RPC.
- `private` — закрыта от клиента: проверки, лимиты, триггеры, очередь пушей, метрики, модерация.
- `rls` — функции для политик `storage.objects`: политики выполняются от имени клиента, а `private`
  для него закрыта.

| Группа | Таблицы |
|--------|---------|
| Люди | `profiles`, `friend_requests`, `friendships`, `close_friends`, `blocks`, `friend_suggestion_dismissals`, `devices` |
| Места | `places`, `saved_places`, `place_suggestions`, `place_collections`, `place_collection_items`, `place_editorial_photos` |
| Отчёты и поездки | `checkins`, `catches`, `media`, `trips`, `trip_participants`, `trip_invite_links`, `privacy_zones`, `live_shares`, `live_share_viewers` |
| Сообщество | `reviews`, `threads`, `thread_posts`, `thread_subscriptions`, `comments`, `reactions`, `reports` |
| Списки | `gear_items`, `checklists`, `shared_packings`, `shared_packing_members`, `shared_packing_items` |
| Контент для всех | `articles`, `checklist_templates`, `fish_species`, `achievements`, `rule_zones`, `regulations`, `map_areas`, `mrp_values` |
| Служебные (`private`) | `push_outbox`, `banned_patterns`, `diagnostics`, `diagnostics_quota`, `review_revisions`, `suggestion_reviews`, `place_steward_notified` |

- Видимость (`public.visibility`): `public`, `friends`, `close_friends`, `private`.
- «Сведения» места (рыба, подъезд, удобства) — `places.attributes`, проверяет
  `private.place_attributes_valid`. Трек — `trips.track` (`LineStringZM`: высота и время в точках).
- Места, фото, статьи, правила и границы редакции попадают в базу миграциями из `supabase/data/`
  (у каждой папки свой README).

## Приватность в базе

Самое важное: ошибка здесь раскрывает чужие секретные места.

1. **Таблицы отдают только свои строки.** PostgREST не умеет прятать колонки для разных зрителей,
   поэтому чужие строки из таблиц с координатами не отдаются никогда. Контент редакции читают все.
2. **Чужое — через RPC** `SECURITY DEFINER`. Видимость решает одна функция
   `private.can_view(viewer, owner, vis)`: автор, блокировки, друзья, «близкие»; у поездок —
   `private.can_view_trip`. Гость (роль `anon`) вызывает часть тех же RPC и видит публичное.
3. **Приблизительное место** чужим показывают точкой `places.approx_center` с радиусом 1 км. Смещение
   случайное, но выбирается один раз при записи: новое на каждый запрос можно было бы усреднить.
4. **Чужой трек** обрезает `private.visible_track`: 200–500 м у старта и финиша, зоны приватности
   автора и 1500 м вокруг мест, которые зритель не видит точно.
5. **Поля, которые клиент не задаёт**, закрыты правами на колонки, их ставят триггеры `…_before_write`:
   отчёт подтверждён (`verified`), если телефон был в 500 м от места, а визит при отправке не старше
   72 часов; первые публичные места автора — `status = 'pending'`, после трёх опубликованных — сразу `published`.
6. **Отчёт и улов не видимее места**, в котором они сделаны.
7. **Проверка — pgTAP** в `supabase/tests/database/`: зритель (автор, друг, близкий, чужой,
   заблокированный, гость) × объект × видимость. Образец — `01_visibility.test.sql`.

## API: таблицы и RPC

- Приложение зовёт сервер только из `ios/Packages/DaladaKit/Sources/Backend/` (файл на область), сайт —
  ключом гостя: RPC `web_*` и публичные таблицы (`docs/public/s/share.js`, `.github/scripts/`).
- **Id создаёт клиент**, поэтому повтор из офлайн-очереди не создаёт дублей. Удаление — `deleted_at`.
- **Экипировка и чеклисты** синхронизируются сами: побеждает последняя правка (`updated_at` с телефона),
  изменения забирают по `synced_at` сервера.
- **Ошибки:** `28000` — нужен вход, `42501` — нет прав, `P0002` — не найдено или не видно, `22023` —
  неверные данные, `54000` — превышен предел; свои — `DL001` отзыв без отчёта, `DL002` место не
  публичное, `DL003` слишком часто, `DL004` слишком много, `DL005` грубые слова. Что из них
  повторять, решает `Backend/OutboxSending+Backend.swift`.
- **Старые сборки живут долго:** в App Store обновляются не все, поэтому изменение RPC или таблицы
  должно работать и с прежним приложением.

## Авторизация

- **Apple** — нативно, `signInWithIdToken`; **Google** — OAuth через Supabase, без Google SDK, возврат
  на `dalada://auth-callback`.
- **Почта и пароль** — для аккаунта проверки Apple: его создаёт `private.create_review_account`
  ([testflight.md](testflight.md#демо-аккаунт-для-проверки-apple)). Другую регистрацию по почте не
  пускает триггер `private.auth_users_email_guard`.
- Профиль создаёт триггер при регистрации; согласие с условиями (`accept_terms`) и username — после входа.
- Подтверждения телефона нет ([решение](decisions/2026-10-09-phone-verification-postponed.md)).

### Удаление аккаунта

Сразу и без восстановления. Приложение (`Backend/AccountAPI.swift`) удаляет свои файлы из бакета
`media`, затем вызывает RPC `delete_my_account` (миграция `20261009100000_delete_account.sql`): она
удаляет пользователя из `auth.users`, а профиль и всё его содержимое, публичные места и отзывы тоже,
уходят каскадом. Остаются жалобы других людей, без ссылки на аккаунт. То же обещает политика
конфиденциальности; копии в бэкапах живут не дольше 30 дней. Тест — `16_delete_account.test.sql`.

## Фоновые задачи

| Задача `pg_cron` | Когда (UTC) | Что делает |
|------------------|-------------|------------|
| `push-worker` | каждую минуту | `private.push_kick`: если очередь не пуста, вызывает `push` |
| `ban-notifications` | 03:00 | Пуши накануне начала и после конца запрета у своих и сохранённых мест |
| `streak-reminders` | суббота, 05:00 | Напоминание о серии недель |
| `live-shares-cleanup` | каждый час | Удаляет закончившиеся трансляции геопозиции |
| `diagnostics-cleanup` | 03:37 | Чистит старые отчёты о сбоях |

## Уведомления

Триггеры кладут задания в `private.push_outbox` (`private.push_enqueue`: настройки человека, блокировки,
тихие часы) → `push-worker` → функция `push` забирает пачку (`push_claim`), отправляет в APNs и отчитывается
(`push_finish`; до 5 попыток, мёртвые токены удаляются). Тексты на языке устройства —
`supabase/functions/push/message.ts`. Секреты функции перечислены в начале `index.ts`, адрес и секрет
вызова — в Vault (`push_function_url`, `push_worker_secret`). Проверка — workflow **Push check**.

## Медиа

Серверного ресайза на бесплатном плане нет, варианты делает приложение: до 1600 px и превью 400 px, без
EXIF. Файлы — `<owner_id>/<media_id>.jpg` и `…_thumb.jpg`; загрузка напрямую в бакет, политика пускает
только в свою папку, чтение решает `rls.can_read_media_object`. Пути отдают RPC, подписанную ссылку просит
приложение. Фото мест редакции лежат не здесь, а на R2
([places/README.md](../supabase/data/places/README.md)).

## Правила (регламенты)

`rule_zones` — границы, `regulations` — запреты, промысловая мера и справки: зоны, сроки месяцем и днём
(повторяются каждый год), тексты на трёх языках, пункт приказа, ссылка и дата сверки. Приложение
скачивает всё целиком и считает «что действует сегодня» само; для сервера — `regulations_at` и
`private.rule_period`. Новый приказ — миграция, сборка приложения не нужна. Источники и границы —
[rules/README.md](../supabase/data/rules/README.md).

## Лента, поиск, популярность

- **Лента** — RPC `home_feed`: собирается при запросе из поездок, отчётов, мест, отзывов и обсуждений с
  проверкой видимости; отдельной таблицы событий нет.
- **Поиск мест** — `places_search` (без учёта регистра и диакритики), подборки — `places_discover` и
  `place_collection`; популярность считает `private.place_popularity` за 30 дней.
- **Значки, серии, уровни, смотрители** считаются из данных (`private.achievement_progress`,
  `user_streak`, `contribution`, `place_steward_id`), очки нигде не хранятся.

## Модерация и метрики

- Фильтр грубых слов (`private.has_banned_words`, шаблоны — `private.banned_patterns`) и лимиты частоты —
  в триггерах и RPC.
- Очереди для Supabase Studio: `private.moderation_queue` (жалобы) и `private.place_suggestion_queue`
  (правки мест); скрыть контент — `deleted_at`. Правки мест разбирают и участники уровня «Эксперт»
  (`suggestion_review_queue`). Своей админки нет ([задача](backlog/2026-11-26-admin-panel.md)).
- Метрики без слежки — `private.metrics_*` ([M17](archive/plans/M17-metrics.md)); сбои приложения —
  `private.diagnostics`.
