#!/usr/bin/env bash
# Автопроверки режима (без изменения состояния): sudo scripts/verify.sh m0|m2|m3
# Печатает PASS/FAIL по пунктам. Не заменяет проверку «на живом устройстве» (docs/verification.md).
. "$(dirname "$0")/env.sh"; need_root
MODE="${1:-m0}"; FAIL=0
ok()   { echo "PASS  $1"; }
bad()  { echo "FAIL  $1"; FAIL=1; }
chk()  { if eval "$2" >/dev/null 2>&1; then ok "$1"; else bad "$1"; fi; }
chk "изоляционная таблица загружена"                    "nft list table inet apple_ap_iso"
chk "blackhole-правило для $AP_IFACE"                   "ip rule show | grep -q 'iif $AP_IFACE blackhole'"
chk "IPv6 на AP отключён"                               "[ \"\$(sysctl -n net.ipv6.conf.$AP_IFACE.disable_ipv6)\" = 1 ]"
chk "captive отвечает Success"                          "curl -s -m 3 http://$AP_IP/ | grep -q '<TITLE>Success</TITLE>'"
case "$MODE" in
 m0)
  chk "страховочная таблица apple_ap_lock есть"        "nft list table inet apple_ap_lock"
  chk "forwarding=0"                                    "[ \"\$(sysctl -n net.ipv4.conf.$AP_IFACE.forwarding)\" = 0 ]"
  chk "нет allow_inet / fwd_* правил"                   "! nft list chain inet apple_ap_iso c_pre | grep -q allow_inet && ! nft list chain inet apple_ap_iso c_fwd | grep -Eq 'fwd_inet|fwd_tun'"
  chk "нет NAT/rpl/apple_block таблиц"                  "! nft list table ip apple_ap_nat && ! nft list table ip apple_ap_rpl && ! nft list table ip apple_ap_block"
  chk "нет ip rule fwmark -> таблица $RT_TABLE"         "! ip rule show | grep -q 'lookup $RT_TABLE'"
  chk "ip route get 1.1.1.1 с AP не находит маршрут"    "! ip route get 1.1.1.1 from ${AP_IP%.*}.50 iif $AP_IFACE"
  chk "ip route get 17.57.146.54 с AP не находит маршрут" "! ip route get 17.57.146.54 from ${AP_IP%.*}.50 iif $AP_IFACE"
  echo "Дополнительно (вручную, 30 с): tcpdump -ni $WAN_IFACE 'net $AP_NET' — должно быть 0 пакетов." ;;
 m2|m3)
  chk "таблица apple_ap_block загружена"                "nft list table ip apple_ap_block"
  chk "в dnsmasq есть apple-блок"                       "grep -q '# apple-begin' '$DNSMASQ_CONF'"
  chk "icloud.com -> NXDOMAIN"                          "dig @$AP_IP icloud.com +time=3 +tries=1 | grep -q NXDOMAIN"
  chk "captive.apple.com -> $AP_IP"                     "[ \"\$(dig +short @$AP_IP captive.apple.com +time=3 +tries=1)\" = $AP_IP ]"
  chk "_dns.resolver.arpa -> NXDOMAIN"                  "dig @$AP_IP _dns.resolver.arpa +time=3 +tries=1 | grep -q NXDOMAIN"
  chk "блок Apple загружен РАНЬШЕ выхода (приоритет -310)" "nft list chain ip apple_ap_block pre | grep -q 'priority -310'"
  chk "forwarding=1"                                    "[ \"\$(sysctl -n net.ipv4.conf.$AP_IFACE.forwarding)\" = 1 ]"
  [ "$MODE" = m3 ] && chk "маршрут таблицы $RT_TABLE идёт через $TUN_IFACE" "ip route show table $RT_TABLE | grep -q 'dev $TUN_IFACE'"
  echo "Дополнительно: tcpdump на $WAN_IFACE и $TUN_IFACE по 'src net $AP_NET and dst net 17.0.0.0/8' — 0 пакетов; тест fail-closed — docs/verification.md." ;;
 *) echo "usage: $0 m0|m2|m3"; exit 2 ;;
esac
exit $FAIL
