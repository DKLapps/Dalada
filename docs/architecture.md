# Архитектура и стек

Обзор: из чего состоит Dalada и где это лежит. План до реализации —
[в архиве](archive/plans/2026-09-29-architecture.md), принятые решения —
[product-brief.md](product-brief.md#принятые-решения) и [decisions/](decisions/).

| Документ | О чём |
|----------|-------|
| [architecture-ios-app.md](architecture-ios-app.md) | Приложение: модули, состояние, данные и офлайн, запись поездки, тесты |
| [architecture-backend.md](architecture-backend.md) | Сервер: таблицы, приватность в базе, RPC, вход, фоновые задачи, пуши, медиа |
| [architecture-maps-geo.md](architecture-maps-geo.md) | Подложка карты, слои, «Карты без сети», границы зон, навигаторы |
| [architecture-infra.md](architecture-infra.md) | Где что размещено, лимиты, CI/CD, бэкапы, переезд в РК |

## Что определяет архитектуру

1. **Один разработчик и нулевой бюджет.** Своего сервера нет: Supabase, Cloudflare R2, GitHub Pages и
   Actions на бесплатных планах.
2. **Приватность мест — внутри базы.** Чужие данные отдают только функции, которые проверяют видимость и
   огрубляют координаты.
3. **Офлайн в поле.** Экраны показывают сохранённую копию, отчёты и поездки уходят из очереди, когда
   появится сеть.
4. **Логика — в SQL, а не в приложении.** Старые сборки живут долго, а Android будет позже.
5. **Без слежки.** Ни SDK аналитики, ни рекламы: метрики считает база по своим данным.

## Схема

```mermaid
flowchart LR
  subgraph Device["iPhone"]
    App["Dalada<br/>SwiftUI + DesignKit + MapLibre"]
    DB[("SQLite (GRDB)<br/>кэш, очередь, запись поездки")]
    App --- DB
  end
  subgraph SB["Supabase Cloud Free, Франкфурт"]
    Auth["Auth: Apple, Google"]
    REST["PostgREST: таблицы + RPC"]
    PG[("Postgres + PostGIS")]
    ST[("Storage: media")]
    Cron["pg_cron"] --> Push["Edge Function push"]
    REST --> PG
    Cron --> PG
  end
  R2[("Cloudflare R2:<br/>тайлы, стили, фото редакции")]
  Site["GitHub Pages: сайт"]
  App --> Auth
  App --> REST
  App --> ST
  App --> R2
  App --> Meteo["Open-Meteo: погода"]
  Push --> APNs["APNs"]
  Site --> REST
  Site --> R2
```

## Где что в репозитории

| Папка | Что там |
|-------|---------|
| `ios/` | Приложение: `project.yml` (XcodeGen), `Dalada/`, `DaladaWidgets/`, `DaladaScreenshots/`, весь код — `Packages/DaladaKit` |
| `supabase/` | `migrations/` — схема и контент, `functions/push`, `tests/database/` (pgTAP), `data/` — исходники мест, правил, границ и статей (у каждой папки README) |
| `map/` | Сборка тайлов, рельефа и стиля ([map/README.md](../map/README.md)) |
| `appstore/` | Тексты, скриншоты, события и скрипты App Store Connect и TestFlight |
| `docs/public/` | Сайт; страницы мест, статей и запретов собирает `.github/scripts/build_site.py` |
| `.github/workflows/` | CI, выпуск, карта, сайт, бэкапы: [что когда запускается](architecture-infra.md#cicd) |

## Чего нет

Своего домена и универсальных ссылок ([решение](decisions/2026-10-09-no-domain-yet.md)), удалённой
конфигурации, админки ([задача](backlog/2026-11-26-admin-panel.md)), подтверждения телефона
([решение](decisions/2026-10-09-phone-verification-postponed.md)), своего сервера маршрутов. Переезд данных в
РК — [задача](backlog/2026-11-26-data-in-kazakhstan.md), порядок —
[architecture-infra.md](architecture-infra.md#переезд-в-казахстан).
