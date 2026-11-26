---
title: "Режимы M0–M3 и порядок включения"
description: "Режимы M0–M3 и порядок включения"
lang: ru
---

# Режимы M0–M3 и порядок включения

| Режим | Команда | Клиенты получают | Apple | Метка в `state/scenarios.log` |
|---|---|---|---|---|
| **M0** жёсткая изоляция | `sudo scripts/mode.sh m0` | DHCP, DNS (всё → адрес точки), страница Success. Наружу — ничего | недостижим физически | `lockdown-m0`, `mode-m0` |
| M1 интернет напрямую | `sudo scripts/mode.sh m1` | полный IPv4-интернет через WAN (NAT) | **не режется** | `inet-open`, `mode-m1` |
| **M2** интернет + блок Apple | `sudo scripts/mode.sh m2` | интернет без Apple | режется: DNS, IP, принудительный DNS | `apple-block-on`, `inet-open`, `mode-m2` |
| M3 M2 + туннель | `sudo scripts/mode.sh m3` | интернет через TUN (sing-box и т.п.) | режется до туннеля | `tunnel-on`, `mode-m3` |

## Как устроено переключение
`mode.sh` **всегда начинает с `lockdown.sh`** (выход закрыт), затем включает слои снизу вверх. Это значит, что переход между режимами на секунды отключает интернет у клиентов, зато не создаёт окна, в котором «старый» режим уже снят, а «новый» ещё не включён.

Порядок включения слоёв (вручную):
```
M0:  iso_on.sh      (или up.sh)                  # нет выхода
M2:  apple_block_on.sh  ->  inet_on.sh           # СНАЧАЛА блок Apple, потом выход
M3:  apple_block_on.sh  ->  inet_on.sh  ->  tunnel_on.sh
M1:  inet_on.sh                                   # Apple не режется
```
> В исходном стенде порядок был обратным (сначала `inet_on`, потом блок Apple) — между ними было окно, когда Apple не резался. В этих скриптах `apple_block_on.sh` не требует открытого интернета и применяется раньше. Такой порядок не проверялся живым тестом на устройстве — проверьте `scripts/verify.sh m2`.

## M0 — жёсткая изоляция (подробно)
Когда нужен: устройство, которому нельзя связываться с Apple (см. [модель угроз](01-threat-model.md)).

Что делает `lockdown.sh` (порядок важен):
1. **Сразу закрывает выход**: удаляет правила `allow_inet`, `fwd_inet*`, `fwd_tun*` из таблицы изоляции; `forwarding=0` на AP-интерфейсе.
2. Ставит независимую **страховочную таблицу** `apple_ap_lock`: в `forward` дропает любой пакет из/в AP-интерфейс (приоритет −500), в `postrouting` — любой пакет с адресом сети точки, уходящий куда-либо, кроме самой точки.
3. Убирает остальное: правила iptables `apple-ap-*`, ip rule по метке, таблицу маршрутов, NAT, пометку ответов, блок Apple; возвращает sinkhole-DNS (все имена → адрес точки).
4. Гарантирует `ip rule … iif <AP_IFACE> blackhole`, IPv6 выключен.

**Не используйте `tunnel_off.sh` для перехода в M0** — он возвращает маршрут через WAN. Для M0 всегда `lockdown.sh` / `mode.sh m0`.

Проверка M0: [`scripts/verify.sh m0`](verification.md#режим-m0) + 30 секунд `tcpdump` на аплинке.

## M1 — интернет напрямую
`inet_on.sh`: метит пакеты клиентов (`allow_inet`), NAT на WAN, пометка ответов ([rp_filter](layers/rp-filter.md)), маршрут в отдельную таблицу, узкое разрешение в `iptables FORWARD`, апстрим DNS (вместо sinkhole). Частные адреса закрыты для клиентов: LAN, Docker, Tailscale/CGNAT (`100.64/10`), link-local, loopback, fake-IP sing-box (`198.18/15`), multicast.

## M2 — интернет + блок Apple
`apple_block_on.sh` добавляет: DNS-блок ([dns](layers/dns.md)), принудительный DNS и блок DoH/DoT ([forced-dns](layers/forced-dns.md)), IP-блок ([ip-blocks](layers/ip-blocks.md)), captive-подмены ([captive-portal](layers/captive-portal.md)), ответ на ping шлюза.

## M3 — туннель
`tunnel_on.sh`: клиентский трафик (кроме Apple, который уже отброшен) идёт через TUN. При падении туннеля — fail-closed: [тунель и fail-closed](layers/tunnel-failclosed.md). Тест падения туннеля в стенде не проводился — выполните его сами.

## Откат
Таблица откатов — в [rollback.md](rollback.md).
