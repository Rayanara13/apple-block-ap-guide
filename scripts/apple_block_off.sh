#!/usr/bin/env bash
# Снять блок Apple (интернет, если он был открыт, остаётся). Запуск от root.
. "$(dirname "$0")/env.sh"; need_root
nft delete table ip apple_ap_block 2>/dev/null
for c in c_in c_out; do for h in $(nft -a list chain inet apple_ap_iso "$c" 2>/dev/null | awk '/gw_icmp/{print $NF}'); do nft delete rule inet apple_ap_iso "$c" handle "$h"; done; done
[ -f "$DNSMASQ_CONF" ] && sed -i '/# apple-begin/,/# apple-end/d' "$DNSMASQ_CONF"
dnsmasq_restart
mark "apple-block-off"
echo "apple-block-off"
