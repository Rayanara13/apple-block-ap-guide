---
title: "Откат и режимы: какой скрипт что делает"
description: "Откат и режимы: какой скрипт что делает"
lang: ru
---

# Откат и режимы: какой скрипт что делает

Все скрипты запускаются от root (`sudo`) из корня репозитория, пишут метку в `state/scenarios.log` и идемпотентны.

| Переход | Команда | Что делает |
|---|---|---|
| Поднять точку в M0 | `scripts/up.sh` | `iso_on.sh`, профиль NM `manual`, dnsmasq-sinkhole, captive |
| M0 → M1 | `scripts/inet_on.sh` | NAT, метка, таблица маршрутов, пометка ответов, FORWARD, DNS-апстрим |
| M1 → M2 | `scripts/apple_block_on.sh` | таблица `apple_ap_block`, DNS-блок, host-record, ICMP шлюза |
| M2 → M3 | `scripts/tunnel_on.sh` | NAT/FORWARD/пометка для TUN, default через TUN в таблице |
| M3 → M2 | `scripts/tunnel_off.sh` | default через WAN, убирает правила TUN |
| M2 → M1 | `scripts/apple_block_off.sh` | убирает блок Apple |
| M1 → M0 | `scripts/inet_off.sh` | убирает выход (сначала правила allow/forward, `forwarding=0`), NAT, таблицу, sinkhole-DNS |
| **Любой → M0 (жёстко)** | `scripts/lockdown.sh` или `scripts/mode.sh m0` | закрыть выход → страховочная таблица → чистка → blackhole |
| Любой режим | `scripts/mode.sh m0\|m1\|m2\|m3` | lockdown и затем включение слоёв в правильном порядке |
| Погасить точку | `scripts/down.sh` | lockdown, удаление профиля AP |

## Правила
- **Для M0 не используйте `tunnel_off.sh`.** Он пересоздаёт маршрут через WAN.
- Откат любого шага не должен открывать выход шире, чем было до шага: после отката смотрите `ip rule` и `nft list ruleset | grep allow_inet`.
- После перехода в M0 всегда выполняйте `sudo scripts/verify.sh m0` и 30-секундный `tcpdump` на аплинке.

## Полное удаление
```bash
sudo scripts/lockdown.sh
sudo nmcli con delete apple-block-ap 2>/dev/null
sudo systemctl disable --now apple-block-ap-dnsmasq apple-block-ap-captive apple-block-ap-capture
sudo rm -f /etc/systemd/system/apple-block-ap-*.service && sudo systemctl daemon-reload
sudo nft delete table inet apple_ap_iso; sudo nft delete table inet apple_ap_lock
sudo ip rule del priority 50 2>/dev/null
rm -rf state secrets        # логи и пароль точки
```
Если в вашей системе были важные правила, сравните с бэкапом (`nft list ruleset`, `ip rule`), сделанным до установки.
