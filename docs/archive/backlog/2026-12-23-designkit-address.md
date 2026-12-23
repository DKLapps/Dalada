---
status: done
type: chore
priority: 3
size: s
created: 2026-12-23
updated: 2026-12-23
pr: 103
---
# Адрес DesignKit в Package.swift

Зачем: зависимость указана по старому адресу `github.com/dkicekeeper/DesignKit` и держится на
перенаправлении GitHub. Причина из комментария рядом устарела: CI DesignKit принимает оба адреса.

Готово, когда:
- в `ios/Packages/DaladaKit/Package.swift` адрес `https://github.com/DKLapps/DesignKit`, комментарий о старом
  адресе убран, сборка iOS в CI зелёная;
- `.github/workflows/designkit.yml` и `scripts/designkit_lint.sh` ищут только новый адрес.

Заметки: нужна сборка iOS, поэтому делать вместе с другой правкой в `ios/`. `legacyWebHosts` в `Friends.swift`
оставить: по старым ссылкам-приглашениям ещё приходят.
