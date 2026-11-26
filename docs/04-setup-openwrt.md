---
title: "OpenWrt / GL.iNet — заметки (НЕ ПРОВЕРЕНО)"
description: "OpenWrt / GL.iNet — заметки (НЕ ПРОВЕРЕНО)"
lang: ru
---

# OpenWrt / GL.iNet — заметки (НЕ ПРОВЕРЕНО)

> **Статус: не проверено.** Здесь только план и отличия от Linux-сценария. Скрипты `scripts/` рассчитаны на bash и NetworkManager и на OpenWrt «как есть» не запустятся (на OpenWrt по умолчанию ash/busybox, fw4 и `uci`).

## Что понадобится
- OpenWrt 22.03+ с **fw4/nftables**.
- Пакеты: `dnsmasq-full` (с nftset; заменяет стандартный `dnsmasq`), `nftables`/`kmod-nft-*` (обычно уже есть), `ip-full`, `curl`, `ca-bundle`, `tcpdump`; для M3 — `sing-box`.
- Отдельный Wi-Fi интерфейс в режиме AP (`wifi-iface` в `/etc/config/wireless`), отдельная сеть/зона для точки.

## Как перенести идеи
1. **Зона и сеть**: создайте зону `apple_ap` (input REJECT, forward REJECT, output ACCEPT) без forwarding в `wan` — это аналог M0.
2. **DNS**: правила dnsmasq из `data/apple_domains.txt`, `data/captive_hosts.txt` положите в `/etc/dnsmasq.d/` или через `uci add_list dhcp.@dnsmasq[0].address=...` и `host-record`. `nftset=` требует таблицы, которую создаёт fw4 (`inet fw4`): используйте набор там либо отдельную таблицу, как в `configs/apple_block.nft.tpl`.
3. **IP-блок**: загрузите содержимое `configs/apple_block.nft.tpl` как отдельный файл (`/etc/nftables.d/` или `include` в fw4) с подставленными списками из `data/`.
4. **Принудительный DNS**: DNAT порта 53 клиентов зоны на адрес роутера (правило fw4 `redirect`).
5. **Режим M1/M2**: forwarding `apple_ap -> wan` + masquerade; блок Apple должен быть загружен раньше.
6. **M3**: sing-box + policy routing аналогично `scripts/tunnel_on.sh` (ip rule по fwmark, отдельная таблица маршрутов).
7. **Flow offloading отключите** (`option flow_offloading '0'`): иначе счётчики и drop для установленных потоков могут не срабатывать.
8. **pcap**: на роутере — на USB-накопитель (`tcpdump -i <iface> -w /mnt/usb/ap.pcap`) либо стримьте на другой хост.

## Ограничения
- Слабые модели (≤ 128 МБ RAM, ≤ 16 МБ flash) плохо подходят: большой набор AS36183 (231 префикс), логирование и sing-box.
- GL.iNet на базе OpenWrt: отключите встроенные VPN/AdGuard/«защиту DNS», иначе они конфликтуют с перехватом DNS.
- Если вы проверите этот сценарий — пришлите PR с рабочими конфигами и пометкой железа/версии (см. [CONTRIBUTING](../CONTRIBUTING.md)).
