---
title: "rp_filter и пометка ответов"
description: "rp_filter и пометка ответов"
lang: ru
---

# rp_filter и пометка ответов

## Симптом
После включения NAT (`inet_on.sh`) клиент отправляет запросы, на WAN приходят ответы (видно в `tcpdump`), но **до клиента они не доходят**. В `nft`-счётчиках исходящие пакеты растут, а входящие — нет.

## Причина
`rp_filter` (проверка обратного пути) на WAN-интерфейсе отбрасывает ответы: на хосте есть policy routing (sing-box `auto_route`, Tailscale, Docker и т.п.), и маршрут к адресу назначения ответа (после de-NAT — клиент в сети точки) по основной таблице не ведёт «обратно» через этот интерфейс.

## Решение (реализовано в `inet_on.sh` / `tunnel_on.sh`)
Помечать **ответные пакеты** той же меткой, что и исходящие, чтобы они попали в ту же таблицу маршрутов:
```
table ip apple_ap_rpl {
  chain pre { type filter hook prerouting priority mangle;
    iifname "<WAN_IFACE>" ct state established,related ct original ip saddr <AP_NET> meta mark set <FWMARK> }
}
```
- Аналогичное правило для `TUN_IFACE` (`tun_reply_mark`).
- Дополнительно: в таблицу `RT_TABLE` добавлен маршрут `<AP_NET> dev <AP_IFACE>` — для строгого `rp_filter` на AP-интерфейсе.
- Альтернатива (грубее): ослабить `rp_filter` на WAN (`sysctl net.ipv4.conf.<WAN>.rp_filter=2`) — затрагивает весь хост, поэтому мы так не делаем.

## Диагностика
```bash
sudo tcpdump -ni <WAN_IFACE> host 1.1.1.1            # ответы приходят?
sudo tcpdump -ni <AP_IFACE> host 1.1.1.1             # доходят до AP?
sudo nft list table ip apple_ap_rpl                  # растёт ли счётчик inet_reply_mark
sysctl net.ipv4.conf.all.rp_filter net.ipv4.conf.<WAN_IFACE>.rp_filter
nstat -az | grep -i IPReversePathFilter              # счётчик отбросов rp_filter (если доступен)
```
