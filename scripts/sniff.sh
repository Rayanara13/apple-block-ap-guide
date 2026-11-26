#!/usr/bin/env bash
# Наблюдение за новым клиентом точки: аренды DHCP, DNS-запросы, сброшенные попытки выхода. Usage: scripts/sniff.sh [client_ip]
. "$(dirname "$0")/env.sh"
F="${1:-}"
echo "== аренды"; cat "$STATE_DIR/logs/dnsmasq.leases" 2>/dev/null
echo "== живой вывод (Ctrl-C — стоп)"
( sudo tail -n0 -F "$STATE_DIR/logs/dnsmasq.log" | grep --line-buffered -E "DHCPACK|DHCPDISCOVER|query\[" | grep --line-buffered -E "${F:-.}" | sed 's/^/DNS  /' ) &
( sudo journalctl -k -f -n0 -o cat | grep --line-buffered -E 'APAP-OUT|APL-' | grep --line-buffered -E "SRC=${F:-}" | sed -E 's/.*(APAP-OUT|APL-[A-Z]+) .*(SRC=[0-9.]+) DST=([0-9.]+).*PROTO=([A-Z]+).*/DROP \1 \2 DST=\3 \4/' ) &
wait
