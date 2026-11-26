#!/usr/bin/env bash
# Запись pcap на интерфейсе точки: sudo scripts/capture.sh start|stop|status
. "$(dirname "$0")/env.sh"
case "${1:-status}" in
  start) sudo systemctl start apple-block-ap-capture.service; mark "capture-start" ;;
  stop)  mark "capture-stop"; sudo systemctl stop apple-block-ap-capture.service ;;
  *)     systemctl status --no-pager apple-block-ap-capture.service | head -5; ls -la "$STATE_DIR/pcap" ;;
esac
