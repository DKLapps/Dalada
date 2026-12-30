---
status: idea
type: chore
created: 2026-12-30
updated: 2026-12-30
---
# Скрипт Xcode Cloud больше не нужен

`ios/ci_scripts/ci_post_clone.sh` остался от Xcode Cloud, сборки идут через GitHub Actions. Убрать, если в App Store
Connect у приложения нет рабочего процесса Xcode Cloud.
