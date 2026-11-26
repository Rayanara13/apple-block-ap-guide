#!/usr/bin/env bash
# Откат inet_on.sh: назад в M0 (изоляция + sinkhole-DNS). Запуск от root.
. "$(dirname "$0")/env.sh"; need_root
# 1) сначала закрываем выход
for c in c_pre c_fwd; do for h in $(nft -a list chain inet apple_ap_iso "$c" 2>/dev/null | awk '/allow_inet|fwd_inet/{print $NF}'); do nft delete rule inet apple_ap_iso "$c" handle "$h"; done; done
sysctl -qw "net.ipv4.conf.$AP_IFACE.forwarding=0"
# 2) потом убираем остальное
ip rule del iif "$AP_IFACE" fwmark "$FWMARK/$FWMASK" priority "$RULE_PRIO" 2>/dev/null
ip route flush table "$RT_TABLE" 2>/dev/null
nft delete table ip apple_ap_nat 2>/dev/null
nft delete table ip apple_ap_rpl 2>/dev/null
if command -v iptables >/dev/null; then
  while R=$(iptables -S FORWARD | grep -E 'apple-ap-(inet|tun)' | head -1) && [ -n "$R" ]; do iptables -D FORWARD ${R#-A FORWARD }; done
fi
sed -i '/# inet-begin/,/# inet-end/d' "$DNSMASQ_CONF"
sed -i "s|^#INET address=/#/$AP_IP|address=/#/$AP_IP|" "$DNSMASQ_CONF"
command -v conntrack >/dev/null && conntrack -D -s "$AP_NET" >/dev/null 2>&1 || true
dnsmasq_restart
mark "inet-closed"
echo "inet-off"
