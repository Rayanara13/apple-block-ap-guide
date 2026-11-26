#!/usr/bin/env bash
# Поднять Wi-Fi точку в режиме M0 (NetworkManager). Изоляция грузится ДО появления точки. Запуск от root.
# Не-NetworkManager системы (hostapd/OpenWrt): см. docs/03-setup-linux.md и docs/04-setup-openwrt.md.
set -euo pipefail
. "$(dirname "$0")/env.sh"; need_root
PW_FILE="$ROOT/secrets/ap_password"
if [ ! -s "$PW_FILE" ]; then
  umask 077; head -c 24 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | head -c 20 > "$PW_FILE"
  echo "Пароль точки сгенерирован и сохранён в $PW_FILE (права 600). В чат/репозиторий не отправляйте."
fi
"$ROOT/scripts/iso_on.sh"
dnsmasq_init
if ! nmcli -t -f NAME con show | grep -qx apple-block-ap; then
  nmcli con add save no type wifi ifname "$AP_IFACE" con-name apple-block-ap autoconnect no ssid "$AP_SSID" \
    802-11-wireless.mode ap 802-11-wireless.band bg 802-11-wireless.channel "$AP_CHANNEL" \
    wifi-sec.key-mgmt wpa-psk wifi-sec.proto rsn wifi-sec.pairwise ccmp wifi-sec.group ccmp wifi-sec.psk "$(cat "$PW_FILE")" \
    ipv4.method manual ipv4.addresses "$AP_IP/$AP_PREFIX" ipv4.never-default yes ipv4.ignore-auto-dns yes ipv6.method disabled >/dev/null
fi
# страж: метод должен быть manual, иначе NM включит свой NAT и dnsmasq (режим shared)
[ "$(nmcli -g ipv4.method con show apple-block-ap)" = manual ] || { echo "FATAL: ipv4.method не manual" >&2; nmcli con delete apple-block-ap; exit 1; }
nmcli -t -f NAME con show --active | grep -qx apple-block-ap || nmcli con up apple-block-ap
"$ROOT/scripts/iso_on.sh"      # повторно: NM мог сбросить sysctl
dnsmasq_restart
systemctl restart apple-block-ap-captive.service 2>/dev/null || true
mark "ap-up-m0"
echo "AP up: $(iw dev "$AP_IFACE" info | grep -E 'ssid|type|channel' | xargs)"
