---
status: ready
type: chore
priority: 2
size: s
created: 2026-12-30
updated: 2026-12-30
---
# Манифест приватности приложения и виджета

Зачем: код пользуется `UserDefaults`, для которого Apple просит указать причину в `PrivacyInfo.xcprivacy`, а такого
файла в репозитории нет. Проверку версии проходят, но Apple может начать отклонять сборки.

Готово, когда:
- `PrivacyInfo.xcprivacy` есть у приложения и у расширения `DaladaWidgets`, причины названы для каждого API из
  списка Apple, который зовёт код;
- собранные типы данных совпадают с ответами App Privacy ([release.md](../release.md#анкеты-app-store-connect));
- сборка в TestFlight прошла без писем Apple о манифесте.
