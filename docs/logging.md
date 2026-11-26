---
title: "Логи и наблюдение"
description: "Логи и наблюдение"
lang: ru
---

# Логи и наблюдение

| Что | Где | Как смотреть |
|---|---|---|
| pcap интерфейса точки | `state/pcap/ap_*.pcap` (ротация час/200 МБ) | `sudo scripts/capture.sh start/stop/status`; `tshark -r … -Y dns` |
| DNS-запросы, DHCP | `state/logs/dnsmasq.log`, `dnsmasq.leases` | `scripts/sniff.sh [ip]` |
| Captive-запросы (Host/UA) | `state/logs/http80.jsonl` | `tail -f` |
| Счётчики по слоям | `nft list ruleset` | см. комментарии: `L3_apple_net`, `L3_private_relay`, `L3_apple_cdn_seen`, `L3_apple_dns_dyn`, `L2_dot_doq`, `L2_doh_known`, `L2_dns_redirect`, `egress_attempts`, `v6_from_ap`, `fwd_from_ap`, `LOCK_*`, `gw_icmp` |
| Журнал сброшенных пакетов | `journalctl -k` | префиксы `APL-NET`, `APL-PR`, `APL-CDN`, `APL-DOT`, `APL-DOH`, `APAP-OUT`, `APAP-IN`, `APAP-V6` (лимит скорости 5–20 пакетов/с) |
| Метки сценариев | `state/scenarios.log` | `scripts/mark.sh "что делаю"` |

## Классификация «безопасное / карантин»
Разбивка того, куда стучится устройство, на две корзины:
- **Карантин** — всё, где Apple фигурирует в имени, CNAME, SNI, Host, а также адреса из сетей Apple (17.0.0.0/8 и др.) и AS36183.
- **Безопасное** — остальное (мессенджеры, соцсети, DoH, VPN-сервера и т.д.).
Безымянные адреса общих CDN в «безопасные» записывать нельзя: соседний адрес той же подсети мог отдавать имя Apple (в замере: один из адресов Akamai отдавал SNI `sandbox.itunes.apple.com`).

Имена в TLS (SNI) можно получить из pcap: `tshark -r файл.pcap -Y tls.handshake.type==1 -T fields -e ip.dst -e tls.handshake.extensions_server_name`. У QUIC SNI не всегда виден; используйте DNS-лог и nft-счётчики.

## Практические советы
- Всегда указывайте окно времени среза и часовой пояс; в `tshark` проверяйте год в `frame.time_epoch`.
- Большие pcap режьте по времени (`editcap -A "…" -B "…"`), не разбирайте сотни МБ целиком.
- pcap и DNS-логи содержат личные данные: не публикуйте их.
