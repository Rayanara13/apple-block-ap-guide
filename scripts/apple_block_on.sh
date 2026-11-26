#!/usr/bin/env bash
# Блок Apple: DNS (NXDOMAIN) + принудительный DNS + IP-блок. Работает поверх M0 и M1.
# ВАЖНО: включать ДО открытия выхода (mode.sh m2 так и делает) — иначе есть окно, когда Apple не режется.
# Откат: apple_block_off.sh. Запуск от root.
set -euo pipefail
. "$(dirname "$0")/env.sh"; need_root
nft list table inet apple_ap_iso >/dev/null 2>&1 || { echo "Сначала iso_on.sh / up.sh" >&2; exit 1; }
PRF="$ROOT/data/as36183_v4.txt"
[ -s "$PRF" ] || { echo "Нет $PRF — запустите scripts/update_as36183.sh" >&2; exit 1; }
export APPLE_NETS PRIVATE_RELAY CDN_SEEN DOH_IPS
APPLE_NETS=$(list_csv "$ROOT/data/apple_nets_v4.txt")
PRIVATE_RELAY=$(list_csv "$PRF")
CDN_SEEN=$(list_csv "$ROOT/data/cdn_seen_v4.txt")
DOH_IPS=$(list_csv "$ROOT/data/doh_resolvers_v4.txt")
[ -n "$PRIVATE_RELAY" ] || { echo "Список AS36183 пуст — отказ (fail-closed)" >&2; exit 1; }
nft list table ip apple_ap_block >/dev/null 2>&1 && nft delete table ip apple_ap_block
render "$ROOT/configs/apple_block.nft.tpl" | sed -e "s|@APPLE_NETS@|$APPLE_NETS|" -e "s|@PRIVATE_RELAY@|$PRIVATE_RELAY|" -e "s|@CDN_SEEN@|$CDN_SEEN|" -e "s|@DOH_IPS@|$DOH_IPS|" | nft -f -
# ответ на ping шлюза (iOS пингует шлюз): только на адрес точки
nft list chain inet apple_ap_iso c_in  | grep -q gw_icmp     || nft insert rule inet apple_ap_iso c_in  iifname "$AP_IFACE" ip daddr "$AP_IP" icmp type echo-request counter accept comment gw_icmp
nft list chain inet apple_ap_iso c_out | grep -q gw_icmp_out || nft insert rule inet apple_ap_iso c_out oifname "$AP_IFACE" ip saddr "$AP_IP" icmp type echo-reply counter accept comment gw_icmp_out
# DNS-слой
dnsmasq_init
sed -i '/# apple-begin/,/# apple-end/d' "$DNSMASQ_CONF"
{
  echo "# apple-begin"
  # address=/зона/ без адреса => NXDOMAIN для всех типов записей
  grep -v -E '^\s*(#|$)' "$ROOT/data/apple_domains.txt" | while read -r d; do echo "address=/$d/"; done
  # проверочные имена — host-record (НЕ address=): иначе HTTPS/type65 получает NXDOMAIN и iOS пишет «нет интернета»
  grep -v -E '^\s*(#|$)' "$ROOT/data/captive_hosts.txt" | while read -r h; do echo "host-record=$h,$AP_IP"; done
  echo "nftset=/apple.com/icloud.com/mzstatic.com/cdn-apple.com/apple-dns.net/aaplimg.com/4#ip#apple_ap_block#apple_dyn"
  echo "# apple-end"
} >> "$DNSMASQ_CONF"
dnsmasq_restart
mark "apple-block-on"
echo "apple-block-on"
