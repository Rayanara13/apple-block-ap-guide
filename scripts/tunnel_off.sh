#!/usr/bin/env bash
# Вернуть выход на прямой кабель (состояние M1/M2). НЕ использовать для M0: он пересоздаёт маршрут через WAN. Для M0 — lockdown.sh.
. "$(dirname "$0")/env.sh"; need_root
GW=$(ip route show default dev "$WAN_IFACE" | awk '{print $3; exit}')
ip route replace default via "$GW" dev "$WAN_IFACE" table "$RT_TABLE"
for h in $(nft -a list chain inet apple_ap_iso c_fwd 2>/dev/null | awk '/fwd_tun/{print $NF}'); do nft delete rule inet apple_ap_iso c_fwd handle "$h"; done
for h in $(nft -a list chain ip apple_ap_nat post 2>/dev/null | awk '/tun_masq/{print $NF}'); do nft delete rule ip apple_ap_nat post handle "$h"; done
for h in $(nft -a list chain ip apple_ap_rpl pre 2>/dev/null | awk '/tun_reply_mark/{print $NF}'); do nft delete rule ip apple_ap_rpl pre handle "$h"; done
if command -v iptables >/dev/null; then while R=$(iptables -S FORWARD | grep apple-ap-tun | head -1) && [ -n "$R" ]; do iptables -D FORWARD ${R#-A FORWARD }; done; fi
mark "tunnel-off"
echo "tunnel-off"
