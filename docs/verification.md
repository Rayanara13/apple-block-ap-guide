---
title: "Проверка и приёмка"
description: "Проверка и приёмка"
lang: ru
---

# Проверка и приёмка

Автоматические проверки: `sudo scripts/verify.sh m0|m2|m3` (читают состояние, ничего не меняют). Ниже — ручные команды и критерии приёмки. Подставьте свои `AP_IFACE`, `WAN_IFACE`, `AP_IP` (в примерах `10.77.0.1`).

## Режим M0
Все пункты должны выполниться **до** подключения чувствительного устройства.
```bash
sudo scripts/verify.sh m0
ip rule | grep blackhole                                    # есть: iif <AP_IFACE> blackhole
ip route get 1.1.1.1 from 10.77.0.50 iif <AP_IFACE>         # ошибка: No route to host / unreachable
ip route get 17.57.146.54 from 10.77.0.50 iif <AP_IFACE>    # то же
sysctl net.ipv4.conf.<AP_IFACE>.forwarding                  # = 0
sysctl net.ipv6.conf.<AP_IFACE>.disable_ipv6                # = 1
sudo nft list table inet apple_ap_lock | grep counter       # LOCK_* = 0 пакетов
sudo nft list chain inet apple_ap_iso c_fwd | grep counter  # fwd_from_ap = 0
curl -s http://10.77.0.1/                                   # Success
dig +short @10.77.0.1 icloud.com                            # 10.77.0.1 (sinkhole)
# 30 секунд: ни одного пакета сети точки на аплинке (и на tun, если есть)
sudo timeout 30 tcpdump -ni <WAN_IFACE> 'net 10.77.0.0/24'
sudo timeout 30 tcpdump -ni <TUN_IFACE> 'net 10.77.0.0/24'
```
Ожидание: tcpdump — «0 packets captured». Счётчик `egress_attempts` растёт, если клиент пытается выйти (это нормально: пакеты дропаются).

## Режим M2/M3 — функциональные проверки
| № | Проверка | Ожидание |
|---|---|---|
| 1 | Обычные сайты/приложения без VPN на клиенте | открываются |
| 2 | Сервисы Apple (iCloud, Локатор, App Store, iMessage, Private Relay, обновления) | недоступны |
| 3 | Счётчики блока растут при попытках клиента: `sudo nft list table ip apple_ap_block \| grep -E "L3_\|L2_"` | `L3_apple_net` > 0 |
| 4 | Apple на аплинке: `sudo timeout 30 tcpdump -ni <WAN_IFACE> 'src net 10.77.0.0/24 and dst net 17.0.0.0/8'` (и на `<TUN_IFACE>`) | 0 пакетов |
| 5 | DNS: `dig @10.77.0.1 icloud.com` | `NXDOMAIN` |
| 6 | `dig +short @10.77.0.1 captive.apple.com` | `10.77.0.1` |
| 7 | `dig @10.77.0.1 _dns.resolver.arpa` | `NXDOMAIN` |
| 8 | `curl -s http://10.77.0.1/` и `curl -s -H 'Host: captive.apple.com' http://10.77.0.1/hotspot-detect.html` | точное тело Success |
| 9 | Пинг шлюза с клиента | отвечает |
| 10 | DNS на чужой сервер: с клиента `dig @8.8.8.8 example.com` | отвечает точка (DNAT) |
| 11 | DoT/DoQ/DoH к известным резолверам: `nc -zv 1.1.1.1 853`, `curl -m5 https://1.1.1.1` с клиента | не проходит |
| 12 | IPv6: пакетов IPv6 из сети точки на аплинке нет | 0 |
| 13 | Клиент не видит LAN/Tailscale/Docker: ping/curl на `192.168.x.x`, `100.x.x.x` | недоступно |
| 14 | iOS не показывает «нет интернета» на Wi-Fi без VPN | надписи нет (проверьте на устройстве вручную) |
| 15 | Блок Apple загружен раньше выхода | `nft list chain ip apple_ap_block pre` показывает `priority -310`; последовательность в `mode.sh m2` |
| 16 | Повторный запуск скриптов не плодит правила | счётчики правил не растут |
| 17 | Откат каждого режима одной командой и метка в `state/scenarios.log` | есть |

В авторском стенде (исходные, непараметризованные скрипты) пункты 1–9 и 11 подтверждены наблюдением; 10, 12, 13, 16, 17 — подтверждены частично или проверены по конструкции правил; пункт 14 подтверждён лишь косвенно; пункт 15 и тест fail-closed ниже в стенде не проверялись. Параметризованные скрипты из этого репозитория пройдите по всем пунктам сами.

## Тест fail-closed (туннель упал)
> Не проверялся в стенде. Выполните до использования M3.
```bash
sudo scripts/mode.sh m3 && sudo scripts/verify.sh m3
# в одном окне:
sudo tcpdump -ni <WAN_IFACE> 'src net 10.77.0.0/24'      # должно оставаться пусто
# в другом: остановить туннель
sudo systemctl stop sing-box        # имя юнита у вас может быть другим
# на клиенте: интернет должен пропасть (а не уйти напрямую)
ip route show table <RT_TABLE>      # маршрута default через TUN уже нет
```
Если на `<WAN_IFACE>` появились пакеты `10.77.0.0/24` — **остановитесь**, выполните `sudo scripts/mode.sh m0` и откройте Issue.

## Что проверять на клиенте (iPhone)
1. Забыть сеть, подключиться заново (VPN выключен, Частный узел iCloud для сети выключен).
2. Safari: `example.com`, любой сайт; приложения без Apple-сервисов.
3. Попробовать Apple-сервисы (App Store, iCloud) — должны быть недоступны.
4. В `state/logs/dnsmasq.log` — видны ли имена `*.apple.com` с ответом NXDOMAIN; в `journalctl -k | grep APL-` — попытки по IP.
