#!/bin/bash
# Сборка Native Messaging host для macOS.
#   bash ./native/build.sh
#   bash ./native/build.sh --go /path/to/go
# Переменные: GO_EXE, GOPROXY_OVERRIDE.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./common.sh
source "$SCRIPT_DIR/common.sh"

GO_FROM_ARG=""
while [ $# -gt 0 ]; do
  case "$1" in
    --go) GO_FROM_ARG="${2:-}"; shift 2 || die 'После --go нужен путь к go' ;;
    --go=*) GO_FROM_ARG="${1#--go=}"; shift ;;
    -h|--help) echo "Использование: bash $0 [--go /путь/к/go]"; exit 0 ;;
    *) die "Неизвестный параметр: $1" ;;
  esac
done

HOST_BINARY="$SCRIPT_DIR/$HOST_BINARY_NAME"

GOEXE="$GO_FROM_ARG"
if [ -z "$GOEXE" ]; then
  GOEXE="$(find_go || true)"
fi
if [ -z "$GOEXE" ]; then
  die "Go ${MIN_GO_MAJOR}.${MIN_GO_MINOR}+ не найден. Запустите install.command из корня проекта: он скачает Go автоматически."
fi
GO_VERSION="$(go_version_at "$GOEXE")" || die "Не удалось определить версию Go: $GOEXE"
version_at_least "$GO_VERSION" || die "Нужен Go ${MIN_GO_MAJOR}.${MIN_GO_MINOR}+, найден ${GO_VERSION}."

ARCH="$(target_arch)"
setup_go_env "$GOEXE"
ok "Go ${GO_VERSION}: $GOEXE (сборка под ${ARCH})"

if kill_running_host; then
  info 'Остановлен запущенный компонент, чтобы заменить файл.'
fi

# --- Зависимости -------------------------------------------------------------
download_modules() {
  local proxy label idx=0
  local proxies="${GOPROXY_OVERRIDE:-} default https://proxy.golang.org,direct https://goproxy.io,direct https://goproxy.cn,direct"
  for proxy in $proxies; do
    idx=$((idx + 1))
    if [ "$proxy" = "default" ]; then
      unset GOPROXY
      label="GOPROXY по умолчанию"
    else
      export GOPROXY="$proxy"
      label="$proxy"
    fi
    info "Загрузка зависимостей (вариант $idx): $label"
    if ( cd "$SCRIPT_DIR" && "$GOEXE" mod download ); then
      return 0
    fi
    warn "Не удалось скачать модули через $label"
  done
  return 1
}

download_modules || die 'Не удалось скачать Go-модули. Проверьте интернет, VPN или прокси (можно задать GOPROXY_OVERRIDE=https://goproxy.io,direct).'
ok 'Зависимости Go загружены.'

# --- Сборка ------------------------------------------------------------------
info 'Компилирую host…'
export GOOS=darwin
export GOARCH="$ARCH"
( cd "$SCRIPT_DIR" && "$GOEXE" build -trimpath -buildvcs=false -ldflags "-s -w" -o "$HOST_BINARY" . ) \
  || die 'Сборка AmneziaBrowserVpnHost завершилась ошибкой (см. сообщение Go выше).'
[ -f "$HOST_BINARY" ] || die "Сборка не создала файл $HOST_BINARY."
chmod 700 "$HOST_BINARY"

# Ad-hoc подпись: убирает часть предупреждений macOS и стабилизирует запуск.
if have codesign; then
  codesign --force --sign - "$HOST_BINARY" >/dev/null 2>&1 || warn 'Ad-hoc подпись не удалась, это не критично.'
fi

HSIZE="$(du -h "$HOST_BINARY" | awk '{print $1}')"
VERSION_OUTPUT="$("$HOST_BINARY" --version 2>/dev/null || true)"
case "$VERSION_OUTPUT" in
  amnezia-browser-vpn-host*) ok "Проверка запуска пройдена: $VERSION_OUTPUT" ;;
  *) die 'Собранный компонент не запускается: проверка --version не вернула ожидаемый ответ.' ;;
esac
ok "Готово: $HOST_BINARY ($HSIZE)"
