#!/usr/bin/env bash
# ЖЁСТКАЯ ИЗОЛЯЦИЯ (M0) для заблокированного / «скомпрометированного» телефона: ни одного пакета наружу.
# Порядок важен: СНАЧАЛА закрываем выход, ПОТОМ чистим остальное. Окна с открытым выходом быть не должно.
# Запуск от root. Идемпотентно.
set -u
. "$(dirname "$0")/env.sh"; need_root
# 1) выход закрыт немедленно
for c in c_pre c_fwd; do for h in $(nft -a list chain inet apple_ap_iso "$c" 2>/dev/null | awk '/allow_inet|fwd_inet|fwd_tun/{print $NF}'); do nft delete rule inet apple_ap_iso "$c" handle "$h"; done; done
sysctl -qw "net.ipv4.conf.$AP_IFACE.forwarding=0"
# 2) независимый страховочный слой
nft list table inet apple_ap_lock >/dev/null 2>&1 && nft delete table inet apple_ap_lock
render "$ROOT/configs/lock.nft.tpl" | nft -f - || { echo "ОШИБКА: страховочный слой не загрузился — проверьте вручную" >&2; }
# 3) остальная чистка (НЕ вызываем tunnel_off.sh: он пересоздаёт маршрут через WAN)
if command -v iptables >/dev/null; then while R=$(iptables -S FORWARD | grep -E 'apple-ap-(inet|tun)' | head -1) && [ -n "$R" ]; do iptables -D FORWARD ${R#-A FORWARD }; done; fi
ip rule del priority "$RULE_PRIO" 2>/dev/null
ip route flush table "$RT_TABLE" 2>/dev/null
nft delete table ip apple_ap_nat 2>/dev/null
nft delete table ip apple_ap_rpl 2>/dev/null
"$ROOT/scripts/inet_off.sh" >/dev/null
"$ROOT/scripts/apple_block_off.sh" >/dev/null
ip rule show | grep -q "iif $AP_IFACE blackhole" || ip rule add iif "$AP_IFACE" blackhole priority "$BLACKHOLE_PRIO"
sysctl -qw "net.ipv4.conf.$AP_IFACE.forwarding=0" "net.ipv6.conf.$AP_IFACE.disable_ipv6=1"
mark "lockdown-m0"
echo "lockdown-done: проверьте scripts/verify.sh m0"
