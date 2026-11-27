#!/bin/bash
# Удаление Amnezia Browser VPN с macOS.
#   bash uninstall.command           — с подтверждением
#   bash uninstall.command --force   — без подтверждения
#   --keep-data  сохранить журнал и рабочие файлы

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=./native/common.sh
source "$PROJECT_DIR/native/common.sh"

FORCE=0
KEEP_DATA=0
while [ $# -gt 0 ]; do
  case "$1" in
    --force|-y) FORCE=1; shift ;;
    --keep-data) KEEP_DATA=1; shift ;;
    -h|--help) sed -n '2,6p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die "Неизвестный параметр: $1" ;;
  esac
done

banner 'Amnezia Browser VPN · удаление'

if [ "$FORCE" -eq 0 ] && [ -t 0 ]; then
  read -r -p 'Удалить регистрацию компонента и рабочие данные? [y/N] ' answer || true
  case "$answer" in
    y|Y|yes|д|да|Д) ;;
    *) info 'Удаление отменено.'; exit 0 ;;
  esac
fi

# 1. Остановить туннель.
kill_running_host && info 'Запущенные процессы компонента остановлены.'
rm -f "$(app_data_dir)/proxy.pid" 2>/dev/null || true

# 2. Удалить манифесты Native Messaging.
removed=0
while IFS= read -r dir; do
  if [ -f "$dir/com.amnezia.browser_vpn.json" ]; then
    rm -f "$dir/com.amnezia.browser_vpn.json" && removed=$((removed + 1))
  fi
  # Пустой каталог, который создал установщик, тоже убираем.
  rmdir "$dir" 2>/dev/null || true
done <<EOF
$(browser_manifest_dirs)
EOF
if [ "$removed" -gt 0 ]; then
  ok "Удалена регистрация Native Messaging ($removed шт.)."
else
  info 'Манифесты Native Messaging не найдены.'
fi

# 3. Удалить собранный компонент.
if [ -f "$PROJECT_DIR/native/$HOST_BINARY_NAME" ]; then
  rm -f "$PROJECT_DIR/native/$HOST_BINARY_NAME" && ok 'Собранный AmneziaBrowserVpnHost удалён.'
fi

# 4. Удалить данные и скачанный Go.
if [ "$KEEP_DATA" -eq 1 ]; then
  info "Рабочие данные сохранены: $(app_data_dir)"
else
  DATA_DIR="$(app_data_dir)"
  # Модульный кеш Go помечает файлы и каталоги только для чтения, поэтому
  # сначала возвращаем права, иначе rm -rf спотыкается о них.
  chmod -R u+w "$DATA_DIR" 2>/dev/null || true
  rm -rf "$DATA_DIR" 2>/dev/null || true
  if [ -e "$DATA_DIR" ]; then
    warn "Не удалось удалить $DATA_DIR полностью. Проверьте права вручную."
  else
    # Важно: не логировать здесь — log_line создаёт каталог заново.
    printf '  %s✓%s  Удалена папка %s
' "$C_GREEN" "$C_RESET" "$DATA_DIR" >&2
  fi
fi

printf '\n  Готово. Осталось удалить расширение на странице chrome://extensions.\n\n'
exit 0
