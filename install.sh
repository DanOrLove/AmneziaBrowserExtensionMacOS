#!/bin/bash
# Обёртка для единообразия с Windows/Linux: то же самое, что install.command.
# Двойной клик в Finder запускает install.command напрямую.
set -euo pipefail
exec bash "$(cd "$(dirname "$0")" && pwd)/install.command" "$@"
