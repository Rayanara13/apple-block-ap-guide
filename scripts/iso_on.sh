#!/usr/bin/env bash
# Включить базовую изоляцию M0 (идемпотентно): nft-таблица, sysctl, blackhole-правило. Запуск от root.
set -euo pipefail
. "$(dirname "$0")/env.sh"; need_root
nft list table inet apple_ap_iso >/dev/null 2>&1 && nft delete table inet apple_ap_iso
render "$ROOT/configs/iso.nft.tpl" | nft -f -
sysctl -qw "net.ipv4.conf.$AP_IFACE.forwarding=0"
sysctl -qw "net.ipv6.conf.$AP_IFACE.disable_ipv6=1" 2>/dev/null || true
ip rule show | grep -q "iif $AP_IFACE blackhole" || ip rule add iif "$AP_IFACE" blackhole priority "$BLACKHOLE_PRIO"
echo "iso-on"
