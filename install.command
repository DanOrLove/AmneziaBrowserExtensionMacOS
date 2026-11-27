#!/bin/bash
# Установка Amnezia Browser VPN на macOS одним запуском.
# Дважды нажмите файл или выполните: bash install.command
#
# Параметры:
#   --no-browser   не открывать браузер
#   --auto-load    открыть браузер сразу с загруженным расширением (--load-extension)
#   --go PATH      использовать конкретный go
#   --goproxy URL  свой GOPROXY, например https://goproxy.io,direct
#   --offline      не обращаться в интернет (нужны уже скачанные Go и модули)
#
# Переменные: GOPROXY_OVERRIDE, AMNEZIA_PROXY_PORT (порт локального SOCKS5).

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./native/common.sh
source "$PROJECT_DIR/native/common.sh"

OPEN_BROWSER=1
AUTO_LOAD=0
OFFLINE=0
GO_FROM_ARG=""
while [ $# -gt 0 ]; do
  case "$1" in
    --no-browser) OPEN_BROWSER=0; shift ;;
    --auto-load) AUTO_LOAD=1; shift ;;
    --offline) OFFLINE=1; shift ;;
    --go) GO_FROM_ARG="${2:-}"; shift 2 || die 'После --go нужен путь к go' ;;
    --go=*) GO_FROM_ARG="${1#--go=}"; shift ;;
    --goproxy) GOPROXY_OVERRIDE="${2:-}"; [ -n "$GOPROXY_OVERRIDE" ] || die 'После --goproxy нужен адрес'; shift 2 ;;
    --goproxy=*) GOPROXY_OVERRIDE="${1#--goproxy=}"; shift ;;
    -h|--help) awk 'NR > 1 && /^#/ { sub(/^# ?/, ""); print; next } NR > 1 { exit }' "$0"; exit 0 ;;
    *) die "Неизвестный параметр: $1" ;;
  esac
done

TOTAL_STEPS=7
START_TIME="${SECONDS:-0}"

pause_before_exit() {
  local status=$?
  if [ -t 0 ]; then
    if [ "$status" -eq 0 ]; then
      read -r -p $'\nНажмите Enter, чтобы закрыть это окно… ' _ || true
    else
      read -r -p $'\nУстановка остановилась с ошибкой. Скопируйте сообщение выше. Нажмите Enter, чтобы закрыть окно… ' _ || true
    fi
  fi
}
trap pause_before_exit EXIT

banner 'Amnezia Browser VPN · установка (macOS)'
info "Папка проекта: $PROJECT_DIR"
log_line INFO "macOS $(sw_vers -productVersion 2>/dev/null || echo '?'), $(uname -m)"

# Снимаем карантин, который macOS ставит на скачанный ZIP: иначе дочерние
# скрипты и собранный host могут не запускаться.
if xattr -p com.apple.quarantine "$PROJECT_DIR" >/dev/null 2>&1; then
  xattr -dr com.apple.quarantine "$PROJECT_DIR" 2>/dev/null || true
  info 'Атрибут карантина macOS снят с папки проекта.'
fi

# --------------------------------------------------------------- 1. Система
step 1 $TOTAL_STEPS 'Проверка системы'
[ "$(uname -s)" = "Darwin" ] || die 'Этот установщик предназначен для macOS. Для Windows и Linux есть отдельные репозитории.'
ARCH="$(target_arch)"
[ -d "$PROJECT_DIR/extension" ] || die "В папке проекта нет extension/. Распакуйте репозиторий целиком: $PROJECT_DIR"
ok "macOS $(sw_vers -productVersion 2>/dev/null || echo ''), архитектура: $ARCH"

# ------------------------------------------------------------------ 2. Сеть
step 2 $TOTAL_STEPS 'Проверка доступа в интернет'
if [ "$OFFLINE" -eq 1 ]; then
  warn 'Режим --offline: сеть не проверяется, Go и модули должны быть скачаны заранее.'
else
  go_dev=0; proxy_ok=0
  curl -fsS --connect-timeout 6 --max-time 12 -o /dev/null https://go.dev/dl/?mode=json 2>/dev/null && go_dev=1
  curl -fsS --connect-timeout 6 --max-time 12 -o /dev/null https://proxy.golang.org/ 2>/dev/null && proxy_ok=1
  if [ "$go_dev" -eq 0 ] && [ "$proxy_ok" -eq 0 ]; then
    warn 'Нет доступа к go.dev и proxy.golang.org. Если Go и модули уже скачаны, установка продолжится.'
  elif [ "$go_dev" -eq 0 ]; then
    warn 'go.dev недоступен: если Go ещё не установлен, скачивание может не удаться.'
  elif [ "$proxy_ok" -eq 0 ]; then
    warn 'proxy.golang.org недоступен: будут использованы зеркала модулей.'
  else
    ok 'Интернет доступен.'
  fi
fi

# -------------------------------------------------------------------- 3. Go
step 3 $TOTAL_STEPS 'Подготовка Go'
GOEXE="$GO_FROM_ARG"
if [ -z "$GOEXE" ]; then
  GOEXE="$(find_go || true)"
fi
if [ -z "$GOEXE" ]; then
  [ "$OFFLINE" -eq 1 ] && die 'Go не найден, а установлен режим --offline. Скачайте Go с https://go.dev/dl/ и повторите с --go /usr/local/go/bin/go'
  info 'Подходящий Go не найден — скачиваю официальную сборку.'
  GOEXE="$(install_go "$ARCH")" || die 'Не удалось установить Go.'
fi
GO_VERSION="$(go_version_at "$GOEXE" || true)"
[ -n "$GO_VERSION" ] || die "Не удалось определить версию Go: $GOEXE"
ok "Go $GO_VERSION: $GOEXE"
setup_go_env "$GOEXE"

# ----------------------------------------------------------------- 4. Сборка
step 4 $TOTAL_STEPS 'Сборка локального компонента'
bash "$PROJECT_DIR/native/build.sh" --go "$GOEXE" || die 'Сборка не удалась. См. сообщение выше и журнал.'

# -------------------------------------------------------------- 5. Регистрация
step 5 $TOTAL_STEPS 'Регистрация Native Messaging'
bash "$PROJECT_DIR/native/install.sh" || die 'Регистрация не удалась.'

# ------------------------------------------------------------- 6. Расширение
step 6 $TOTAL_STEPS 'Подключение расширения'
EXTENSION_DIR="$PROJECT_DIR/extension"
COPIED=0
if [ -d "$EXTENSION_DIR" ] && have pbcopy; then
  if printf '%s' "$EXTENSION_DIR" | pbcopy; then
    COPIED=1
    ok 'Путь к папке extension скопирован в буфер обмена.'
  fi
fi
[ "$COPIED" -eq 0 ] && info "Путь к папке: $EXTENSION_DIR"

BROWSER_OPENED=0
if [ "$OPEN_BROWSER" -eq 1 ]; then
  for app in "Google Chrome" "Chromium" "Microsoft Edge" "Brave Browser" "Vivaldi"; do
    if [ -d "/Applications/$app.app" ] || [ -d "$HOME/Applications/$app.app" ]; then
      if [ "$AUTO_LOAD" -eq 1 ]; then
        if pgrep -x "$app" >/dev/null 2>&1; then
          warn "$app уже запущен: автозагрузка расширения не сработает, используйте «Загрузить распакованное»."
        elif open -a "$app" --args "--load-extension=$EXTENSION_DIR" >/dev/null 2>&1; then
          ok "Запустил $app с --load-extension."
          BROWSER_OPENED=1
          break
        fi
      elif open -a "$app" "chrome://extensions/" >/dev/null 2>&1; then
        ok "Открыл chrome://extensions в $app."
        BROWSER_OPENED=1
        break
      fi
    fi
  done
  [ "$BROWSER_OPENED" -eq 0 ] && warn 'Браузер на Chromium не найден. Установите Chrome или Edge и откройте chrome://extensions.'
fi

# ------------------------------------------------------------------ 7. Итог
step 7 $TOTAL_STEPS 'Готово'
ELAPSED=$(( SECONDS - START_TIME ))
printf '\n  Установка завершена за %s с\n\n' "$ELAPSED"
printf '  Компонент:      %s\n' "$PROJECT_DIR/native/$HOST_BINARY_NAME"
EXT_ID="$(extension_id "$EXTENSION_DIR/manifest.json" 2>/dev/null || true)"
[ -n "$EXT_ID" ] && printf '  ID расширения:  %s\n' "$EXT_ID"
printf '  Журнал:         %s\n' "$(log_path)"
printf '\n  Последний шаг — подключить расширение в браузере:\n'
printf '    1. Включите «Режим разработчика» на странице расширений.\n'
printf '    2. Нажмите «Загрузить распакованное расширение».\n'
if [ "$COPIED" -eq 1 ]; then
  printf '    3. Вставьте путь из буфера обмена (Cmd+V) и выберите папку:\n'
else
  printf '    3. Выберите папку:\n'
fi
printf '       %s\n' "$EXTENSION_DIR"
printf '    4. Подтвердите разрешения расширения (прокси, приватность, native messaging).\n'
printf '\n  Удалить: запустите uninstall.command (или ./uninstall.sh) из папки проекта.\n\n'
log_line OK "Установка завершена за $ELAPSED с"
exit 0
