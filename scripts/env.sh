#!/usr/bin/env bash
# Общая библиотека: загружает .env, проверяет значения, даёт render() и вспомогательные функции.
# Использование: . "$(dirname "$0")/env.sh"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
[ -f "$ROOT/.env" ] || { echo "Нет $ROOT/.env — скопируйте .env.example в .env и заполните." >&2; exit 1; }
set -a; . "$ROOT/.env"; set +a
for v in AP_IFACE WAN_IFACE AP_IP AP_NET AP_PREFIX AP_SSID AP_CHANNEL DHCP_FROM DHCP_TO TUN_IFACE TUN_GW FWMARK FWMASK RT_TABLE RULE_PRIO BLACKHOLE_PRIO UPSTREAM_DNS1 UPSTREAM_DNS2; do
  val="${!v:-}"
  case "$val" in ''|'<'*) echo "В .env не задано значение $v" >&2; exit 1;; esac
done
case "$STATE_DIR" in /*) ;; *) STATE_DIR="$ROOT/${STATE_DIR#./}";; esac
export STATE_DIR ROOT
AP_BCAST="${AP_IP%.*}.255"   # предполагается /24
mkdir -p "$STATE_DIR/logs" "$STATE_DIR/pcap" "$STATE_DIR/backup" "$ROOT/secrets"
DNSMASQ_CONF="$STATE_DIR/dnsmasq.conf"
DNSMASQ_UNIT=apple-block-ap-dnsmasq.service
# список из data/*.txt -> "a, b, c" (комментарии и пустые строки пропускаются)
list_csv() { grep -v -E '^\s*(#|$)' "$1" | paste -sd, - | sed 's/,/, /g'; }
# подстановка @VAR@ в шаблон (stdout)
render() {
  sed -e "s|@AP_IFACE@|$AP_IFACE|g" -e "s|@WAN_IFACE@|$WAN_IFACE|g" -e "s|@AP_IP@|$AP_IP|g" \
      -e "s|@AP_NET@|$AP_NET|g" -e "s|@AP_BCAST@|$AP_BCAST|g" -e "s|@DHCP_FROM@|$DHCP_FROM|g" \
      -e "s|@DHCP_TO@|$DHCP_TO|g" -e "s|@STATE_DIR@|$STATE_DIR|g" -e "s|@ROOT@|$ROOT|g" "$1"
}
need_root() { [ "$(id -u)" = 0 ] || { echo "Запустите через sudo." >&2; exit 1; }; }
mark() { printf '%s\t%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$1" >> "$STATE_DIR/scenarios.log"; }
dnsmasq_restart() { systemctl restart "$DNSMASQ_UNIT"; }
# dnsmasq.conf из шаблона, если его ещё нет
dnsmasq_init() { [ -f "$DNSMASQ_CONF" ] || render "$ROOT/configs/dnsmasq.conf.tpl" > "$DNSMASQ_CONF"; }
