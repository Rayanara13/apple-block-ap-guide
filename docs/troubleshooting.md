---
title: "Если что-то не работает"
description: "Если что-то не работает"
lang: ru
---

# Если что-то не работает

## На iPhone пишет «нет интернета»
Частая причина — блок Apple сломал проверки доступности iOS ([captive-портал](layers/captive-portal.md)).
1. Проверьте с компьютера, подключённого к точке:
   ```bash
   dig +short @10.77.0.1 captive.apple.com        # должно быть 10.77.0.1
   dig +short @10.77.0.1 apple.com                # должно быть 10.77.0.1, не NXDOMAIN
   dig @10.77.0.1 captive.apple.com HTTPS | grep status   # NOERROR (NODATA), а не NXDOMAIN
   curl -s http://10.77.0.1/                       # <HTML>...Success...
   ping -c2 10.77.0.1                              # отвечает
   ```
2. Если `apple.com` даёт NXDOMAIN — вы используете `address=/apple.com/` вместо `host-record`: пересоздайте блок `sudo scripts/apple_block_on.sh`.
3. На iPhone: «Забыть сеть», подключиться заново, выключить VPN и «Частный узел iCloud» для этой сети.
4. Смотрите `state/logs/http80.jsonl`: приходят ли проверочные запросы.
5. Смотрите `journalctl -k | grep APAP-OUT` — нет ли сбросов трафика самого клиента к легитимным адресам.

## Интернет работает только с VPN
- Прямой путь клиента ломается: проверьте DNS (см. выше), `forwarding=1`, пометку ответов ([rp_filter](layers/rp-filter.md)), `iptables -S FORWARD | grep apple-ap`.
- Если VPN на устройстве работает, а без него «нет интернета» — это, как правило, проверки iOS (пункт выше), а не канал.
- Помните: внутри VPN клиента Apple-трафик **не виден и не режется** ([ограничения](limitations.md)). Для чистого замера VPN на клиенте выключайте.

## Провайдер блокирует Telegram (и другие сервисы)
На прямом кабеле SYN уходит, ответа нет — блокировка у провайдера, не у точки. Решение — режим **M3** (туннель) и проверка fail-closed. См. [туннель](layers/tunnel-failclosed.md). Если и через туннель не открывается — проверяйте сам туннель с хоста: `curl --interface <TUN_IFACE> https://web.telegram.org -m5`.

## Клиент подключился, но нет адреса
```bash
sudo systemctl status apple-block-ap-dnsmasq
sudo tail -f state/logs/dnsmasq.log | grep DHCP
sudo nft list chain inet apple_ap_iso c_in | grep dhcp      # правило dhcp на месте и растёт
```
Если запущен системный dnsmasq/systemd-resolved на :53 или :67, возможен конфликт портов: `sudo ss -lunp | grep -E ':53|:67'`.

## Скрипт `up.sh` падает с «ipv4.method не manual»
NetworkManager включил режим `shared` (NAT + свой dnsmasq). Профиль AP создаётся с `ipv4.method manual`; не создавайте точку через графический «Hotspot» NetworkManager.

## Не доходят ответы после NAT
См. [rp_filter](layers/rp-filter.md).

## Часть сайтов не открывается в M2
Вероятно, блок общих CDN: смотрите `journalctl -k | grep APL-CDN`, удалите нужный адрес из `data/cdn_seen_v4.txt` и перезапустите `scripts/apple_block_on.sh`; подождите истечения таймаута (2 часа) либо `sudo nft flush set ip apple_ap_block apple_cdn`.

## Телефон «видит» Apple, хотя блок включён
См. [ограничения и обходы](limitations.md): сотовая связь, VPN, Private Relay, DoH на неизвестном адресе, жёстко прошитые адреса вне списков.
