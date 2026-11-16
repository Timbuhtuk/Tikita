# Tikita — методичка по запуску

Эта инструкция рассчитана на Windows и PowerShell. Все команды выполняются из `T:\Tikita`, если перед командой не указан другой каталог. Путь к проекту можно заменить своим. Для обычного показа уже опубликованных страниц нужны только Java API на вашем компьютере и ngrok. Публиковать сайт заново при каждом запуске не требуется.

## Что где работает

| Часть | Адрес | Назначение |
| --- | --- | --- |
| Java API с локальной SQLite | `http://127.0.0.1:8080/api/v1` | Независимый локальный запуск |
| Java API с Supabase | `http://127.0.0.1:8081/api/v1` | Текущий сценарий публичного демо |
| ngrok | Временный адрес `https://…ngrok-free.dev` | Пересылает запросы с Pages на локальный API |
| [Сайт организатора](https://timbuhtuk.github.io/Tikita-web-demo/) | GitHub Pages | Статическая веб-часть; для входа в демо нужен адрес ngrok |
| [Storybook](https://timbuhtuk.github.io/Tikita-storybook/) | GitHub Pages | Каталог стилей и компонентов, работает без API |
| Android-приложение | Эмулятор или устройство | Гостевой клиент для поиска событий и демо-бронирования |

Сайт, Android и сервер используют общий контракт [`/api/v1`](API-v1.md). GitHub Pages размещает только статические файлы. База и Java API работают отдельно; закрытие вашего компьютера или туннеля отключит действия на сайте организатора. Покупка билетов и продажа на входе пока демонстрационные: деньги не списываются.

## Быстрый запуск публичного демо

Предполагается, что JAR сервера уже собран, ngrok установлен и авторизован, а проект Supabase `Tikita` в организации `Timbuhtuk's Org` существует. Если JAR отсутствует, сначала выполните раздел «Подготовка инструментов».

1. Откройте PowerShell в корне репозитория и запустите сервер:

   ```powershell
   Set-Location T:\Tikita
   powershell -ExecutionPolicy Bypass -File .\scripts\start-supabase-demo.ps1
   ```

   Введите пароль **базы данных проекта Tikita** в скрытом запросе. Скрипт запускает отдельный Java-процесс на порту `8081`, подключает профиль `supabase` к схеме `tikita_demo` и записывает PID и логи в `server\build\`. Пароль не нужно вводить на сайте, передавать в чат или помещать в репозиторий.

2. Убедитесь, что API ответил:

   ```powershell
   Invoke-RestMethod http://127.0.0.1:8081/api/v1/health
   ```

   Ожидаемый ответ: `status` равен `ok`. Если ответа нет, смотрите раздел «Если что-то не запускается».

3. В **другом** окне PowerShell запустите туннель и оставьте это окно открытым:

   ```powershell
   ngrok http 8081
   ```

   Скопируйте HTTPS-адрес из строки `Forwarding`. Порт здесь именно `8081`: скрипт Supabase не использует `8080`.

4. Откройте [сайт организатора](https://timbuhtuk.github.io/Tikita-web-demo/), вставьте **только корневой HTTPS-адрес** туннеля (без `/api/v1`) и нажмите **Enter demo**. Сайт хранит адрес и сессию в `sessionStorage` этой вкладки. После перезапуска ngrok при смене адреса укажите новый адрес через **Change API address**.

5. Откройте [Storybook](https://timbuhtuk.github.io/Tikita-storybook/) отдельно. Ему не требуются ни сервер, ни ngrok.

Для проверки внешнего маршрута можно выполнить:

```powershell
Invoke-RestMethod 'https://АДРЕС-ИЗ-NGROK/api/v1/health' -Headers @{ 'ngrok-skip-browser-warning' = 'true' }
```

Вместо `АДРЕС-ИЗ-NGROK` подставьте реальный хост без `https://`. Публичный адрес туннеля может меняться между запусками; не фиксируйте его в исходниках.

## Подготовка инструментов и первая сборка

Нужны JDK 17, Node.js с npm, а для Android ещё Android SDK Platform 36 и Build-Tools 36.0.0. В этой рабочей копии JDK может лежать в `server\.build-tools\jdk-17.0.21+9`; эта папка не входит в Git. На другом компьютере установите JDK 17 и укажите свой путь в `JAVA_HOME`. `gradlew.bat` загружает зависимости Gradle при первой сборке.

```powershell
Set-Location T:\Tikita
$env:JAVA_HOME = (Resolve-Path .\server\.build-tools\jdk-17.0.21+9).Path
$env:Path = "$env:JAVA_HOME\bin;$env:Path"
java -version
node --version
npm --version
Set-Location .\server
.\gradlew.bat test bootJar
Set-Location ..
```

Если локального JDK в `.build-tools` нет, замените строку с `Resolve-Path` путём установленного JDK. Результат сборки: `server\build\libs\tikita-server-1.0.0.jar`. Тесты используют отдельную тестовую SQLite и не должны менять рабочую базу.

Для локальной разработки веба и Storybook установите зависимости:

```powershell
Set-Location T:\Tikita\organizer-web
npm ci
Set-Location ..\design-system
npm ci
```

Если `npm` не найден, установите Node.js с npm и откройте новое окно терминала. Для одних только уже опубликованных страниц Node.js не нужен.

## Локальный режим без Supabase

Откройте PowerShell, настройте Java как выше и запустите сервер из каталога `server`:

```powershell
Set-Location T:\Tikita\server
$env:TIKITA_DB_PATH = './build/local.demo.db'
$env:TIKITA_DEMO_MODE = 'true'
$env:TIKITA_CORS_ORIGIN = 'https://timbuhtuk.github.io'
.\gradlew.bat bootRun
```

Сервер откроется на `http://127.0.0.1:8080/`, API — на `http://127.0.0.1:8080/api/v1/health`. Локальный сайт сервера показывает обычный вход/регистрацию; демонстрационный вход появляется на Pages. Файл `server\build\local.demo.db` создаётся автоматически и изолирован от обычной `server\tikita.db`. Если нужен Pages с этим локальным режимом, запустите `ngrok http 8080` и укажите новый HTTPS-адрес на сайте. Для остановки `bootRun` нажмите `Ctrl+C` в его терминале.

Для обычного локального режима с базой `server\tikita.db` достаточно `Set-Location T:\Tikita\server; .\gradlew.bat bootRun` в новом терминале без переменных `TIKITA_DEMO_MODE` и `TIKITA_DB_PATH`. Не используйте обычную базу для открытого демо-туннеля.

## Локальная разработка веба и Storybook

С запущенным локальным сервером на `8080` откройте отдельный терминал:

```powershell
Set-Location T:\Tikita\organizer-web
npm run dev
```

Адрес Vite: `http://127.0.0.1:5174/`. Vite направляет `/api` на `http://localhost:8080`, поэтому для этого режима нужен сервер именно на `8080`. Если сейчас запущен только Supabase-сервер на `8081`, используйте опубликованный Pages-сайт через ngrok либо запустите отдельный сервер на `8080`. `Ctrl+C` останавливает Vite.

Для каталога дизайна:

```powershell
Set-Location T:\Tikita\design-system
npm run storybook
```

Адрес Storybook: `http://localhost:6006/`. Сюжеты мобильного интерфейса здесь являются HTML-превью дизайна; само Android-приложение они не запускают.

## Android-приложение для гостей

Установите Android SDK Platform 36 и Build-Tools 36.0.0, запустите эмулятор Android 9 или новее. При работающем Java API на `8080` соберите debug APK:

```powershell
Set-Location T:\Tikita\android
.\gradlew.bat :app:assembleDebug :app:testDebugUnitTest
```

Файл APK: `android\app\build\outputs\apk\debug\app-debug.apk`. Адрес `10.0.2.2` внутри эмулятора указывает на компьютер, поэтому debug-сборка по умолчанию вызывает `http://10.0.2.2:8080/api/v1`. Если ваш сервер работает на `8081`, соберите с другим адресом:

```powershell
.\gradlew.bat :app:assembleDebug -PtikitaApiBaseUrl=http://10.0.2.2:8081
```

Установите APK через Android Studio либо `adb install -r .\app\build\outputs\apk\debug\app-debug.apk`. Для физического телефона нужен достижимый с него адрес API и отдельная проверка сетевого подключения; текущий адрес эмулятора для телефона не подходит. Android-клиент в публичном демо не опубликован.

## Пересборка и публикация двух сайтов

Исходники находятся в приватном `Tikita`; публичные репозитории содержат только собранные статические файлы. Из корня репозитория:

```powershell
Set-Location T:\Tikita
powershell -ExecutionPolicy Bypass -File .\scripts\build-demo-pages.ps1
```

Скрипт собирает сайт и Storybook в `.demo-pages\`: корень — файлы сайта, `.demo-pages\storybook\` — отдельный каталог Storybook. Для повторной публикации обновите **содержимое корня** репозитория `Tikita-web-demo` из `.demo-pages\`, исключив папку `storybook`, а **содержимое корня** `Tikita-storybook` — из `.demo-pages\storybook\`. В этой рабочей копии соответствующие каталоги — `.deploy-web\` и `.deploy-storybook\`; они отдельные Git-репозитории. После копирования проверьте `git -C .deploy-web status --short` и `git -C .deploy-storybook status --short`, затем создайте коммиты и отправьте каждый репозиторий. GitHub Pages настроен на ветку `main` и корень репозитория. Публикация занимает некоторое время; после push проверьте обе живые ссылки выше.

Не копируйте в публичные репозитории `server\`, `android\`, `.env`, базы данных, пароль Supabase, конфиг ngrok или исходники приватного репозитория. Новый ngrok-адрес не требует пересборки Pages: его вводят на опубликованном сайте.

## Остановка и повторный запуск

- Окно `ngrok http …`: `Ctrl+C` останавливает внешний доступ.
- `bootRun`, Vite и локальный Storybook: `Ctrl+C` в их окнах.
- Сервер, запущенный `start-supabase-demo.ps1`, работает фоном. Его PID записан в `server\build\supabase-demo.pid`. Чтобы остановить именно его, выполните из корня проекта:

  ```powershell
  $serverPid = [int](Get-Content .\server\build\supabase-demo.pid)
  Get-Process -Id $serverPid
  Stop-Process -Id $serverPid
  ```

  Перед `Stop-Process` убедитесь по выводу `Get-Process`, что PID всё ещё принадлежит Java-серверу; файл с PID может остаться после аварийного завершения. При следующем запуске скрипт снова запросит пароль. Не удаляйте схему `tikita_demo`, если хотите сохранить демонстрационные события.

## Если что-то не запускается

| Признак | Что проверить |
| --- | --- |
| `Build the Java server JAR first` | Перейдите в `server\` и выполните `.\gradlew.bat test bootJar` с JDK 17. |
| `Port 8081 is already in use` | Проверьте `Get-NetTCPConnection -LocalPort 8081 -State Listen` и PID существующего сервера. Не запускайте второй экземпляр поверх первого. |
| `/health` не отвечает | Проверьте `server\build\supabase-demo.out.log` и `server\build\supabase-demo.err.log`; при проблеме JDBC сверьте пароль БД, доступность проекта Supabase и сеть. |
| `ERR_NGROK_4018` | Выполните в своём терминале `ngrok config add-authtoken <ваш-токен>` с токеном из кабинета ngrok. Не публикуйте токен. |
| ngrok открыт, но сайт не подключается | Сверьте порт туннеля с портом API, откройте `/api/v1/health` через HTTPS-адрес туннеля и введите его корень на Pages. Клиент Pages сам добавляет заголовок для предупреждения бесплатного ngrok. |
| Ошибка CORS в браузере | Для Pages сервер должен быть запущен с `TIKITA_CORS_ORIGIN=https://timbuhtuk.github.io`; скрипт Supabase устанавливает это значение сам. |
| Сайт/Storybook на Pages показывает старую сборку | Проверьте, что нужный публичный репозиторий получил новый коммит и Pages закончил публикацию; затем обновите страницу. |
| Android-эмулятор не видит API | Используйте `10.0.2.2`, правильный порт и debug-сборку; сначала проверьте `/health` на компьютере. |

## Границы демо

`POST /api/v1/auth/demo` в публичном режиме доступен всем, кто знает адрес туннеля: этот человек может войти как демонстрационный организатор и менять данные в `tikita_demo`. Храните там только тестовые события, билеты и профили; по окончании показа останавливайте ngrok. Пароль БД и токен ngrok не передаются в Pages, Android-приложение и Git. Резервации выдают коды/QR, но платёжный провайдер не подключён. Мобильный сценарий на реальном устройстве отдельно не проверен.
