#!/bin/bash
# Общие функции установщика Amnezia Browser VPN для macOS.
# Подключается через source из install.command, build.sh и install.sh.

set -o pipefail

APP_NAME="Amnezia Browser VPN"
HOST_BINARY_NAME="AmneziaBrowserVpnHost"
MIN_GO_MAJOR=1
MIN_GO_MINOR=25

if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
  C_RESET=$'\033[0m'; C_BOLD=$'\033[1m'; C_DIM=$'\033[2m'
  C_RED=$'\033[31m'; C_GREEN=$'\033[32m'; C_YELLOW=$'\033[33m'; C_CYAN=$'\033[36m'
else
  C_RESET=""; C_BOLD=""; C_DIM=""; C_RED=""; C_GREEN=""; C_YELLOW=""; C_CYAN=""
fi

project_root() {
  local script_dir
  script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  cd "$script_dir/.." && pwd
}

app_data_dir() { printf '%s' "$HOME/Library/Application Support/AmneziaBrowserVPN"; }
tools_dir() { printf '%s/tools' "$(app_data_dir)"; }
log_path() { printf '%s/install.log' "$(app_data_dir)"; }

log_line() {
  local level="$1"; shift
  local dir
  dir="$(app_data_dir)"
  mkdir -p "$dir" 2>/dev/null || true
  printf '%s [%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$level" "$*" >>"$dir/install.log" 2>/dev/null || true
}

banner() {
  printf '\n%s%s%s\n' "$C_DIM" "================================================================" "$C_RESET" >&2
  printf ' %s%s%s\n' "$C_BOLD" "$1" "$C_RESET" >&2
  printf '%s%s%s\n' "$C_DIM" "================================================================" "$C_RESET" >&2
  log_line INFO "=== $1 ==="
}

# Весь прогресс идёт в stderr: stdout функций find_go/install_go должен
# содержать только путь к go, иначе $(...) захватит сообщения.
step() { printf '\n%s[%s/%s] %s%s\n' "$C_CYAN" "$1" "$2" "$3" "$C_RESET" >&2; log_line INFO "--- шаг $1/$2: $3"; }
info() { printf '      %s\n' "$1" >&2; log_line INFO "$1"; }
ok()   { printf '  %s✓%s  %s\n' "$C_GREEN" "$C_RESET" "$1" >&2; log_line OK "$1"; }
warn() { printf '  %s!%s  %s\n' "$C_YELLOW" "$C_RESET" "$1" >&2; log_line WARN "$1"; }
die()  { printf '\n  %s✗  %s%s\n\n' "$C_RED" "$1" "$C_RESET" >&2; log_line ERROR "$1"; exit 1; }

have() { command -v "$1" >/dev/null 2>&1; }

target_arch() {
  # Архитектура самого Mac, а не текущего процесса (важно под Rosetta).
  if [ "$(sysctl -in hw.optional.arm64 2>/dev/null)" = "1" ]; then
    printf 'arm64'
  else
    case "$(uname -m)" in
      x86_64) printf 'amd64' ;;
      *) printf '%s' "$(uname -m)" ;;
    esac
  fi
}

go_archive_arch() {
  case "$1" in
    arm64) printf 'arm64' ;;
    amd64|x86_64) printf 'amd64' ;;
    *) return 1 ;;
  esac
}

go_version_at() {
  local candidate="$1"
  [ -x "$candidate" ] || return 1
  "$candidate" version 2>/dev/null | awk '{print $3}' | sed 's/^go//'
}

version_at_least() {
  local version="$1" major minor
  major="${version%%.*}"
  minor="${version#*.}"; minor="${minor%%.*}"
  [ -n "$major" ] && [ -n "$minor" ] || return 1
  if [ "$major" -gt "$MIN_GO_MAJOR" ]; then return 0; fi
  if [ "$major" -eq "$MIN_GO_MAJOR" ] && [ "$minor" -ge "$MIN_GO_MINOR" ]; then return 0; fi
  return 1
}

find_go() {
  # Печатает путь к подходящему go или ничего.
  # Пути перебираем по одному: в "Application Support" есть пробел.
  local candidate version
  for candidate in "${GO_EXE:-}" "$(tools_dir)/go/bin/go" "$(command -v go 2>/dev/null || true)"; do
    [ -n "$candidate" ] || continue
    version="$(go_version_at "$candidate")" || continue
    if version_at_least "$version"; then
      printf '%s' "$candidate"
      return 0
    fi
  done
  return 1
}

download_file() {
  local url="$1" dest="$2" attempts="${3:-3}" attempt
  for attempt in $(seq 1 "$attempts"); do
    rm -f "$dest"
    # Прогресс-бар только в интерактивном терминале, иначе лог забивается.
    if [ -t 2 ]; then
      curl -fL --connect-timeout 15 --max-time 900 --retry 2 --retry-delay 2 --progress-bar -o "$dest" "$url"
      local result=$?
    else
      curl -fsSL --connect-timeout 15 --max-time 900 --retry 2 --retry-delay 2 -o "$dest" "$url"
      local result=$?
    fi
    if [ "$result" -eq 0 ] && [ -s "$dest" ]; then
      return 0
    fi
    warn "Попытка $attempt из $attempts не удалась: $url"
    sleep $((attempt * 2))
  done
  return 1
}

install_go() {
  local arch="$1" archive_arch tools entry json version file sha archive staging target actual
  archive_arch="$(go_archive_arch "$arch")" || die "Неподдерживаемая архитектура: $arch"
  tools="$(tools_dir)"
  mkdir -p "$tools"

  info 'Ищу последнюю стабильную версию Go на go.dev…'
  entry=""
  if json="$(curl -fsSL --connect-timeout 15 --max-time 120 'https://go.dev/dl/?mode=json' 2>/dev/null)"; then
    entry="$(printf '%s' "$json" | tr -d '\n' \
      | grep -o "{[^{}]*go[0-9][0-9.]*\.darwin-${archive_arch}\.tar\.gz[^{}]*}" | head -1)"
  fi
  if [ -z "$entry" ]; then
    die 'Не удалось получить список версий Go: go.dev недоступен. Скачайте Go вручную с https://go.dev/dl/ и запустите установщик снова.'
  fi

  version="$(printf '%s' "$entry" | sed -E 's/.*"version"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/')"
  file="$(printf '%s' "$entry" | sed -E 's/.*"filename"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/')"
  sha="$(printf '%s' "$entry" | sed -E 's/.*"sha256"[[:space:]]*:[[:space:]]*"([0-9a-f]+)".*/\1/')"
  [ -n "$file" ] && [ -n "$sha" ] || die 'Не удалось разобрать ответ go.dev.'

  info "Скачиваю ${version} (darwin/${archive_arch}), около 80 МБ…"
  archive="$tools/$file"
  download_file "https://go.dev/dl/$file" "$archive" 3 || die "Не удалось скачать $file"

  actual="$(shasum -a 256 "$archive" | awk '{print $1}')"
  if [ "$actual" != "$sha" ]; then
    rm -f "$archive"
    die 'Контрольная сумма архива Go не совпала с официальной. Загрузка отменена.'
  fi
  info 'Контрольная сумма SHA-256 совпала.'

  staging="$tools/go.tmp.$$"
  rm -rf "$staging"; mkdir -p "$staging"
  if ! tar -xzf "$archive" -C "$staging" || [ ! -x "$staging/go/bin/go" ]; then
    rm -rf "$staging" "$archive"
    die 'Не удалось распаковать архив Go.'
  fi

  target="$tools/go"
  if [ -d "$target" ]; then
    rm -rf "$target.old.$$" 2>/dev/null || true
    mv "$target" "$target.old.$$" 2>/dev/null || rm -rf "$target"
    rm -rf "$target.old.$$" 2>/dev/null || true
  fi
  mv "$staging/go" "$target"
  rm -rf "$staging" "$archive"
  printf '%s' "$target/bin/go"
}

setup_go_env() {
  local goexe="$1" root app
  root="$(cd "$(dirname "$goexe")/.." && pwd)"
  app="$(app_data_dir)"
  mkdir -p "$app/go" "$app/go-cache"
  export GOROOT="$root"
  export PATH="$root/bin:$PATH"
  export GOPATH="$app/go"
  export GOCACHE="$app/go-cache"
  export CGO_ENABLED=0
  export GO111MODULE=on
  log_line INFO "GOROOT=$GOROOT GOPATH=$GOPATH GOCACHE=$GOCACHE"
}

kill_running_host() {
  local pidfile pid
  pidfile="$(app_data_dir)/proxy.pid"
  if [ -f "$pidfile" ]; then
    # proxy.pid может содержать "PID" или "PID PORT" — берём первое поле.
    pid="$(awk 'NR==1{print $1}' "$pidfile" 2>/dev/null | tr -dc '0-9')"
    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
      kill "$pid" 2>/dev/null || true
      sleep 1
      kill -9 "$pid" 2>/dev/null || true
    fi
    rm -f "$pidfile"
  fi
  pkill -f "$HOST_BINARY_NAME proxy " 2>/dev/null || true
  return 0
}

browser_manifest_dirs() {
  local support="$HOME/Library/Application Support"
  printf '%s\n' \
    "$support/Google/Chrome/NativeMessagingHosts" \
    "$support/Chromium/NativeMessagingHosts" \
    "$support/Microsoft Edge/NativeMessagingHosts" \
    "$support/BraveSoftware/Brave-Browser/NativeMessagingHosts" \
    "$support/Vivaldi/NativeMessagingHosts"
}

browser_profile_present() {
  [ -d "$(dirname "$1")" ]
}

port_in_use() {
  lsof -nP -iTCP:"$1" -sTCP:LISTEN >/dev/null 2>&1
}

# ID расширения Chrome: sha256 от base64-ключа из manifest.json -> первые
# 16 байт -> каждая полубайтовая цифра в букву a..p.
extension_id() {
  local manifest="$1"
  [ -f "$manifest" ] || return 1
  local key hex
  key="$(sed -n 's/.*"key"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$manifest" 2>/dev/null | head -n 1)"
  [ -n "$key" ] || return 1
  hex="$(printf '%s' "$key" | base64 -d 2>/dev/null | shasum -a 256 2>/dev/null | cut -c1-32)"
  [ -n "$hex" ] || return 1
  printf '%s' "$hex" | tr '0-9a-f' 'a-p'
}
