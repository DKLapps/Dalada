---
status: done
type: feature
priority: 2
size: m
created: 2026-12-10
updated: 2026-12-10
branch: claude/phosphor-icons
pr: 91
---
# Иконки Phosphor из DesignKit

Зачем: решение владельца 2026-12-09 — Phosphor во всех приложениях (план DesignKit
`docs/plans/2026-12-09-phosphor-rollout.md`, задачи 7–9). Пин DesignKit застрял на 8.25.0: задача
сборки workflow DesignKit update дважды не получила macOS-раннер и была отменена.

Готово, когда:
- DesignKit — 8.32.0; workflow DesignKit update пробует дважды в сутки и знает адрес DKLapps.
- `Image(systemName:)`, `UIImage(systemName:)`, `systemImage:` переписаны `migrate.py --rules symbols`;
  `designkit_lint.py tokens` не находит `system-symbol`.
- `DesignKitTheme.symbols = .phosphor` в `AppBootstrap` и в точке входа виджетов; каталог
  `DesignKitPhosphor` лежит в приложении и в расширении (проверка в CI iOS).
- CLAUDE.md и заметки к выпуску (RU/KK/EN) обновлены; CI зелёный; сборка в TestFlight.

Заметки: CI iOS 48626309363 — сборка, тесты пакета, каталог в приложении и расширении. На телефоне
смотрит владелец — иконки, Live Activity поездки.
