# Сборка в TestFlight

Приложение собирает Mac в GitHub Actions, подписывает и загружает в App Store Connect; на iPhone его ставит
приложение TestFlight. Свой Mac не нужен. Как настраивали первый раз (приложение в App Store Connect, первая
бета) — [в архиве](archive/plans/2026-10-06-testflight-first-beta.md); выпуск в App Store —
[release.md](release.md#выпуск-обновлений).

## Каждая сборка

**Actions** → **TestFlight** → **Run workflow**, с телефона — в приложении GitHub или на github.com; может
запустить и Claude. Собираем `main`.

- Сборка и загрузка — 15–25 минут, ещё 10–30 минут App Store Connect её обрабатывает. Потом в TestFlight
  появится «Обновить».
- Номер сборки ставится сам, версия — `MARKETING_VERSION` в `ios/project.yml`. Сборка работает 90 дней.
- Тексты для тестировщиков обновит **TestFlight info**, он запускается следом сам ([ниже](#тексты)).

## Тестировщики

- **Внутренние** (участники команды в App Store Connect, до 100) получают каждую сборку сразу, если у группы включено
  **Automatic Distribution**.
- **Внешние** (группа с публичной ссылкой) — после бета-проверки Apple. Её проходит каждая новая
  **версия**, обычно за сутки-двое; следующие сборки той же версии добавляются без полной проверки. Пока
  одна сборка версии ждёт, другую той же версии отправить нельзя.
- Отправить внешним: Actions → **TestFlight info** с номером сборки и галочкой «отправить на
  бета-проверку».

## Демо-аккаунт для проверки Apple

Без демо-аккаунта Apple не проверяет ни бету, ни версию (Guideline 2.1(a)), а вход через Apple и Google
проверяющим не подходит. Поэтому в приложении есть **вход по почте и паролю** («Главная» или «Профиль» →
«Войти по почте и паролю»). Такой аккаунт заводит только редакция: регистрация по почте на сервере
закрыта (триггер на `auth.users`), в том числе и через «Add user» в панели Supabase.

Аккаунт и секреты уже есть. Завести заново или сменить пароль:

1. Supabase → **SQL Editor**:
   `select private.create_review_account('почта', 'пароль');` — пароль от 8 символов, почта любая
   (лучше своя, например с `+review`: на неё могут прийти письма о сбросе пароля). Функция создаёт
   аккаунт `@appreview` с согласием и содержимым «только для себя» (другим не видно): два своих
   места с «Информацией», отчёты с уловами (один — на водоёме редакции, после него можно оставить
   отзыв), поездка с треком, три сохранённых места. Повторный вызов меняет пароль, содержимое не
   дублирует. Если проверяющие удалят аккаунт — просто вызовите ещё раз.
2. GitHub → репозиторий **Dalada** → Settings → Secrets and variables → Actions → вкладка
   **Secrets** → «New repository secret» (не Variables и не Environment): **`ASC_DEMO_USER`**
   (почта) и **`ASC_DEMO_PASSWORD`** (пароль). Пароль — только туда, не в чат и не в репозиторий.
   Можно и вручную в App Store Connect → TestFlight → Test Information → Beta App Review
   Information («Sign-in required», User Name, Password) — без секретов workflow эти поля не
   трогает. Без демо-аккаунта workflow на бета-проверку не отправит.
3. Actions → **TestFlight info** → Run workflow: номер сборки и галочка «отправить на
   бета-проверку». Workflow отметит «Sign-in required» и передаст почту и пароль в Beta App Review
   Information (в лог они не попадают); без секретов он предупредит и поля входа не тронет.

Вход по почте в Supabase (Authentication → Sign In / Providers → Email) должен быть включён — он
включён по умолчанию.

## Тексты

Тексты лежат в `appstore/testflight/` и попадают в App Store Connect сами — workflow **TestFlight
info** (`appstore/testflight_info.py`, тот же ключ API из секретов `ASC_*`):

| Файл | Куда в App Store Connect |
|------|--------------------------|
| `beta_description.<язык>.txt` | Test Information → Beta App Description (+ почта для отзывов и политика конфиденциальности) |
| `review_notes.txt` | Beta App Review Information → Notes; демо-аккаунт — из секретов `ASC_DEMO_*` |
| `what_to_test.<язык>.txt` | What to Test у сборки (без эмодзи: App Store Connect их не принимает) |

Когда запускается: после каждой сборки TestFlight (ждёт обработки сборки до 45 минут и ставит What
to Test), при изменении текстов в `main` и вручную — Actions → **TestFlight info** → Run workflow;
там же можно указать номер сборки и галочку «отправить на бета-проверку» (добавит сборку во
внешние группы и отправит, если версия ещё не одобрена). В итогах запуска — таблица последних сборок
с состоянием внутреннего и внешнего тестирования.

Имя, фамилию и телефон для связи с проверяющими workflow не заполняет (и не выводит в лог) — если
их нет, он предупредит; заполните один раз в Test Information → Beta App Review Information.

## Xcode

- Все workflow на macOS (TestFlight, iOS, DesignKit update, Screenshots) идут на раннере GitHub
  `xcode-27` (образ Xcode 27 на macOS 27, у GitHub в статусе preview) с Xcode 27.0, как Tenra и
  Platina. Сборка содержит iOS 27 SDK: с апреля 2027 App Store не принимает сборки на SDK старше
  (ITMS-90725, правило гайдлайнов REL-7). Минимальная iOS приложения остаётся 26
  (`ios/project.yml`); код только для iOS 27 — за `#if compiler(>=6.4)` и `#available(iOS 27, *)`.
- Итог запуска TestFlight называет Xcode и iOS SDK и предупреждает, если SDK старше 27.
- **Версия Xcode закреплена** (`xcode-version: "27.0"`), а не `latest-stable`: в образе рядом лежат
  RC и беты. Новую версию ставить сразу во все четыре workflow.
- **Время:** образ `xcode-27` примерно вдвое медленнее `macos-26`, поэтому таймаут iOS и DesignKit
  update — 90 минут, Screenshots — 180, TestFlight (архив без тестов) — 60. Раннер `xcode-27-xlarge`
  быстрее, но его минуты платные даже для публичного репозитория.
- В образе может не быть iPhone Pro Max на новой iOS: Screenshots тогда создаёт его сам.

## Ключ и секреты

Настроено; понадобится, если ключ отозвали или он сменился.

### 1. Приложение

App Store Connect → Dalada: Bundle ID `app.dalada.ios`, виджет — `app.dalada.ios.widgets`.

### 2. Ключ App Store Connect API

**Users and Access** → **Integrations** → **App Store Connect API** → **Team Keys** →
«+»:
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

## Если что-то пошло не так

- **«Не заданы секреты»** — проверьте имена в шаге 3 (регистр важен).
- **«No suitable application records were found»** — другой Bundle ID (шаг 1).
- **Ошибка подписи / «Cloud signing permission error»** — у ключа роль ниже Admin; создайте
  новый ключ с Admin и обновите три секрета `ASC_*`.
- **«cannot register bundle identifier "app.dalada.ios.widgets"»** — идентификаторы приложения и
  виджета Live Activity регистрирует шаг «Register bundle identifiers» через API. Если он пишет
  «нужна роль Admin», либо создайте ключ с Admin, либо зарегистрируйте вручную:
  [developer.apple.com](https://developer.apple.com/account/resources/identifiers/list) →
  Identifiers → «+» → App IDs → App → Description «Dalada Widgets», Bundle ID (Explicit)
  `app.dalada.ios.widgets` → Continue → Register.
- **«Invalid bundle… UISupportedInterfaceOrientations… iPad multitasking» (90474)** — приложение
  только в портрете, поэтому в `ios/project.yml` стоит `UIRequiresFullScreen: YES`; если ключ
  пропал — верните.
- **«Для бета-проверки можно отправить только одну сборку версии…»** — сборка этой версии уже
  ждёт проверки. Либо дождитесь одобрения и добавьте новую сборку в группу, либо уберите ждущую:
  TestFlight → iOS → эта сборка → **Expire Build** (Прекратить тестирование) — после этого можно
  отправить на проверку другую сборку той же версии.
- Остальное — пришлите ссылку на запуск в Actions или текст ошибки.
