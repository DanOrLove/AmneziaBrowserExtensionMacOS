<p align="center">
  <img src="docs/assets/banner.png" alt="Amnezia Browser VPN для macOS — VPN только для браузера, без изменения системных маршрутов" width="100%">
</p>

<p align="center">
  <a href="#требования"><img src="https://img.shields.io/badge/platform-macOS%2011%2B-B8F36B?style=for-the-badge&labelColor=101216&logo=apple&logoColor=B8F36B" alt="Платформа: macOS 11+"></a>
  <a href="#требования"><img src="https://img.shields.io/badge/browsers-Chrome%20%7C%20Chromium%20%7C%20Edge%20%7C%20Brave-B8F36B?style=for-the-badge&labelColor=101216&logo=googlechrome&logoColor=B8F36B" alt="Браузеры: Chrome, Chromium, Edge, Brave"></a>
  <a href="#как-это-работает"><img src="https://img.shields.io/badge/tunnel-AmneziaWG%20%7C%20WireGuard-B8F36B?style=for-the-badge&labelColor=101216&logo=wireguard&logoColor=B8F36B" alt="Туннель: AmneziaWG / WireGuard"></a>
  <a href="#безопасность-и-ограничения"><img src="https://img.shields.io/badge/status-early%20prototype-B8F36B?style=for-the-badge&labelColor=101216" alt="Статус: ранний прототип"></a>
</p>

# Amnezia Browser VPN для macOS

**VPN только для браузера. Без изменения системных маршрутов.** Chrome, Chromium, Edge и Brave ходят в интернет через локальный SOCKS5 и userspace-туннель AmneziaWG. Маршруты macOS, системный прокси и остальные приложения не меняются.

[Быстрый старт](#быстрый-старт) · [Возможности](#возможности) · [Как это работает](#как-это-работает) · [Безопасность](#безопасность-и-ограничения) · [Другие платформы](#другие-платформы) · [English](#english)

> [!NOTE]
> Это ранний прототип: сборка и поведение соединения ещё требуют проверки на реальном Mac. Поддерживается только TCP, UDP не туннелируется. Перед повседневным использованием прочитайте [Безопасность и ограничения](#безопасность-и-ограничения).

## Что это

Расширение Manifest V3 для Chromium и локальный Native Messaging host. Host поднимает AmneziaWG в userspace-стеке и открывает SOCKS5 только на loopback — браузер направляет туда свой трафик, а система продолжает работать как обычно.

Инструмент для случая «нужен VPN для браузера, а не для всей машины»: без сетевых расширений macOS, без прав администратора и без риска уронить рабочий интернет у остальных приложений.

| Только браузер | Без прав администратора | Туннель под контролем |
|:---|:---|:---|
| Маршруты macOS, системный DNS и прокси не меняются. Другие приложения выходят в интернет напрямую, как раньше. | Host собирается под архитектуру этого Mac и регистрируется в профиле текущего пользователя. Ничего в `/Library` и системных настройках. | SOCKS5 слушает только `127.0.0.1` на свободном порту 1080–1089. При подключении WebRTC UDP без прокси отключается, после отключения настройки возвращаются. |

## Возможности

- **Конфиг AmneziaWG без ручной возни.** Импорт `.conf` или вставка текста: `[Interface]`, `[Peer]`, параметры обфускации AmneziaWG.
- **Несколько профилей.** Локальное хранение, выбор и удаление профиля прямо в попапе.
- **Подключение в один клик.** Кнопки «Подключить» и «Отключить VPN» в расширении.
- **Локальный SOCKS5-мост.** Весь веб-трафик браузера идёт через прокси и userspace-туннель AmneziaWG.
- **Система не тронута.** Маршруты macOS и трафик остальных приложений остаются прежними.
- **WebRTC не обойдёт туннель.** Пока VPN включён, расширение запрещает WebRTC UDP, который не умеет в SOCKS5, и восстанавливает настройки при отключении.
- **Проверка конфига до подключения.** `AmneziaBrowserVpnHost check` печатает адреса, DNS, MTU, параметры обфускации, пропущенные ключи и разрешённый endpoint.

## Чем отличается от обычного VPN

| Критерий | Обычный VPN | Amnezia Browser VPN (macOS) |
|:---|:---|:---|
| Системный трафик | Весь трафик машины идёт через туннель | Туннелируется только трафик браузера; маршруты macOS не меняются |
| Права администратора | Обычно нужны для сетевого расширения или маршрутов | Не нужны: host ставится в профиль текущего пользователя |
| Другие приложения | Тоже идут через VPN | Продолжают работать напрямую |
| UDP | Поддерживается | Нет: SOCKS5-мост передаёт только TCP CONNECT, UDP и QUIC не туннелируются |
| Установка | Приложение или системный клиент | Скрипт установки и распакованное расширение в браузере |

> Это не замена системному VPN. Инструмент защищает браузер и не претендует на роль сетевого периметра для всей машины.

## Быстрый старт

Скачайте ZIP репозитория или клонируйте его, распакуйте в постоянную папку, затем одна команда:

```sh
bash ./install.command
```

Тот же запуск — двойным кликом по `install.command` в Finder.

<details>
<summary><b>Пошаговая установка, все флаги и удаление</b></summary>

### Установка

1. Распакуйте ZIP в постоянную папку. Не перемещайте и не удаляйте её после установки: манифест Native Messaging хранит полный путь к программе.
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

3. Откройте `chrome://extensions` (установщик открывает его сам), включите **Режим разработчика**, нажмите **Загрузить распакованное расширение** и выберите папку `extension` внутри проекта.
4. Подтвердите разрешения расширения для управления прокси, настройкой приватности браузера и Native Messaging.

Если браузер был открыт во время регистрации Native Messaging, перезапустите браузер или перезагрузите расширение на странице расширений.

Если используете Edge, Brave или Vivaldi, сначала запустите браузер хотя бы один раз, чтобы создать его профиль: установщик регистрирует host только в профилях браузеров, найденных на этом Mac.

#### Флаги установки

| Флаг | Что делает |
|:---|:---|
| `--no-browser` | не открывать браузер после установки |
| `--auto-load` | открыть браузер сразу с загруженным расширением (`--load-extension`); если браузер уже запущен, автозагрузка не сработает |
| `--go /usr/local/go/bin/go` | использовать свой Go вместо скачивания |
| `--goproxy https://goproxy.io,direct` | свой GOPROXY для загрузки модулей |
| `--offline` | не обращаться в интернет (Go и модули должны быть скачаны заранее) |
| `-h`, `--help` | показать справку |

Переменные окружения: `GOPROXY_OVERRIDE` — зеркала модулей, `AMNEZIA_PROXY_PORT` — принудительный порт локального SOCKS5.

Тот же запуск из терминала:

```sh
bash ./install.sh                          # обёртка, то же самое
bash ./install.command --no-browser        # не открывать браузер
bash ./install.command --auto-load         # открыть браузер сразу с расширением
bash ./install.command --go /usr/local/go/bin/go
bash ./install.command --goproxy https://goproxy.io,direct
bash ./install.command --offline
```

Если macOS не открывает файл, щёлкните по нему правой кнопкой и выберите **Открыть**. Отдельные шаги по-прежнему доступны:

```sh
bash ./native/build.sh
bash ./native/install.sh
```

> Chrome не позволяет обычному сайту или локальному установщику молча установить расширение из папки. Поэтому при установке из ZIP папку `extension` нужно один раз выбрать вручную. Для установки расширения в один клик его нужно опубликовать в Chrome Web Store.

### Удаление

1. Если VPN включён, нажмите **Отключить VPN** в расширении.
2. Удалите расширение на странице расширений браузера.
3. Из корневой папки проекта запустите `uninstall.command` (или `bash ./uninstall.command`). Он остановит туннель, удалит манифесты Native Messaging, собранный host, скачанный Go и папку `~/Library/Application Support/AmneziaBrowserVPN`.
4. `--keep-data` сохраняет журнал и рабочие файлы, `--force` отключает подтверждение:

   ```sh
   bash ./uninstall.command --keep-data --force
   ```

5. Удалите папку проекта, если она больше не нужна.

</details>

## Как это работает

```mermaid
flowchart LR
    BR["Браузер<br/>Chrome · Chromium · Edge · Brave"]
    S5["SOCKS5<br/>127.0.0.1:1080–1089"]
    NH["Native Messaging host<br/>AmneziaBrowserVpnHost"]
    WG["userspace AmneziaWG"]
    SRV["VPN-сервер<br/>Endpoint из конфига"]
    SYS["Другие приложения macOS"]
    NET(["Интернет"])
    BR -->|"веб-трафик"| S5 --> NH --> WG --> SRV --> NET
    SYS -->|"напрямую"| NET
```

- Host выбирает первый свободный порт в диапазоне 1080–1089; `AMNEZIA_PROXY_PORT` задаёт порт принудительно, а расширение настраивает браузер на фактический порт автоматически.
- SOCKS5 без аутентификации слушает только loopback. Системный прокси macOS и другие программы не перенаправляются, но локальная программа может обратиться к порту, если знает о нём.
- AmneziaWG выполняет рукопожатие при первом сетевом запросе. Запуск локального прокси сам по себе не подтверждает доступность VPN-сервера.

## Требования

- macOS 11 или новее (Apple Silicon или Intel).
- Chrome, Chromium, Microsoft Edge или Brave.
- Конфиг AmneziaWG в формате WireGuard INI (`[Interface]`, `[Peer]`).
- Интернет при первой установке: установщик сам скачивает Go и Go-модули (около 150 МБ). Ставить Go заранее не нужно.
- Go 1.25+ — если подходящего Go нет, установщик скачивает официальную сборку.
- Права администратора не нужны.

Native Messaging host собирается для текущей архитектуры Mac и регистрируется только для текущего пользователя. Для другого macOS-пользователя установку нужно повторить из его учётной записи.

## Использование

1. Нажмите значок **Amnezia Browser VPN** на панели расширений.
2. В разделе добавления конфига выберите `.conf`-файл или вставьте текст профиля. Укажите имя и нажмите **Сохранить конфиг**.
3. Выберите профиль и нажмите **Подключить**.
4. Откройте веб-сайт в Chromium: AmneziaWG выполняет рукопожатие при первом сетевом запросе.
5. Проверьте внешний IP в браузере до и после подключения. Прочие приложения macOS должны продолжать использовать обычное соединение.
6. Для отключения нажмите **Отключить VPN**. Расширение остановит туннель и восстановит прежние настройки прокси и WebRTC.

Проверить конфиг без запуска туннеля:

```sh
./native/AmneziaBrowserVpnHost check ~/Downloads/my.conf
```

Команда печатает адреса, DNS, MTU, параметры обфускации, пропущенные ключи и разрешённый endpoint.

## Безопасность и ограничения

> [!WARNING]
> Ранний прототип. SOCKS5-мост передаёт только TCP CONNECT: UDP-приложения и QUIC не туннелируются. WebRTC UDP без прокси блокируется, но другие типы UDP не поддерживаются. Успешный запуск означает лишь то, что локальный прокси слушает порт — проверяйте соединение запросом из браузера и сравнением внешнего IP.

> [!NOTE]
> Профили в `chrome.storage.local` и временный `active.conf` содержат приватный ключ в открытом виде для вашей учётной записи macOS. Keychain не используется. Не публикуйте конфиги: `.conf`, `.vpn` и `.wg` уже исключены в `.gitignore`. После отключения удаляйте папку данных, если больше не пользуетесь программой.

- `DNS` в конфиге должен содержать IP-адреса DNS-серверов.
- SOCKS5 слушает только `127.0.0.1`, порт выбирается из диапазона 1080–1089 или задаётся через `AMNEZIA_PROXY_PORT`. Системный прокси macOS не меняется.
- Маршруты macOS и трафик других приложений не затрагиваются; изменения происходят только в настройках браузера и откатываются при отключении.
- Используйте профиль, которым вы вправе пользоваться, и проверьте подключение на своём Mac до повседневного использования.

## Устранение неполадок

<details>
<summary><b>Все известные проблемы, журналы и быстрые проверки</b></summary>

**«Native host has exited» / компонент не найден.** Скачайте актуальную версию проекта и пересоберите host, затем повторно зарегистрируйте его и перезапустите браузер:

```sh
bash ./native/build.sh
bash ./native/install.sh
```

Chrome передаёт Native Messaging host аргумент с origin расширения; устаревшая сборка могла завершаться при запуске.

**Ошибка Go при установке или сборке.** Установщик скачивает Go сам. Если это не удалось, поставьте Go с https://go.dev/dl/ и запустите `bash ./install.command --go /usr/local/go/bin/go`. Журнал: `~/Library/Application Support/AmneziaBrowserVPN/install.log`.

**`TLS handshake timeout`, `i/o timeout` или ошибка загрузки модуля при сборке.** Сборка не завершилась, поэтому Native Messaging host ещё не создан и запускать `install.sh` пока не нужно. Проверьте доступ к интернету и убедитесь, что прокси, VPN, межсетевой экран или фильтр DNS не блокирует Go Module Proxy. При недоступности proxy.golang.org установщик сам пробует зеркала, а свой можно задать так: `GOPROXY_OVERRIDE=https://goproxy.io,direct bash ./install.command`. Для быстрой проверки выполните:

```sh
go version
go env GOPROXY
curl -I --connect-timeout 10 --max-time 20 https://proxy.golang.org
```

Для `curl` важен успешный TLS/HTTP-ответ; `404` или `405` на корневом адресе тоже означает, что сервер доступен. После восстановления доступа повторите `bash ./native/build.sh`. Если ошибка указывает на другой домен, например `go.googlesource.com` или `gvisor.dev`, доступ к нему также нужен. `GOPROXY=direct` может помочь только если сеть позволяет Go скачать все модули напрямую; этот режим не обходит блокировки сети. Установка Go или добавление его в `PATH` не исправляет тайм-аут загрузки модулей.

**Порт 1080 занят.** Закройте приложение, использующее `127.0.0.1:1080`, и подключитесь снова.

**Сайт не открывается.** Проверьте доступность сервера, `PrivateKey`/`PublicKey`, `Endpoint` и параметры обфускации. Журнал компонента находится в `~/Library/Application Support/AmneziaBrowserVPN/proxy.log`.

**Расширение не может изменить прокси или WebRTC.** Проверьте политики браузера и другие расширения, которые управляют теми же настройками.

**Браузер не находит host после перемещения проекта.** Повторно запустите `bash ./native/install.sh` из новой папки и перезапустите браузер.

**macOS не открывает `install.command`.** Щёлкните правой кнопкой → **Открыть** или запустите `bash ./install.command` из терминала: установщик сам снимает атрибут карантина.

</details>

## Структура проекта

| Путь | Что внутри |
|:---|:---|
| `extension/` | Manifest V3: попап, локальные профили, управление прокси и WebRTC (версия 0.1.0) |
| `extension/manifest.json` | Разрешения `storage`, `proxy`, `privacy`, `nativeMessaging` |
| `native/main.go` | Native Messaging host, разбор конфига, запуск AmneziaWG, SOCKS5 TCP CONNECT-мост, команды `check`, `proxy`, `install` |
| `native/registration.go` | Манифесты Native Messaging для браузеров текущего пользователя |
| `native/process_darwin.go` | Запуск и обнаружение локального процесса туннеля на macOS |
| `native/main_test.go` | Тесты разбора конфигов AmneziaWG/WireGuard |
| `native/build.sh` | Сборка под архитектуру текущего Mac с проверкой запуска и ad-hoc подписью |
| `native/install.sh` | Регистрация и удаление Native Messaging host |
| `native/common.sh` | Общие функции: журнал, загрузка Go, архитектура, поиск браузеров, ID расширения |
| `install.command`, `uninstall.command` | Установка и удаление в один запуск (двойной клик) |
| `install.sh`, `uninstall.sh` | Тонкие обёртки для терминала |
| `native/THIRD_PARTY.md` | Сведения об основной внешней зависимости |

## Другие платформы

| Платформа | Репозиторий |
|:---|:---|
| Windows 10/11 | [AmneziaBrowserExtensionWindows](https://github.com/DanOrLove/AmneziaBrowserExtensionWindows) |
| macOS 11+ | [AmneziaBrowserExtensionMacOS](https://github.com/DanOrLove/AmneziaBrowserExtensionMacOS) — этот репозиторий |
| Linux x86_64 / arm64 | [AmneziaBrowserExtensionLinux](https://github.com/DanOrLove/AmneziaBrowserExtensionLinux) |

## FAQ

<details>
<summary><b>Это заменит системный VPN?</b></summary>

Нет. Туннелируется только трафик браузера: маршруты macOS и другие приложения остаются вне VPN. Если нужен VPN для всей машины, это не тот инструмент.
</details>

<details>
<summary><b>Нужны ли права администратора?</b></summary>

Нет. Host собирается под текущую архитектуру, регистрируется в профиле текущего пользователя и не трогает системные настройки. Для другого macOS-пользователя установку нужно повторить.
</details>

<details>
<summary><b>Почему не работает UDP и QUIC?</b></summary>

SOCKS5-мост передаёт только TCP CONNECT. UDP-приложения и QUIC не туннелируются, а WebRTC UDP без прокси блокируется на время подключения.
</details>

<details>
<summary><b>Где хранятся конфиги и ключи?</b></summary>

Профили лежат в `chrome.storage.local` браузера, рабочий конфиг — во временном `active.conf` в `~/Library/Application Support/AmneziaBrowserVPN`. Приватный ключ хранится в открытом виде для вашей учётной записи macOS; Keychain не используется. Не публикуйте конфиги и удаляйте папку данных после отключения, если больше не пользуетесь программой.
</details>

<details>
<summary><b>Почему расширение нельзя установить в один клик?</b></summary>

Chrome не позволяет сайту или локальному установщику молча установить расширение из папки. При установке из ZIP папку `extension` нужно один раз выбрать вручную; для установки в один клик расширение нужно опубликовать в Chrome Web Store.
</details>

## Разработка

После изменения кода повторите сборку и регистрацию:

```sh
bash ./native/build.sh
bash ./native/install.sh
```

Тесты разбора конфигов:

```sh
cd native && go test ./...
```

Установка без открытия браузера и с уже установленным Go:

```sh
bash ./install.command --no-browser --go /usr/local/go/bin/go
```

Затем откройте страницу расширений и перезагрузите расширение. Профили остаются в локальном хранилище браузера при перезагрузке расширения. При удалении расширения браузер может удалить его локальные данные, поэтому храните исходные конфиги отдельно.

Проверить сборку можно и без туннеля:

```sh
./native/AmneziaBrowserVpnHost --version
./native/AmneziaBrowserVpnHost check ~/Downloads/my.conf
```

## English

<details>
<summary><b>Full English description</b></summary>

A Chromium extension plus a local macOS Native Messaging host that runs an AmneziaWG/WireGuard profile in a userspace network stack and exposes a SOCKS5 proxy on `127.0.0.1`. Browser traffic uses that proxy; macOS system routes, the system proxy, and other applications are left unchanged.

**Status:** early prototype. Build and connection behavior still need confirmation on a real Mac. Only TCP is tunneled; UDP and QUIC are not. See [Security and limitations](#security-and-limitations).

### Features

- Import an AmneziaWG/WireGuard profile from a `.conf` file or pasted text, including AmneziaWG obfuscation parameters.
- Store multiple profiles locally, select one, or delete it.
- Connect and disconnect from the extension popup.
- Route Chromium web traffic through a local SOCKS5 proxy backed by an AmneziaWG userspace tunnel.
- Leave macOS system routes and other applications unchanged.
- Disable non-proxied WebRTC UDP while connected, then restore the previous settings on disconnect.
- Inspect a profile without starting the tunnel: `./native/AmneziaBrowserVpnHost check ~/Downloads/my.conf` prints addresses, DNS, MTU, obfuscation parameters, skipped keys, and the resolved endpoint.

### Why not a regular VPN

| Criterion | Regular VPN | Amnezia Browser VPN (macOS) |
|:---|:---|:---|
| System traffic | All machine traffic goes through the tunnel | Only browser traffic is tunneled; macOS routes stay as they were |
| Administrator rights | Usually required for a network extension or routes | Not required: the host is registered for the current user |
| Other applications | Also use the VPN | Keep using the normal connection |
| UDP | Supported | Not supported: the SOCKS5 bridge carries TCP CONNECT only |
| Installation | An app or a system client | An install script plus an unpacked browser extension |

### Requirements

- macOS 11 or later (Apple Silicon or Intel).
- Chrome, Chromium, Microsoft Edge, or Brave.
- An AmneziaWG profile in WireGuard INI format (`[Interface]`, `[Peer]`).
- Internet access on first install: the installer downloads Go and the Go modules itself (about 150 MB). Go 1.25+ does not need to be installed beforehand.
- No administrator rights required.

The native host is built for the Mac's current architecture and registered for the current macOS user. Repeat installation from each account that needs to use the extension.

### Install

Download the repository ZIP, extract it to a permanent folder, and run:

```sh
bash ./install.command
```

One run checks macOS and the architecture, removes the quarantine attribute, checks internet access, finds Go 1.25+ or downloads the official build from go.dev and verifies its SHA-256, downloads the Go modules (falling back to mirrors), builds `native/AmneziaBrowserVpnHost` and verifies that it starts, registers the Native Messaging host in Chrome, Chromium, Edge, Brave, and Vivaldi profiles, then copies the `extension` folder path to the clipboard and opens the extensions page. No administrator rights are required; the log is at `~/Library/Application Support/AmneziaBrowserVPN/install.log`.

| Flag | Effect |
|:---|:---|
| `--no-browser` | do not open a browser |
| `--auto-load` | launch the browser with the extension loaded (`--load-extension`) |
| `--go /usr/local/go/bin/go` | reuse an existing Go |
| `--goproxy https://goproxy.io,direct` | custom Go module mirror |
| `--offline` | do not touch the network |
| `-h`, `--help` | show usage |

Environment: `GOPROXY_OVERRIDE` for module mirrors, `AMNEZIA_PROXY_PORT` to force the local SOCKS5 port.

If macOS will not open the file, right-click it and choose **Open**, or run `bash ./install.command` from a terminal. The individual steps remain available: `bash ./native/build.sh` and `bash ./native/install.sh`.

If you use Edge, Brave, or Vivaldi, launch it at least once first so its profile directory exists; the installer registers the host only for browser profiles found on this Mac. Then open `chrome://extensions`, enable **Developer mode**, choose **Load unpacked**, select the `extension` folder, and approve the proxy, privacy, and Native Messaging permissions. Restart the browser if it was open during Native Messaging registration.

> Chrome does not allow a website or a local installer to silently install an extension from a folder. When installing from the ZIP you must select the `extension` folder once; one-click installation requires publishing it in the Chrome Web Store.

### Usage

1. Click the **Amnezia Browser VPN** toolbar icon.
2. Choose a `.conf` file or paste the profile text, enter a name, and click **Save config**.
3. Select the profile and click **Connect**.
4. Open a website: AmneziaWG performs its handshake on the first network request.
5. Check the public IP before and after connecting; other macOS applications should keep using the normal connection.
6. Click **Disconnect VPN** to stop the tunnel and restore the previous browser proxy and WebRTC settings.

### Uninstall

1. Click **Disconnect VPN** if connected.
2. Remove the extension on the browser's extensions page.
3. Run `uninstall.command` (or `bash ./uninstall.command`) from the project root. It stops the tunnel and removes the Native Messaging manifests, the built host, the downloaded Go toolchain, and `~/Library/Application Support/AmneziaBrowserVPN`. Use `--keep-data` to keep the log and working files and `--force` to skip the confirmation prompt.
4. Delete the project folder if you no longer need it.

### Security and limitations

> [!WARNING]
> Early prototype. A successful start only confirms that the local proxy is listening; verify connectivity with a browser request and a public-IP check. The SOCKS5 bridge carries TCP CONNECT only, so UDP applications and QUIC are not tunneled. WebRTC UDP that cannot use the proxy is blocked while connected.

- The config's `DNS` setting must contain DNS server IP addresses.
- The unauthenticated SOCKS5 proxy listens only on `127.0.0.1`. The host picks the first free port in the 1080–1089 range (`AMNEZIA_PROXY_PORT` forces a specific port) and the extension points the browser at the actual port automatically. macOS system proxy settings are not changed; a local application can still connect to the port if it chooses.
- Profiles in `chrome.storage.local` and the temporary `active.conf` contain the private key in plaintext accessible to your macOS account; the Keychain is not used. Do not publish your profiles. Remove the app data folder after disconnecting if you no longer use the application.
- Use a profile you are authorized to use, and confirm that the connection works on your Mac before relying on it.

### Troubleshooting

- **"Native host has exited" / host not found:** rebuild and re-register the host, then restart the browser: `bash ./native/build.sh` and `bash ./native/install.sh`. Chrome passes the extension origin as an argument; an older build may exit when it starts.
- **Go error during installation or build:** install Go from https://go.dev/dl/ and run `bash ./install.command --go /usr/local/go/bin/go`. Log: `~/Library/Application Support/AmneziaBrowserVPN/install.log`.
- **`TLS handshake timeout`, `i/o timeout`, or a module download error:** the build did not finish, so the host has not been created; do not run `install.sh` yet. Check internet access and whether a proxy, VPN, firewall, or DNS filter blocks the Go Module Proxy. The installer retries with mirrors; set your own with `GOPROXY_OVERRIDE=https://goproxy.io,direct bash ./install.command`. Check with `go version`, `go env GOPROXY`, and `curl -I --connect-timeout 10 --max-time 20 https://proxy.golang.org`. A `404` or `405` from the root URL still means the server is reachable. `GOPROXY=direct` only works when the network allows fetching every module directly; it does not bypass network blocks. Installing Go or adding it to `PATH` does not fix module download timeouts.
- **Port 1080 is busy:** close the application using `127.0.0.1:1080` and retry.
- **A website does not load:** check server availability, `PrivateKey`/`PublicKey`, `Endpoint`, and obfuscation settings. Log: `~/Library/Application Support/AmneziaBrowserVPN/proxy.log`.
- **The extension cannot change proxy or WebRTC settings:** check browser policies and other extensions that control the same settings.
- **The browser cannot find the host after the project was moved:** rerun `bash ./native/install.sh` from the new location and restart the browser.
- **macOS will not open `install.command`:** right-click → **Open**, or run `bash ./install.command` from a terminal; the installer removes the quarantine attribute itself.

### Project layout

`extension/` is the Manifest V3 UI, profile storage, and proxy/WebRTC control. `native/main.go` is the Native Messaging host, config parser, AmneziaWG setup, and SOCKS5 TCP CONNECT bridge. `native/registration.go` writes the Native Messaging manifests; `native/process_darwin.go` starts and finds the tunnel process; `native/main_test.go` covers config parsing. `native/build.sh` builds for the current architecture and verifies the binary; `native/install.sh` registers or removes the host; `native/common.sh` holds shared helpers (logging, Go download, architecture and browser discovery). `install.command`/`uninstall.command` are one-shot install/uninstall, `install.sh`/`uninstall.sh` are terminal wrappers, and `native/THIRD_PARTY.md` documents the main dependency.

### Other platforms

| Platform | Repository |
|:---|:---|
| Windows 10/11 | [AmneziaBrowserExtensionWindows](https://github.com/DanOrLove/AmneziaBrowserExtensionWindows) |
| macOS 11+ | [AmneziaBrowserExtensionMacOS](https://github.com/DanOrLove/AmneziaBrowserExtensionMacOS) — this repository |
| Linux x86_64 / arm64 | [AmneziaBrowserExtensionLinux](https://github.com/DanOrLove/AmneziaBrowserExtensionLinux) |

</details>
