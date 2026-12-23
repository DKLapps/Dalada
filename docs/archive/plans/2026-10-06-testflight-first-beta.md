# TestFlight: шаги первой беты

> Как настраивали TestFlight и отправляли первую бету (сентябрь–октябрь 2026, сборки 107–110). Всё сделано,
> как собирать сейчас — [testflight.md](../../testflight.md).

Приложение собирает Mac в GitHub Actions (для публичного репозитория — бесплатно), подписывает
его и загружает в App Store Connect. Вы ставите сборку на iPhone через приложение **TestFlight**.
Mac не нужен ни для сборки, ни для установки.

Нужен платный Apple Developer Program. Судя по тому, что вход через Apple на телефоне работает,
он у вас есть.

## Один раз: настройка (15 минут, в браузере)

Удобнее с любого компьютера, не обязательно Mac. С iPhone тоже можно, но `.p8`-файл с ключом там
придётся открывать через «Файлы».

### 1. Приложение в App Store Connect

[appstoreconnect.apple.com](https://appstoreconnect.apple.com) → **Apps** → «+» → **New App**:
- Platform: iOS; Name: «Dalada» (если занято — «Dalada: рыбалка и природа»);
- Primary Language: Russian; Bundle ID: `app.dalada.ios` (появился, когда Xcode запускал
  приложение на вашем телефоне); SKU: `dalada-ios`; User Access: Full Access.

### 2. Ключ App Store Connect API

**Users and Access** → **Integrations** → **App Store Connect API** → **Team Keys**
(в первый раз — «Request Access» и согласиться с условиями) → «+»:
- Name: `GitHub Actions`; Access: **Admin** (нужен, чтобы Xcode сам создавал сертификат
  и профиль подписи) → **Generate**.
- Запишите **Issuer ID** (над таблицей ключей) и **Key ID** (в строке ключа).
- **Download** — файл `AuthKey_XXXXXXXXXX.p8`. Скачать можно **только один раз**.

Ключ — это секрет: только в GitHub Secrets (шаг 3), не в чат и не в репозиторий. Отозвать
можно в любой момент там же, в Team Keys.

### 3. Секреты в GitHub

Репозиторий → **Settings** → **Secrets and variables** → **Actions** → **New repository secret**,
пять штук:

| Имя | Значение |
|-----|----------|
| `ASC_ISSUER_ID` | Issuer ID |
| `ASC_KEY_ID` | Key ID |
| `ASC_KEY_P8` | Всё содержимое `.p8`-файла (открыть как текст), вместе со строками `-----BEGIN PRIVATE KEY-----` и `-----END PRIVATE KEY-----` |
| `SUPABASE_HOST` | Как в `ios/Config/Secrets.xcconfig` (без `https://`) |
| `SUPABASE_KEY` | Publishable key, как в `Secrets.xcconfig` |

### 4. Тестировщики

App Store Connect → Dalada → **TestFlight** → **Internal Testing** → «+» → группа «Команда» →
добавить себя (и других участников вашей команды App Store Connect, до 100 человек). Включите
**Automatic Distribution** — новые сборки будут приходить сами.

На iPhone — приложение **TestFlight** из App Store, вход тем же Apple ID.

### 5. Внешние тестировщики (по публичной ссылке)

TestFlight → **External Testing** → группа → «Public Link». Для внешних тестировщиков каждая
**версия** (`MARKETING_VERSION`) проходит **бета-проверку Apple** (Beta App Review,
обычно до суток-двух). Пока одна сборка версии ждёт проверки, другую сборку той же версии
отправить нельзя. После одобрения следующие сборки той же версии добавляются в группу без
полной проверки.

Проверяющие Apple смотрят требования к пользовательскому контенту: жалобы, блокировка, фильтр,
контакт для связи (Guideline 1.2), удаление аккаунта из приложения (5.1.1(v)). Жалобы, блокировка,
фильтр и удаление аккаунта есть со сборки 107, ссылки на политику и поддержку и согласие при
входе — со 108, пуши — со 109, места редакции — со 110.

Если сборка 107 уже ждёт проверки — её можно не трогать: после одобрения версии 0.1.0 сборку 110
можно сразу добавить во внешнюю группу. Если 107 отклонили или вы хотите проверку сразу на свежей
сборке — Expire для 107 и отправьте 110 с текстами ниже.

**Test Information** (TestFlight → Test Information): Feedback Email — почта поддержки; Privacy
Policy URL — https://dklapps.github.io/Dalada/privacy-policy.html (страница публикуется через
GitHub Pages, см. [M6c](M6-beta-readiness.md#m6c-документы-поддержка-согласие)); в Beta App Review
Information — контакт и демо-аккаунт ([здесь](../../testflight.md#демо-аккаунт-для-проверки-apple)).
