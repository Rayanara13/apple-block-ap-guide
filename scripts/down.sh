#!/usr/bin/env bash
# Погасить точку: сначала lockdown (никакого выхода), потом удалить профиль AP.
set -euo pipefail
. "$(dirname "$0")/env.sh"; need_root
"$ROOT/scripts/lockdown.sh"
nmcli con down apple-block-ap 2>/dev/null || true
nmcli con delete apple-block-ap 2>/dev/null || true
mark "ap-down"
echo "ap-down (правила изоляции оставлены; полностью убрать: nft delete table inet apple_ap_iso)"
