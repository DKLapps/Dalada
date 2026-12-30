# Дизайн: DesignKit в Dalada

Из чего собирать экраны и что в Dalada своё. Общие правила DesignKit — блок `designkit:agents` в `CLAUDE.md`;
компоненты с параметрами — `docs/components.md` и `docs/design-system.md` в
[DesignKit](https://github.com/DKLapps/DesignKit), вживую — приложение Gallery в TestFlight. Здесь — только
то, чего там нет.

## Тема

Ставится до первого экрана: `AppBootstrap.configure()` (`AppFeature/AppEnvironment.swift`) для приложения,
`WidgetBootstrap` (`TripLiveActivity`) для расширения.

- **Акцент** — зелёный из `AccentColor`: `#2E8B57`, в тёмной теме `#3CB371`.
- **Поверхности** — серая заливка, а не Liquid Glass: `surface = .fill` ([решение](../decisions/2026-11-23-grey-surfaces.md): меньше
  стекла). Стеклом остаются кнопки, таб-бар, меню «+» на карте и поле сообщения, панель записи поверх карты —
  материал. Страница под карточками — белая (`AppColors.Background.page`), иначе серое сольётся.
- **Серое внутри карточки** — `AppColors.Background.container` / `.containerStrong`; где нужен `Color`, —
  `surface.container` из `@Environment(\.surfaceStyle)`. `AppColors.bgCard` и `bgMuted` на серой карточке
  пропадают.
- **Второстепенный текст** — темнее системного серого в светлой теме: `secondaryText = .readable`
  ([решение](../decisions/2026-12-30-readable-grey.md)). Live Activity пишет системным `.secondary`.
- **Иконки** — Phosphor ([решение](../decisions/2026-12-09-phosphor-icons.md)): `symbols = .phosphor`. Имена в
  коде и данных — Apple-овские (`"fish"`, `place.type.systemImage`), рисуются через `symbol:`; у имени без
  пары остаётся символ Apple. Каталог `DesignKitPhosphor` подключён к `AppFeature` и `TripLiveActivity`; без
  него иконки молча становятся Apple, поэтому CI iOS ищет его в приложении и в расширении.

## Что чем рисуем

| Нужно | Как в Dalada |
|---|---|
| Строка своего предмета (поездка, место, статья, снаряжение) | `ItemRow`: значок в кружке (`.symbol`) или сверху (`.glyph`), факты — `MetaLine` через «·» («12 окт. · 14,2 км · 3 ч»), ярлыки со значками — `separator: .space`. Факты под заголовком в других местах — тоже `MetaLine` |
| Карточка; подпись и значение | `cardStyle`; `UniversalRow(config: .info, accessory: .info(…))`, стрелка — `DisclosureChevron` |
| Очередь отправки | `PendingItemCard` («ждёт отправки», «Повторить», «Удалить»), содержимое — слотом; свой вопрос перед удалением поездки — `discardConfirmation:` |
| Оценки и числа | `Rating` / `RatingPicker`, `RatingSummary` (полоски по звёздам), `StatTile`, `StatsStrip`, `StreakCard`, `Badge` |
| Выбор чипами | `ChipPicker`: `allTitle:` — чип «Все», `inset: AppSpacing.lg` — внутри карточки формы; отметка у строки — `SelectionIndicator` |
| Низ списка, который грузится страницами | `LoadMoreFooter(state:onLoad:)`; просить раньше конца — `.onReachEnd(of:in:threshold:)` |
| Поиск | `.searchable` и `.dsSearchSuggestions`; недавние запросы экран хранит в `@AppStorage` под своим ключом (`places.recentSearches`, `friends.recentSearches`) |
| Заголовок раздела | `SectionHeader` без значка |
| Люди и сообщество | `Avatar`, `PersonRow` (`style: .card` — шапка профиля), `ThreadCard`, `ReviewCard`, `ReactionButton`, `MessageComposer`. Ответы и комментарии — `CommentRow`, а не `MessageBubble` и `ConversationDivider`: те для переписки двоих, а её в Dalada нет |
| Достижения | `AchievementMedal`, `AchievementTile`, `AchievementProgressRow`; сборы — `ChecklistRow`, `ChecklistSummaryRow` |
| Фото | `PhotoTile`, `PhotoStrip`, `PhotoGrid`, `PhotoCarousel`, `PhotoViewer`; по ссылке — `RemotePhoto`, грузит `PhotoCache` через `DesignKitPhotoLoader`. На весь экран фото открывается из своей клетки: `.zoomTile(id:in:cornerRadius:)` на превью, `.zoomDestination(id:in:)` на просмотре |
| Контент | `ThumbnailCard` / `ThumbnailRow`, `ArticleBody`, `ExpandableText`, `ActivityTimeline`, `MonthCalendar` |
| Картинки для Stories | `ShareCardSheet` / `ShareCardFrame` со стилем `ShareCard.Style.dalada` |
| Мини-плеер записи, районы карты, вопрос перед системным запросом | `LiveSessionBar`, `DownloadRow`, `PromptSheet` |
| Знакомство, меню «+» на карте | `OnboardingPager` / `OnboardingPage`, `GlassActionMenu` |
| Когда было, сколько идёт | `RelativeTime(date)` («5 мин назад» обновляется само, давнее — датой; текстом — `Formatting.relativeTime`), `RelativeTime(start, style: .clock)` |
| Пояснение к показателю | `Text(подпись).infoTip(текст, title: подпись)` после подписи, как у давления в погоде места. В `StreakCard` и `RatingSummary` места для ⓘ нет |
| Выбор из длинного списка с «Создать» | `SearchablePicker` (экипировка в чеклист, `GearPickerView`: «Создать» кладёт предмет в «Прочее»); тип места — меню, их девять |
| Цвета на карте | `AppColors.Palette`: одинаковы в обеих темах, белый символ на них читается; что какого цвета — `MapEngine/MapColors.swift`. Зоны запретов — `AppColors.Status`. Системных цветов на карте нет |
| Цвет статуса | Текстом — `AppColors.Status.negativeText` / `.warningText` / `.positiveText` (ошибки, «пауза», «сошли с маршрута», «на проверке», «проверено»); без `Text` — только заливки, полосы, графики и зоны. `Badge`, `RecommendationBox` и `InlineStatusText` делают текст читаемым сами |
| Действие не удалось | `.failureBanner(detail: $errorText)` (`OutcomeBanner.swift`, поверх `messageBanner`): «Не получилось» и причина; что именно не удалось — `.failureBanner("live.failed", detail: $errorText)`, готовое сообщение — `.failureBanner(message:)`. Ошибка входа — одна на приложение, в `RootView`. Системный `.alert` — только когда человек должен что-то решить («Войдите, чтобы…») |
| Большой момент (новый личный рекорд) | `MomentPresenter.shared.present` с `MomentOverlay` поверх приложения |
| Графики | `CalendarHeatmap` и `BarChart` — сезон в «Моих поездках», `ElevationProfile` — высота своей поездки (`TripInsightViews.swift`) |
| Итог действия для VoiceOver | `AccessibilityAnnouncer.announce(String(localized: "common.saved"))` |

## Формы

`EditSheetContainer(wrapInForm: false)` (✕ и ✓ в панели, `isSaving:` — индикатор вместо ✓, `saveTitle:` — имя ✓
для VoiceOver) поверх `ScrollView` с карточками `FormSection`.

- Строки — `FormTextField(style: .row / .rowMultiline)` и `UniversalRow` с аксессуаром: `.menu`, `.picker`
  (длинный список с поиском), `.stepper`, `.date`, `.slider`, `.toggle`, `.action`, `.checkmark`;
  удаление — `role: .destructive`.
- `Divider()` между строками не ставим, их рисует секция. Чипы с `inset:` и ленты фото с `.fullWidthRow()` идут
  под край карточки.
- Строка для `PhotosPicker` — `UniversalRow` без аксессуара с `.contentShape(Rectangle())`.
- Изменённую форму смахивание вниз не закрывает, только ✕, без вопросов: `hasChanges:` с `FormBaseline`. Туда же —
  «сохраняется» и «фото сжимаются», а не вторым `.interactiveDismissDisabled`. Что приложение подставило само
  (точка телефона, погода, название сборов), вводом не считается.
- Ошибка — `InlineStatusText`; у поля с пределом в модели — `limit:` («980/1000» с 80 %).
- Форма с вводом передаёт `hasChanges:`, чтобы случайное смахивание её не закрыло (правило 9 блока
  `designkit:agents`); сделано ещё не везде —
  [задача](../backlog/2026-12-30-forms-hold-changes.md).

## Экраны и списки

Один вид: белая страница, `ScrollView` из карточек и секций. `List` не используем, кроме лент карточек.

- **Свои вещи** (экипировка, чеклисты, зоны) — `CardList(layout: .section)`: тап открывает, долгое нажатие —
  «Изменить» и «Удалить» (`common.edit`, `common.delete`, удаление с подтверждением), в панели
  `.cardListToolbar` — выбор нескольких (`common.deleteSelectedConfirm`), свой порядок и «+». Смахиваний нет.
  Порядок хранит `sort_order` у `gear_items` и `checklists` (`ListsStore.moveGear`, `moveOwnLists`).
- **Сворачиваемая часть** — `ExpandableSection` или `FormSection(header:isExpanded:)`, не `DisclosureGroup`: тот
  обрезает карточки.
- **Строки секции** стоят вплотную, каждая отступает сама: строки DesignKit — да (`ItemRow` 12 pt,
  `ChecklistRow` 8 pt; в стопке со своими промежутками — `verticalPadding: 0`), своя —
  `.padding(.vertical, AppSpacing.md)`.
- **Разделитель** под текстом: кнопка или ссылка вокруг строки со значком несёт `.rowDividerInset(_:)` сама,
  метка его наружу не передаёт. Для `ItemRow` с `.symbol` — `ItemRowStyle.standard.symbolDividerInset`, после
  аватара или скелетона — `ItemRowMetrics.symbolInset`.
- **Карта, график, лента вбок на открытом экране** — `.backSwipeFromEdge()`: жест «назад» работает от края и не
  мешает вести карту.
- **Загрузка:** скелетон той же формы на месте компонента, а не `ProgressView()`; список своих вещей —
  `CardListPlaceholder`, строка без своего — `SkeletonRow`; на скелетон целиком — `.skeletonLoadingLabel()` (VoiceOver читает его одним элементом, ключ
  `skeleton.loading`).

## Движение

Правила — `docs/motion.md` DesignKit. В Dalada:

- ответ на касание — `AppAnimation.snappy`, смена содержимого — `.smooth`, без голого `withAnimation {}`;
- появление — `.riseIn` (карточка, подсказка), `.popIn` (чип, значок);
- данные вместо скелетона — `.transition(.skeletonReveal)` у содержимого, `.transition(.opacity)` у скелетона,
  `.animation(AppAnimation.smooth, value: <идёт загрузка>)` на контейнере;
- то, что идёт сейчас, — `.symbolPulse(.breathe)` (трансляция) и `.symbolPulse(.working)` (отправка, поиск);
- итог сохранения — `HapticManager.play(.confirm)` / `.fail`; праздник — `.celebration`, `.completionMoment`,
  полученный значок — `.holographic` с `.interactiveTilt`, знакомство — `AuroraBackground`, подсказки по кнопкам
  карты — `.spotlight`.

## Проверка

`scripts/designkit_lint.sh` — проверки DesignKit той версии, на которой собрано приложение, в CI — задача
«Design lint» (`ios.yml`).

- **Сырые значения** (`Color(red:)`, `.orange`, `.font(.title2)`, `.padding(12)`, `spacing: 6`,
  `cornerRadius: 8`, `.easeInOut(duration:)`), `.swipeActions` и системный `Form`. Падает на том, чего нет в
  `scripts/design-lint-baseline.json`: там два файла намеренно — холст картинки для Stories
  (`ShareCardViews`) и Live Activity (`TripLiveActivity`, системные стили по HIG). Стало меньше —
  `scripts/designkit_lint.sh tokens --update-baseline`.
- **Исключение** — в той же строке `// design-lint:ignore <причина>` (символ размером с текст, прицел поверх
  карты); для строк секции — `// section-rows-lint:ignore <причина>` на первой строке ряда (сводка погоды).

## DesignKit или Dalada

Общим делаем всё, что может быть общим, даже если нужно одному приложению (решение владельца, октябрь
2026). Компонент идёт в DesignKit, если:

1. **не знает данных приложения**: принимает текст, числа, даты, цвета, иконки, замыкания и слоты, а не
   `Place`, `Trip`, `Catch` или стор. Модель можно заменить параметром — тоже DesignKit, а переходник
   (`RuleStatus` → `Badge`) остаётся здесь;
2. **отвечает на «как выглядит», а не «что значит»**: карточка, строка, бейдж — да; «карточка улова», «форма
   отчёта» — нет.

Остаётся здесь, если в названии слово предметной области (Place, Trip, Catch, Rule, Gear) или компонент сам
грузит данные и ведёт навигацию. Перенос — PR в DesignKit по его чеклисту: нейтральное имя, скелетон,
экземпляр в Gallery, снапшот; здесь — тонкий переходник со старым именем.

Новую версию ставит workflow **DesignKit update**. Что в ней — [CHANGELOG](https://github.com/DKLapps/DesignKit/blob/main/CHANGELOG.md):
видимое — раздел **Changed**, замены — **Migration**.
