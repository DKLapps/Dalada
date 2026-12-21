---
status: blocked
type: chore
priority: 2
size: s
created: 2026-12-08
updated: 2026-12-08
needs-owner: "мерж PR #88 и запуск TestFlight из main"
---
# Проверить, что сборка TestFlight на Xcode 27 приходит без ITMS-90725

Зачем: с PR #88 все сборки идут на образе `xcode-27` (iOS 27 SDK), но то, что App Store Connect
принимает их без предупреждения ITMS-90725, видно только на настоящей загрузке.

Готово, когда:
- в итоге запуска TestFlight из `main` написано «Xcode 27.0, iOS SDK 27.x»;
- письма ITMS-90725 на эту сборку нет, сборка обработана и доступна в TestFlight.

Заметки: workflow TestFlight на `xcode-27` ещё не запускался; образ медленнее `macos-26`, таймаут
загрузки 60 минут (`docs/testflight.md`, «Xcode»). Если не укладывается — поднять таймаут.
