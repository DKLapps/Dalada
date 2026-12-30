---
status: ready
type: bug
priority: 2
size: m
created: 2026-12-30
updated: 2026-12-30
---
# Формы не закрываются случайным смахиванием

Зачем: форма с набранным отчётом, уловом или отзывом закрывается от случайного смахивания вниз, и введённое
пропадает. Это правило 9 блока `designkit:agents` в `CLAUDE.md`.

Готово, когда:
- каждая форма с вводом знает, что в ней изменили (`FormBaseline`), и передаёт это в
  `EditSheetContainer(hasChanges:)`; у формы со своей панелью — `.holdsUnsavedChanges(_:)`;
- ✕ и «Назад» закрывают сразу, без вопроса;
- у открытых через переход экранов с ползунком, каруселью или графиком стоит `.backSwipeFromEdge()`.

Заметки: на 2026-12-30 `hasChanges:`, `.holdsUnsavedChanges`, `.backSwipeFromEdge()` и `FormBaseline` в коде не
встречаются, а `EditSheetContainer` вызван 15 раз. Две формы уже защищены по-своему: итог поездки
(`TripFinishView`) смахнуть нельзя, «Сведения» места (`PlaceEditView`) помнят о правках. Остальные 13: поездка
(`TripEditView`), отчёт (`CheckinFormView`, `ReportEditView`), улов (`CatchFormView`), место (`PlaceFormView`),
предложение правки (`PlaceSuggestView`), отзыв (`ReviewFormView`), обсуждение (`ThreadFormView`), жалоба
(`ReportView`), предмет экипировки (`GearFormView`), чеклист (`ChecklistEditView`), начало сборов
(`StartPackingView`), зона приватности (`PrivacyZoneEditorView`). Карусель фото — в посте на «Главной»
(`PostPhotoCarousel`), ползунок — в зоне приватности.
