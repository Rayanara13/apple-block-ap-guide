#!/usr/bin/env bash
# Переключение режимов с правильным порядком. Запуск: sudo scripts/mode.sh m0|m1|m2|m3
#   m0 — жёсткая изоляция        m1 — интернет напрямую (Apple НЕ режется)
#   m2 — интернет + блок Apple   m3 — m2 + выход через туннель
# Любой переход начинается с lockdown (выход закрыт), затем слои включаются снизу вверх.
set -euo pipefail
. "$(dirname "$0")/env.sh"; need_root
S="$ROOT/scripts"
case "${1:-}" in
  m0) "$S/lockdown.sh" ;;
  m1) "$S/lockdown.sh"; "$S/inet_on.sh" ;;
  m2) "$S/lockdown.sh"; "$S/apple_block_on.sh"; "$S/inet_on.sh" ;;       # блок Apple РАНЬШЕ выхода
  m3) "$S/lockdown.sh"; "$S/apple_block_on.sh"; "$S/inet_on.sh"; "$S/tunnel_on.sh" ;;
  *) echo "usage: sudo $0 m0|m1|m2|m3" >&2; exit 2 ;;
esac
mark "mode-$1"
echo "mode $1 включён. Проверка: scripts/verify.sh $1"
