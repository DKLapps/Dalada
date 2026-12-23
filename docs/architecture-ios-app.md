# Приложение iOS

Как устроен код в `ios/`. Экраны по вкладкам — `docs/domains/`, интерфейс и DesignKit —
[domains/design.md](domains/design.md), спецификации — [вехи беты](archive/plans/beta-milestones.md), план до реализации —
[в архиве](archive/plans/2026-09-29-architecture-ios-app.md).

## Основа

| | |
|---|---|
| Платформа | Только iPhone, iOS 26 и новее, портрет; собирается на Xcode 27 ([testflight.md](testflight.md#xcode)) |
| Язык и UI | Swift 6 (режим языка 6), SwiftUI; UIKit — в обёртке карты и системных делегатах |
| Проект | XcodeGen: `ios/project.yml`, `.xcodeproj` не в git |
| Зависимости | DesignKit (точная версия), MapLibre Native, supabase-swift, GRDB — `ios/Packages/DaladaKit/Package.swift` |

Других сторонних библиотек нет: фото грузит свой `PhotoCache`, Google — OAuth через Supabase, сбои —
MetricKit (`DiagnosticsReporter`).

## Таргеты и модули

- `ios/Dalada` — приложение: `DaladaApp.swift`, `Info.plist`, строки `Localizable.xcstrings`, иконка.
- `ios/DaladaWidgets` — расширение с Live Activity поездки.
- `ios/DaladaScreenshots` — UI-тест, который снимает экраны для App Store.
- `ios/Packages/DaladaKit` — весь код, восемь модулей. Зависимости идут только вниз:

| Модуль | Что внутри | От чего зависит |
|--------|------------|-----------------|
| `AppFeature` | Экраны, навигация, сторы, запись поездки, пуши | Все модули ниже |
| `TripLiveActivity` | Вид Live Activity, общий с расширением | DesignKit |
| `DaladaUI` | Только `PlaceholderScreen` | `DaladaCore`, DesignKit |
| `MapEngine` | `DaladaMapView` (обёртка MapLibre), слои, значки, офлайн-районы | `DaladaCore`, MapLibre, DesignKit |
| `Sync` | `SyncEngine`: отправка очереди с повторами | `DaladaCore`, `Persistence` |
| `Persistence` | SQLite: очередь, кэш, запись поездки, свои списки | `DaladaCore`, GRDB |
| `Backend` | `BackendClient` и файл `…API.swift` на область | `DaladaCore`, Supabase |
| `DaladaCore` | Типы, разбор ответов, расчёты (трек, правила, серии); без UI и зависимостей | — |

`AppFeature` не импортирует Supabase, GRDB и MapLibre: только через `BackendClient`, сторы `Persistence`
и `DaladaMapView`.

## Запуск, навигация, состояние

- `DaladaApp` → `AppBootstrap.configure()` (тема DesignKit, шрифты, кэш карты, MetricKit) →
  `AppEnvironment.live()` (настройки, `BackendClient`, база) → `RootView`.
- Пять вкладок: Главная, Карта, Места, Лайфхаки, Профиль (`AppTab` в `AppRouter.swift`), у каждой свой
  `NavigationStack`. Идущая поездка — мини-плеер над таб-баром.
- **Сторы** — `@MainActor @Observable`, один экземпляр на приложение, создаёт `RootView`, экраны берут из
  `.environment`: `SessionStore`, `PlacesStore`, `RulesStore`, `ListsStore`, `ArticlesStore`, `SpeciesStore`,
  `ReactionStore`, `AvatarStore`, `SyncEngine`, `TripRecorder`, `LiveShareController`. Отдельных ViewModel у
  экранов обычно нет: экран сам грузит данные в `@State` (исключение — `MapScreenModel`).
- **Ссылки** `dalada://…` (приглашения, пуши, подборки) и ссылки сайта разбирают типы `…Link` в `DaladaCore`,
  открывает `RootView.onOpenURL`.
- **Адрес и ключ сервера** — в сборке: `Config/Secrets.xcconfig` → `Info.plist` → `AppConfig`. Удалённой
  конфигурации нет, поэтому переезд сервера требует новой сборки.

## Данные и офлайн

Экран показывает ответ сервера и сохраняет его в кэш; без сети — последнюю сохранённую копию. База —
`Application Support/Dalada/dalada.sqlite`, схема и миграции — `Persistence/LocalDatabase.swift` (миграции
только добавляются).

| Что | Где | Как работает |
|-----|-----|--------------|
| Кэш ответов | `cache_entry`, `CacheStore`, `CacheKey` | JSON по ключу; личное — под `user/<id>/`, стирается при выходе |
| Очередь отправки | `outbox_checkin`, `outbox_photo`, `outbox_trip`, `OutboxStore` | Отчёты с уловами и фото, законченные поездки |
| Запись поездки | `active_trip`, `track_point`, `TripStore` | Каждая точка сразу на диск |
| Экипировка и чеклисты | `own_record`, `own_sync_cursor`, `OwnRecordStore`, `ListsStore` | Полностью офлайн и без аккаунта; синхронизация «последняя правка побеждает» |

- **Очередь** (`SyncEngine`): сначала поездки, потом отчёты. Пробует сразу, при появлении сети, при
  возврате в приложение, по таймеру и в фоне (`BackgroundSync`, `BGAppRefreshTask`). Пауза растёт с 15 с
  до 15 мин, после 8 временных ошибок или отказа сервера запись ждёт человека: «Повторить» или «Удалить».
  Остальное (место, отзыв, комментарий, реакция) без сети не сохраняется.
- **Правила, нацпарки, справочник рыб, статьи и шаблоны** скачиваются целиком и доступны без сети.
  Сегодняшний запрет считает `DaladaCore/Rules.swift` по времени Алматы.
- **Фото** уменьшает и чистит от EXIF `PhotoCompressor`; чужие и свои показывает `RemotePhoto` по
  подписанной ссылке, `PhotoCache` держит их в памяти, ключ — путь в хранилище.

## Запись поездки

`TripRecorder`: `CLLocationUpdate.liveUpdates` (поход — `.fitness`, остальное — `.otherNavigation`),
`CLServiceSession` и `CLBackgroundActivitySession` — хватает разрешения «При использовании». `TrackFilter`
отбрасывает точки хуже 50 м и скачки быстрее 70 м/с, `AutoPauseDetector` ставит автопаузу. После
выгрузки приложения `restore()` продолжает запись. Live Activity обновляется не чаще раза в 15 с.

Следование по маршруту — `RouteFollower` (`DaladaCore`) и `RouteFollowViews`; маршрут до места открывает
навигатор (`Navigators.swift`).

## Карта

`DaladaMapView` получает готовые значения (`MapPlace`, `MapRuleArea`, треки, фото) и рисует слои; цвета —
`MapColors.swift`, значки — `MapPlaceIcons.swift`. Места грузятся по видимой области через 0,3 с после
движения. «Карты без сети» — `OfflineMaps`, список районов — `DaladaCore/MapRegions.swift`; просмотренное
держит `MapCache` (300 МБ). Тайлы и стили — [map/README.md](../map/README.md).

## Локализация

Строки приложения и пакета — в одном каталоге `ios/Dalada/Localizable.xcstrings` (RU, KK, EN), ключи
смысловые; ключи, которые ждут компоненты DesignKit, — `docs/localization-keys.md` в DesignKit. Язык
интерфейса человек меняет в Настройках iOS. Контент редакции приходит на трёх языках сразу, выбирает
приложение.

## Тесты

Swift Testing в `ios/Packages/DaladaKit/Tests`: `DaladaCoreTests`, `PersistenceTests`, `SyncTests`,
`MapEngineTests`. Экраны тестами не покрыты: их проверяют сборка в CI и TestFlight. Что можно собрать на
Linux и как собирает CI — `CLAUDE.md`, «Проверки».
