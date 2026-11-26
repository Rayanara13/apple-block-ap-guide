#!/usr/bin/env bash
# Обновить data/as36183_v4.txt (IPv4-префиксы AS36183, Private Relay) из публичного RIPEstat. Root не нужен.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; OUT="$ROOT/data/as36183_v4.txt"
TMP=$(mktemp)
curl -fsS -m 30 'https://stat.ripe.net/data/announced-prefixes/data.json?resource=AS36183' | python3 -c '
import sys,json,ipaddress
d=json.load(sys.stdin); n=[ipaddress.ip_network(p["prefix"]) for p in d["data"]["prefixes"]]
for x in ipaddress.collapse_addresses([x for x in n if x.version==4]): print(x)' > "$TMP"
[ -s "$TMP" ] || { echo "пустой ответ — файл не тронут" >&2; exit 1; }
{ echo "# AS36183 (Akamai, адреса Private Relay) — IPv4. Источник: RIPEstat announced-prefixes. Обновлено: $(date -u +%F)"; cat "$TMP"; } > "$OUT"
echo "обновлено: $(grep -vc '^#' "$OUT") префиксов -> $OUT"
