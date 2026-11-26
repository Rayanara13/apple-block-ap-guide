---
title: "Captive-портал и «reachability»: чтобы iOS не писал «нет интернета»"
description: "Captive-портал и «reachability»: чтобы iOS не писал «нет интернета»"
lang: ru
---

# Captive-портал и «reachability»: чтобы iOS не писал «нет интернета»

Если режет Apple наивно, iPhone может решить, что на сети **нет интернета**, и отключить её/показывать значок без связи — даже если остальной интернет работает. iOS делает несколько проверок:

| Проверка iOS | Что нужно ответить |
|---|---|
| HTTP `captive.apple.com/hotspot-detect.html` (иногда `www.apple.com/library/test/success.html`, `www.appleiphonecell.com` и др.) | HTTP 200 и тело строго `<HTML><HEAD><TITLE>Success</TITLE></HEAD><BODY>Success</BODY></HTML>` |
| DNS-запросы к `apple.com`, `www.apple.com`, `captive.apple.com` (в т.ч. тип HTTPS/65) | адрес точки (A), а не NXDOMAIN; HTTPS/AAAA — NODATA |
| Пинг шлюза | отвечать на ICMP echo к адресу точки |

## Как это сделано
1. **DNS**: `host-record=<имя>,<AP_IP>` для имён из [`data/captive_hosts.txt`](../../data/captive_hosts.txt) (`captive.apple.com`, `apple.com`, `www.apple.com`, `www.appleiphonecell.com`, `www.itools.info`, `www.ibook.info`, `www.airport.us`, `www.thinkdifferent.us`). `host-record` отдаёт NODATA для всех остальных типов — это важно (см. [DNS](dns.md)).
2. **HTTP**: [`scripts/captive_ok.py`](../../scripts/captive_ok.py) слушает **только** `<AP_IP>:80` и на любой метод/путь/Host отдаёт 200 и точное тело Success. Запросы логируются в `state/logs/http80.jsonl` (полезно: видно User-Agent вида `CaptiveNetworkSupport`).
3. **ICMP**: правила `gw_icmp` / `gw_icmp_out` (добавляет `apple_block_on.sh`) отвечают на ping только к `<AP_IP>`.
4. **Настоящие серверы Apple остаются закрыты**: подмена касается только этих имён и только внутри вашей сети.

## Чего не делаем
- Не подменяем HTTPS: сертификат клиентом не принят. Полагаемся на HTTP-проверку; при изменениях в iOS поведение может поменяться — смотрите `http80.jsonl`.
- Не отвечаем Success «для всех»: ответ только на проверочные имена (и на любой Host, если запрос дошёл на `<AP_IP>:80`).

## Если iOS всё равно пишет «нет интернета»
См. [Troubleshooting](../troubleshooting.md#на-iphone-пишет-нет-интернета).

## Замечание о безопасности
Подмена Success **не должна** использоваться в M0 как средство «обмануть телефон» ради обхода — в M0 это просто способ, чтобы iOS не отключала Wi-Fi и мы могли наблюдать DNS.
