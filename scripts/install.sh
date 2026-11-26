#!/usr/bin/env bash
# Установка systemd-юнитов (dnsmasq, captive, capture) из шаблонов. Запуск от root. Зависимости: nftables, dnsmasq, iproute2, python3, tcpdump/dumpcap, NetworkManager (для up.sh).
set -euo pipefail
. "$(dirname "$0")/env.sh"; need_root
for t in "$ROOT"/configs/systemd/*.service.tpl; do
  n=$(basename "$t" .tpl); render "$t" > "/etc/systemd/system/$n"; echo "установлен $n"
done
systemctl daemon-reload
dnsmasq_init
systemctl enable --now apple-block-ap-dnsmasq.service apple-block-ap-captive.service
echo "Юниты установлены. capture запускается отдельно: sudo scripts/capture.sh start"
