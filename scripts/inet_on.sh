#!/usr/bin/env bash
# M1: полный IPv4-интернет для клиентов точки через WAN_IFACE (NAT). Запуск от root.
# Откат: inet_off.sh. Для M2 включайте apple_block_on.sh РАНЬШЕ (см. mode.sh).
set -euo pipefail
. "$(dirname "$0")/env.sh"; need_root
nft list table inet apple_ap_iso >/dev/null 2>&1 || { echo "Сначала iso_on.sh / up.sh" >&2; exit 1; }
# назначения, которые остаются закрытыми: LAN, Docker, Tailscale/CGNAT, link-local, loopback, fake-IP sing-box, multicast
PRIV="10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16, 100.64.0.0/10, 169.254.0.0/16, 127.0.0.0/8, 198.18.0.0/15, 224.0.0.0/4, 240.0.0.0/4, 0.0.0.0/8"
GW=$(ip route show default dev "$WAN_IFACE" | awk '{print $3; exit}'); [ -n "$GW" ] || { echo "Нет default-маршрута на $WAN_IFACE" >&2; exit 1; }
if ! nft list chain inet apple_ap_iso c_pre | grep -q allow_inet; then
  nft insert rule inet apple_ap_iso c_pre iifname "$AP_IFACE" ip saddr "$AP_NET" ip daddr != "{ $PRIV }" counter meta mark set "$FWMARK" accept comment allow_inet
  nft insert rule inet apple_ap_iso c_fwd oifname "$AP_IFACE" iifname "$WAN_IFACE" ip daddr "$AP_NET" counter accept comment fwd_inet_reply
  nft insert rule inet apple_ap_iso c_fwd iifname "$AP_IFACE" oifname "$WAN_IFACE" ip saddr "$AP_NET" meta mark and "$FWMASK" == "$FWMARK" counter accept comment fwd_inet
fi
nft list table ip apple_ap_nat >/dev/null 2>&1 && nft delete table ip apple_ap_nat
nft add table ip apple_ap_nat
nft add chain ip apple_ap_nat post '{ type nat hook postrouting priority srcnat; policy accept; }'
nft add rule ip apple_ap_nat post oifname "$WAN_IFACE" ip saddr "$AP_NET" meta mark and "$FWMASK" == "$FWMARK" counter masquerade comment inet_masq
# пометка ОТВЕТОВ: иначе rp_filter на WAN отбрасывает ответы (policy routing sing-box/Tailscale ломает проверку обратного пути)
nft list table ip apple_ap_rpl >/dev/null 2>&1 && nft delete table ip apple_ap_rpl
nft add table ip apple_ap_rpl
nft add chain ip apple_ap_rpl pre '{ type filter hook prerouting priority mangle; policy accept; }'
nft add rule ip apple_ap_rpl pre iifname "$WAN_IFACE" ct state established,related ct original ip saddr "$AP_NET" counter meta mark set "$FWMARK" comment inet_reply_mark
ip route flush table "$RT_TABLE" 2>/dev/null || true
ip route add default via "$GW" dev "$WAN_IFACE" table "$RT_TABLE"
ip route add "$AP_NET" dev "$AP_IFACE" table "$RT_TABLE"   # для строгого rp_filter на AP-интерфейсе
ip rule show | grep -q "fwmark $FWMARK/$FWMASK" || ip rule add iif "$AP_IFACE" fwmark "$FWMARK/$FWMASK" priority "$RULE_PRIO" lookup "$RT_TABLE"
# iptables-nft FORWARD (ufw/Docker ставят policy DROP): узкое разрешение по метке
RULE=(-i "$AP_IFACE" -o "$WAN_IFACE" -s "$AP_NET" -m mark --mark "$FWMARK/$FWMASK" -m comment --comment apple-ap-inet -j ACCEPT)
if command -v iptables >/dev/null; then iptables -C FORWARD "${RULE[@]}" 2>/dev/null || iptables -I FORWARD 1 "${RULE[@]}"; fi
sysctl -qw "net.ipv4.conf.$AP_IFACE.forwarding=1"
# DNS: настоящий апстрим вместо sinkhole
dnsmasq_init
sed -i "s|^address=/#/$AP_IP|#INET address=/#/$AP_IP|" "$DNSMASQ_CONF"
grep -q "# inet-begin" "$DNSMASQ_CONF" || printf '# inet-begin\nserver=%s\nserver=%s\n# inet-end\n' "$UPSTREAM_DNS1" "$UPSTREAM_DNS2" >> "$DNSMASQ_CONF"
dnsmasq_restart
mark "inet-open"
echo "inet-on gw=$GW"
