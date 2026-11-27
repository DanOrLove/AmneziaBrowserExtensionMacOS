#!/bin/bash
# Регистрация / удаление Native Messaging host для текущего пользователя macOS.
#   bash ./native/install.sh            — зарегистрировать
#   bash ./native/install.sh --uninstall — удалить регистрацию

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./common.sh
source "$SCRIPT_DIR/common.sh"

HOST_BINARY="$SCRIPT_DIR/$HOST_BINARY_NAME"
MANIFEST_NAME="com.amnezia.browser_vpn.json"
ACTION="${1:-install}"

remove_manifests() {
  local dir removed=0
  while IFS= read -r dir; do
    if [ -f "$dir/$MANIFEST_NAME" ]; then
      rm -f "$dir/$MANIFEST_NAME" && removed=$((removed + 1))
    fi
    rmdir "$dir" 2>/dev/null || true
  done <<EOF
$(browser_manifest_dirs)
EOF
  printf '%s' "$removed"
}

case "$ACTION" in
  --uninstall|uninstall)
    kill_running_host
    removed="$(remove_manifests)"
    if [ "$removed" -gt 0 ]; then
      ok "Регистрация Native Messaging удалена ($removed шт.)."
    else
      info 'Манифесты Native Messaging не найдены — регистрация уже удалена.'
    fi
    exit 0
    ;;
  install|--install) ;;
  *)
    die "Использование: bash $0 [--uninstall]"
    ;;
esac

[ -x "$HOST_BINARY" ] || die "Не найден собранный компонент: $HOST_BINARY. Сначала выполните сборку: bash ./native/build.sh"

if ! "$HOST_BINARY" install; then
  die 'Регистрация Native Messaging завершилась ошибкой (см. сообщение выше).'
fi

# Проверяем, что манифесты действительно появились.
registered=0
while IFS= read -r dir; do
  if [ -f "$dir/$MANIFEST_NAME" ]; then
    registered=$((registered + 1))
    info "Профиль: $(dirname "$dir")"
  fi
done <<EOF
$(browser_manifest_dirs)
EOF

if [ "$registered" -eq 0 ]; then
  die 'Манифест не появился ни в одном профиле браузера. Запустите Chrome (или Edge/Brave) хотя бы раз и повторите установку.'
fi
ok "Native Messaging host зарегистрирован в профилях: $registered"
