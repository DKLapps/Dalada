---
status: done
type: bug
priority: 2
size: s
created: 2026-12-24
updated: 2026-12-28
pr: 106
---
# Map tiles падает: Planetiler требует Java 25

Зачем: ежемесячная пересборка карты 2026-12-04 упала («You are using Java 21 but Planetiler requires 25 or
later»), свежие дороги и посёлки из OpenStreetMap на карту не попадают. Старые тайлы работают.

Готово, когда:
- в `.github/workflows/tiles.yml` стоит Java 25 (и `actions/setup-java@v5`);
- ручной запуск **Map tiles** зелёный, карта в приложении открывается.
