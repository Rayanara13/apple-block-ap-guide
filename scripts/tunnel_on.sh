#!/usr/bin/env bash
# M3: не-Apple трафик точки — через TUN-интерфейс (sing-box и т.п.). Apple режется ДО маршрутизации (prerouting -310).
# Fail-closed: если TUN_IFACE пропадёт, маршрут в таблице RT_TABLE исчезнет, и трафик упрётся в blackhole-правило. Запуск от root.
set -euo pipefail
. "$(dirname "$0")/env.sh"; need_root
nft list table ip apple_ap_nat >/dev/null 2>&1 || { echo "Сначала inet_on.sh" >&2; exit 1; }
ip link show "$TUN_IFACE" >/dev/null || { echo "Нет интерфейса $TUN_IFACE (запущен ли туннель?)" >&2; exit 1; }
nft list chain inet apple_ap_iso c_fwd | grep -q fwd_tun || {
  nft insert rule inet apple_ap_iso c_fwd iifname "$TUN_IFACE" oifname "$AP_IFACE" ip daddr "$AP_NET" counter accept comment fwd_tun_reply
  nft insert rule inet apple_ap_iso c_fwd iifname "$AP_IFACE" oifname "$TUN_IFACE" ip saddr "$AP_NET" meta mark and "$FWMASK" == "$FWMARK" counter accept comment fwd_tun
}
nft list chain ip apple_ap_nat post | grep -q tun_masq || nft add rule ip apple_ap_nat post oifname "$TUN_IFACE" ip saddr "$AP_NET" meta mark and "$FWMASK" == "$FWMARK" counter masquerade comment tun_masq
nft list chain ip apple_ap_rpl pre | grep -q tun_reply_mark || nft add rule ip apple_ap_rpl pre iifname "$TUN_IFACE" ct state established,related ct original ip saddr "$AP_NET" counter meta mark set "$FWMARK" comment tun_reply_mark
R=(-i "$AP_IFACE" -o "$TUN_IFACE" -s "$AP_NET" -m mark --mark "$FWMARK/$FWMASK" -m comment --comment apple-ap-tun -j ACCEPT)
if command -v iptables >/dev/null; then iptables -C FORWARD "${R[@]}" 2>/dev/null || iptables -I FORWARD 1 "${R[@]}"; fi
sysctl -qw "net.ipv4.conf.$TUN_IFACE.forwarding=1"
ip route replace default via "$TUN_GW" dev "$TUN_IFACE" table "$RT_TABLE"
mark "tunnel-on"
echo "tunnel-on via $TUN_GW"
