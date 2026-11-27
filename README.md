# Amnezia Browser VPN for macOS

A Chromium extension and local macOS Native Messaging host for using an AmneziaWG/WireGuard profile in the browser. The host runs AmneziaWG in a userspace network stack and exposes a SOCKS5 proxy on `127.0.0.1:1080`. Chromium web traffic uses that proxy; macOS system routes and other applications are not changed.

### Windows
 Отдельный репозиторий для Windows-версии: https://github.com/DanOrLove/AmneziaBrowserExtensionWindows
### Linux
Отдельный репозиторий для Linux-версии: https://github.com/DanOrLove/AmneziaBrowserExtensionLinux

> **Status:** early prototype. Build and connection behavior still need confirmation on a real Mac. TCP web traffic is supported; UDP traffic is not tunneled. Review [Limitations and security](#limitations-and-security) before relying on it.

## Русский

### Возможности

- Импорт конфигурации AmneziaWG/WireGuard из файла `.conf` или вставкой текста.
- Локальное хранение нескольких профилей, выбор и удаление профиля.
- Подключение и отключение из всплывающего окна расширения.
- Веб-трафик Chrome, Chromium, Edge или Brave направляется через локальный SOCKS5 и userspace-туннель AmneziaWG.
- Системные маршруты macOS и трафик остальных приложений не меняются.
- При подключении расширение запрещает WebRTC UDP, который не проходит через SOCKS5.

### Требования

- macOS 11 или новее (Apple Silicon или Intel).
- Chrome, Chromium, Microsoft Edge или Brave.
- Конфиг AmneziaWG в формате WireGuard INI (`[Interface]`, `[Peer]`).
- Интернет при первой установке: установщик сам скачивает Go и Go-модули (около 150 МБ). Ставить Go заранее не нужно.

Native Messaging host собирается для текущей архитектуры Mac и регистрируется только для текущего пользователя. Для другого macOS-пользователя установку нужно повторить из его учётной записи.

### Установка

1. Скачайте ZIP этого репозитория и распакуйте его в постоянную папку. Не перемещайте и не удаляйте эту папку после установки: манифест Native Messaging хранит полный путь к программе.
2. Дважды нажмите `install.command` — один запуск делает всё:

   - проверяет macOS и архитектуру (Apple Silicon или Intel);
   - снимает атрибут карантина, который macOS ставит на скачанный ZIP;
   - проверяет доступ в интернет;
   - находит Go 1.25+ или скачивает официальную сборку с go.dev и сверяет её SHA-256;
   - скачивает Go-модули (если proxy.golang.org недоступен, пробует зеркала);
   - собирает `native/AmneziaBrowserVpnHost` и проверяет, что он запускается;
   - регистрирует Native Messaging host в профилях Chrome, Chromium, Edge, Brave и Vivaldi;
   - копирует путь к папке `extension` в буфер обмена и открывает страницу расширений.

   Права администратора не нужны. Ход установки пишется в журнал `~/Library/Application Support/AmneziaBrowserVPN/install.log`.

   Дополнительные варианты запуска:

   ```sh
   bash ./install.sh                          # то же самое из терминала (обёртка)
   bash ./install.command --no-browser        # не открывать браузер
   bash ./install.command --auto-load         # открыть браузер сразу с расширением
   bash ./install.command --go /usr/local/go/bin/go       # использовать свой Go
   bash ./install.command --goproxy https://goproxy.io,direct  # своё зеркало модулей
   bash ./install.command --offline           # без обращения в интернет
   ```

   Если macOS не открывает файл, щёлкните по нему правой кнопкой и выберите **Открыть**. Отдельные шаги по-прежнему доступны:

   ```sh
   bash ./native/build.sh
   bash ./native/install.sh
   ```

   Если используете Edge, Brave или Vivaldi, сначала запустите браузер хотя бы один раз, чтобы создать его профиль. Установщик регистрирует host только в профилях браузеров, найденных на этом Mac.

3. На открывшейся странице `chrome://extensions` включите **Режим разработчика**, нажмите **Загрузить распакованное расширение** и выберите папку `extension` внутри проекта.
4. Подтвердите разрешения расширения для управления прокси, настройкой приватности браузера и Native Messaging.

Если браузер был открыт во время регистрации Native Messaging, перезапустите браузер или перезагрузите расширение на странице расширений.

> Chrome не позволяет обычному сайту или локальному установщику молча установить расширение из папки. Поэтому при установке из ZIP папку `extension` нужно один раз выбрать вручную. Для установки расширения в один клик его нужно опубликовать в Chrome Web Store.

### Первое подключение и использование

1. Нажмите значок **Amnezia Browser VPN** на панели расширений.
2. В разделе добавления конфига выберите `.conf`-файл или вставьте текст профиля. Укажите имя и нажмите **Сохранить конфиг**.
3. Выберите профиль и нажмите **Подключить**.
4. Откройте веб-сайт в Chromium. AmneziaWG выполняет рукопожатие при первом сетевом запросе; запуск локального SOCKS-прокси сам по себе не подтверждает доступность VPN-сервера.
5. Проверьте внешний IP в браузере до и после подключения. Прочие приложения macOS должны продолжать использовать обычное соединение.
6. Для отключения нажмите **Отключить VPN**. Расширение остановит туннель и восстановит прежние настройки прокси и WebRTC.

### Сборка из исходников и обновление

После изменения кода повторите сборку и регистрацию:

```sh
bash ./native/build.sh
bash ./native/install.sh
```

Затем откройте страницу расширений и перезагрузите расширение. Профили остаются в локальном хранилище браузера при перезагрузке расширения. При удалении расширения браузер может удалить его локальные данные, поэтому храните исходные конфиги отдельно.

### Удаление

1. Если VPN включён, нажмите **Отключить VPN** в расширении.
2. Удалите расширение на странице расширений браузера.
3. Из корневой папки проекта запустите `uninstall.command` (или `bash ./uninstall.command`). Он остановит туннель, удалит манифесты Native Messaging, собранный host, скачанный Go и папку `~/Library/Application Support/AmneziaBrowserVPN`.

4. Ключ `--keep-data` сохраняет журнал и рабочие файлы, `--force` отключает подтверждение:

   ```sh
   bash ./uninstall.command --keep-data --force
   ```

5. Удалите папку проекта, если она больше не нужна.

### Устранение неполадок

- **«Native host has exited» / компонент не найден:** скачайте актуальную версию проекта и пересоберите host, затем повторно зарегистрируйте его и перезапустите браузер:

  ```sh
  bash ./native/build.sh
  bash ./native/install.sh
  ```

  Chrome передаёт Native Messaging host аргумент с origin расширения; устаревшая сборка могла завершаться при запуске.
- **Ошибка Go при установке или сборке:** установщик скачивает Go сам. Если это не удалось, поставьте Go с https://go.dev/dl/ и запустите `bash ./install.command --go /usr/local/go/bin/go`. Журнал: `~/Library/Application Support/AmneziaBrowserVPN/install.log`.
- **`TLS handshake timeout`, `i/o timeout` или ошибка загрузки модуля при сборке:** сборка не завершилась, поэтому Native Messaging host ещё не создан и запускать `install.sh` пока не нужно. Проверьте доступ к интернету и убедитесь, что прокси, VPN, межсетевой экран или фильтр DNS не блокирует Go Module Proxy. При недоступности proxy.golang.org установщик сам пробует зеркала, а свой можно задать так: `GOPROXY_OVERRIDE=https://goproxy.io,direct bash ./install.command`. Для быстрой проверки выполните:

  ```sh
  go version
  go env GOPROXY
  curl -I --connect-timeout 10 --max-time 20 https://proxy.golang.org
  ```

  Для `curl` важен успешный TLS/HTTP-ответ; `404` или `405` на корневом адресе тоже означает, что сервер доступен. После восстановления доступа повторите `bash ./native/build.sh`. Если ошибка указывает на другой домен, например `go.googlesource.com` или `gvisor.dev`, доступ к нему также нужен. `GOPROXY=direct` может помочь только если сеть позволяет Go скачать все модули напрямую; этот режим не обходит блокировки сети. Установка Go или добавление его в `PATH` не исправляет тайм-аут загрузки модулей.
- **Порт 1080 занят:** закройте приложение, использующее `127.0.0.1:1080`, и подключитесь снова.
- **Сайт не открывается:** проверьте доступность сервера, `PrivateKey`/`PublicKey`, `Endpoint` и параметры обфускации. Журнал компонента находится в `~/Library/Application Support/AmneziaBrowserVPN/proxy.log`.
- **Расширение не может изменить прокси или WebRTC:** проверьте политики браузера и другие расширения, которые управляют теми же настройками.
- **Браузер не находит host после перемещения проекта:** повторно запустите `bash ./native/install.sh` из новой папки и перезапустите браузер.

### Ограничения и безопасность

- Это ранний прототип. SOCKS5-мост передаёт TCP CONNECT; UDP-приложения и QUIC не туннелируются. Настройка расширения блокирует WebRTC UDP без прокси, но другие типы UDP-трафика не поддерживаются.
- Успешный запуск означает, что локальный прокси слушает порт. Проверяйте соединение запросом из браузера и сравнением внешнего IP.
- `DNS` в конфиге должен содержать IP-адреса DNS-серверов.
- Анонимный SOCKS5 слушает только loopback-адрес `127.0.0.1`. Host выбирает первый свободный порт в диапазоне 1080-1089, переменная `AMNEZIA_PROXY_PORT` задаёт порт принудительно, а расширение настраивает браузер на фактический порт автоматически. Системный прокси macOS и другие программы не перенаправляются; локальная программа всё же может обратиться к порту, если знает о нём.
- Профили в `chrome.storage.local` и временный `active.conf` содержат приватный ключ в открытом виде для вашей учётной записи macOS. Не публикуйте конфиги. Удаляйте папку данных после отключения, если больше не используете программу.
- Используйте профиль, которым вы вправе пользоваться, и проверьте подключение на своём Mac до повседневного использования.

### Структура проекта

- `extension/` — Manifest V3, интерфейс, локальные профили и управление прокси Chromium.
- `native/main.go` — Native Messaging host, настройка AmneziaWG через Go-библиотеку и SOCKS5 TCP CONNECT-мост.
- `native/process_darwin.go` — запуск и обнаружение локального процесса туннеля на macOS.
- `install.command`, `uninstall.command` — установка и удаление в один запуск (двойной клик).
- `install.sh`, `uninstall.sh` — тонкие обёртки для терминала.
- `native/common.sh` — общие функции скриптов: журнал, загрузка Go, определение архитектуры и браузеров.
- `native/build.sh` — сборка исполняемого файла под архитектуру текущего Mac с проверкой запуска.
- `native/install.sh` — регистрация/удаление Native Messaging host для браузеров текущего пользователя.
- `native/THIRD_PARTY.md` — сведения об основной внешней зависимости.

Проверить конфиг без запуска туннеля:

```sh
./native/AmneziaBrowserVpnHost check ~/Downloads/my.conf
```

Команда печатает адреса, DNS, MTU, параметры обфускации, пропущенные ключи и разрешённый endpoint.

## English

### Features

- Import an AmneziaWG/WireGuard profile from a `.conf` file or pasted text.
- Store multiple profiles locally, select one, or delete it.
- Connect and disconnect from the extension popup.
- Route Chromium web traffic through a local SOCKS5 proxy backed by an AmneziaWG userspace tunnel.
- Leave macOS system routes and other applications unchanged.
- Disable WebRTC UDP while connected because it cannot use the SOCKS5 proxy.

### Requirements

- macOS 11 or later (Apple Silicon or Intel).
- Chrome, Chromium, Microsoft Edge, or Brave.
- An AmneziaWG profile in WireGuard INI format (`[Interface]`, `[Peer]`).
- Internet access on first install: the installer downloads Go and the Go modules itself (about 150 MB). Go does not need to be installed beforehand.

The native host is built for the Mac's current architecture and registered for the current macOS user. Repeat installation from each account that needs to use the extension.

### Installation

1. Download this repository's ZIP and extract it to a permanent folder. Do not move or delete the folder after installation: the Native Messaging manifest stores the executable's absolute path.
2. Double-click `install.command` — a single run does everything:

   - checks macOS and the architecture (Apple Silicon or Intel);
   - removes the quarantine attribute macOS adds to a downloaded ZIP;
   - checks internet access;
   - finds Go 1.25+ or downloads the official build from go.dev and verifies its SHA-256;
   - downloads the Go modules (falls back to mirrors when proxy.golang.org is unreachable);
   - builds `native/AmneziaBrowserVpnHost` and verifies that it starts;
   - registers the Native Messaging host in Chrome, Chromium, Edge, Brave, and Vivaldi profiles;
   - copies the `extension` folder path to the clipboard and opens the extensions page.

   No administrator rights are required. The installer writes a log to `~/Library/Application Support/AmneziaBrowserVPN/install.log`.

   Extra options:

   ```sh
   bash ./install.sh                                   # same thing from a terminal (wrapper)
   bash ./install.command --no-browser                 # do not open a browser
   bash ./install.command --auto-load                  # launch the browser with the extension loaded
   bash ./install.command --go /usr/local/go/bin/go    # reuse an existing Go
   bash ./install.command --goproxy https://goproxy.io,direct  # custom module mirror
   bash ./install.command --offline                    # do not touch the network
   ```

   If macOS will not open the file, right-click it and choose **Open**. The individual steps remain available:

   ```sh
   bash ./native/build.sh
   bash ./native/install.sh
   ```

   If you use Edge, Brave, or Vivaldi, launch it at least once first so its profile directory exists. The installer registers the host only for browser profiles found on this Mac.

3. On the opened `chrome://extensions` page, enable **Developer mode**, choose **Load unpacked**, and select the repository's `extension` folder.
4. Approve the extension permissions for proxy control, browser privacy settings, and Native Messaging.

If the browser was open during Native Messaging registration, restart it or reload the extension on the extensions page.

> Chrome does not allow a regular website or local installer to silently install an extension from a folder. When installing from the ZIP, you must select the `extension` folder once. One-click extension installation requires publishing it in the Chrome Web Store.

### First connection and usage

1. Click the **Amnezia Browser VPN** toolbar icon.
2. Under the config section, choose a `.conf` file or paste the profile text. Enter a name and click **Save config**.
3. Select the profile and click **Connect**.
4. Open a website in Chromium. AmneziaWG performs its handshake on the first network request; starting the local SOCKS proxy alone does not confirm that the VPN server is reachable.
5. Check the public IP in the browser before and after connecting. Other macOS applications should continue using the normal system connection.
6. Click **Disconnect VPN** to stop the tunnel and restore the previous browser proxy and WebRTC settings.

### Rebuild and update

After changing the code, rebuild and register the native component again:

```sh
bash ./native/build.sh
bash ./native/install.sh
```

Then reload the extension on the browser's extensions page. Profiles remain in local extension storage when the extension is reloaded. Removing the extension may delete them, so keep the original configuration files separately.

### Uninstall

1. If the VPN is connected, click **Disconnect VPN** in the extension.
2. Remove the extension from the browser's extensions page.
3. From the project root, run `uninstall.command` (or `bash ./uninstall.command`). It stops the tunnel and removes the Native Messaging manifests, the built host, the downloaded Go toolchain, and `~/Library/Application Support/AmneziaBrowserVPN`.

4. Use `--keep-data` to keep the log and working files and `--force` to skip the confirmation prompt:

   ```sh
   bash ./uninstall.command --keep-data --force
   ```

5. Delete the project folder if you no longer need it.

### Troubleshooting

- **“Native host has exited” / host not found:** download the latest project version, rebuild the host, register it again, and restart the browser:

  ```sh
  bash ./native/build.sh
  bash ./native/install.sh
  ```

  Chrome passes the extension origin as an argument to the Native Messaging host; an older build may exit when it starts.
- **Go error during installation or build:** the installer downloads Go automatically. If that fails, install Go from https://go.dev/dl/ and run `bash ./install.command --go /usr/local/go/bin/go`. The log is at `~/Library/Application Support/AmneziaBrowserVPN/install.log`.
- **`TLS handshake timeout`, `i/o timeout`, or a module download error during the build:** the build did not finish, so the Native Messaging host has not been created. Do not run `install.sh` yet. Check internet access and whether a proxy, VPN, firewall, or DNS filter blocks the Go Module Proxy. The installer already retries with mirrors; a custom one can be set with `GOPROXY_OVERRIDE=https://goproxy.io,direct bash ./install.command`. To check connectivity, run:

  ```sh
  go version
  go env GOPROXY
  curl -I --connect-timeout 10 --max-time 20 https://proxy.golang.org
  ```

  `curl` must complete the TLS connection and receive an HTTP response; `404` or `405` from the root URL also confirms that the server is reachable. Once access is restored, rerun `bash ./native/build.sh`. If the error names another domain, such as `go.googlesource.com` or `gvisor.dev`, access to that domain is also required. `GOPROXY=direct` can work only when the network allows Go to fetch every module directly; it does not bypass network blocks. Installing Go or adding it to `PATH` does not fix module download timeouts.
- **Port 1080 is busy:** close the application using `127.0.0.1:1080` and retry.
- **A website does not load:** check server availability, `PrivateKey`/`PublicKey`, `Endpoint`, and obfuscation settings. The component log is at `~/Library/Application Support/AmneziaBrowserVPN/proxy.log`.
- **The extension cannot change proxy or WebRTC settings:** check browser policies and other extensions that may control the same settings.
- **The browser cannot find the host after the project was moved:** rerun `bash ./native/install.sh` from its new location and restart the browser.

### Limitations and security

- This is an early prototype. The SOCKS5 bridge carries TCP CONNECT only; UDP applications and QUIC are not tunneled. The extension blocks WebRTC UDP that cannot use the proxy, but other UDP traffic is unsupported.
- A successful start only confirms that the local proxy is listening. Verify connectivity with a browser request and a public-IP check.
- The config's `DNS` setting must contain DNS server IP addresses.
- The unauthenticated SOCKS5 proxy listens only on the loopback address `127.0.0.1`. The host picks the first free port in the 1080-1089 range (`AMNEZIA_PROXY_PORT` forces a specific port) and the extension points the browser at the actual port automatically. It does not change macOS system proxy settings or redirect other applications; a local application can still connect to the port if it chooses.
- Profiles in `chrome.storage.local` and the temporary `active.conf` contain the private key in plaintext accessible to your macOS account. Do not publish your profiles. Remove the app data folder after disconnecting if you no longer use the application.
- Use a profile you are authorized to use, and confirm that the connection works on your Mac before relying on it.

### Project layout

- `extension/` — Manifest V3 UI, local profile storage, and Chromium proxy control.
- `native/main.go` — Native Messaging host, AmneziaWG setup using the Go library, and SOCKS5 TCP CONNECT bridge.
- `native/process_darwin.go` — launches and checks the tunnel process on macOS.
- `install.command`, `uninstall.command` — one-shot install and uninstall (double-click).
- `install.sh`, `uninstall.sh` — thin terminal wrappers.
- `native/common.sh` — shared script helpers: logging, Go download, architecture and browser discovery.
- `native/build.sh` — builds the executable for the current Mac architecture and verifies it starts.
- `native/install.sh` — registers/unregisters the Native Messaging host for supported browsers for the current user.
- `native/THIRD_PARTY.md` — information about the main third-party dependency.

Inspect a profile without starting the tunnel:

```sh
./native/AmneziaBrowserVpnHost check ~/Downloads/my.conf
```

The command prints addresses, DNS, MTU, obfuscation parameters, skipped keys, and the resolved endpoint.
