#!/bin/bash
# Обёртка: удаление Amnezia Browser VPN (то же, что uninstall.command).
set -euo pipefail
exec bash "$(cd "$(dirname "$0")" && pwd)/uninstall.command" "$@"
