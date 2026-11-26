---
title: "Слой DNS: блокировка имён Apple"
description: "Слой DNS: блокировка имён Apple"
lang: ru
---

# Слой DNS: блокировка имён Apple

## Идея
Клиенты ходят на DNS-сервер точки (отдельный `dnsmasq` только на AP-интерфейсе). Для зон Apple сервер возвращает **NXDOMAIN** — клиент не узнаёт адрес и не может соединиться. IP-блок ([ip-blocks](ip-blocks.md)) страхует случаи, когда адрес прошит в приложении или получен мимо нашего DNS.

## Список зон
Файл [`data/apple_domains.txt`](../../data/apple_domains.txt): `apple.com`, `icloud.com`, `icloud.com.cn`, `icloud-content.com`, `me.com`, `mac.com`, `mzstatic.com`, `itunes.com`, `cdn-apple.com`, `apple-dns.net`, `aaplimg.com`, `apple-cloudkit.com`, `apple-livephotoskit.com`, `apple.news`, `apple.co`, `appstore.com`, `apple-mapkit.com`, `applemusic.com`, TLD `.apple`, `apzones.com`, часть CDN-зон (`*.akadns.net`, `edgekey.net`, `edgesuite.net`, `akamaized.net` с Apple-именами) и `resolver.arpa` (DDR).

Скрипт `apple_block_on.sh` превращает каждую строку в `address=/зона/` (без адреса). Для dnsmasq это NXDOMAIN **для всех типов записей** и всех поддоменов.

## Критически важный нюанс: проверочные имена
`address=/apple.com/` делает NXDOMAIN и для `apple.com`, и для запроса типа **HTTPS (type 65)** к `captive.apple.com`. Из-за этого iOS считала имя несуществующим и показывала «нет интернета». Решение: проверочные имена отвечаются **локально** через `host-record` (одна A-запись = адрес точки), не через `address=`. Для остальных типов (HTTPS, AAAA) `host-record` даёт NODATA, а не NXDOMAIN. Список: [`data/captive_hosts.txt`](../../data/captive_hosts.txt). Подробности — [captive-портал](captive-portal.md).

## Что получается в итоге (фрагмент `dnsmasq.conf`)
```
# apple-begin
address=/icloud.com/
address=/mzstatic.com/
...
host-record=captive.apple.com,10.77.0.1
host-record=apple.com,10.77.0.1
nftset=/apple.com/icloud.com/mzstatic.com/cdn-apple.com/apple-dns.net/aaplimg.com/4#ip#apple_ap_block#apple_dyn
# apple-end
```
(Строка `nftset=` по замыслу наполняет набор `apple_dyn` адресами, которые вернулись по этим доменам. Поскольку эти домены отвечаются локально, в стенде набор по факту не наполнялся; он нужен, если вы захотите пропускать часть имён Apple для анализа.)

## Режимы DNS
- **M0**: `address=/#/<AP_IP>` — **все** имена → адрес точки (AAAA без данных). Ничего наружу не уходит.
- **M1–M3**: sinkhole закомментирован, апстрим `UPSTREAM_DNS1/2`. В M3 запросы апстрима идут по маршрутам хоста (через туннель, если он так настроен).

## Как дополнять список
1. Включите логирование (`log-queries=extra`), посмотрите `state/logs/dnsmasq.log` на имена, содержащие `apple`, `icloud`, `mzstatic`, `aaplimg`.
2. Добавьте зону в `data/apple_domains.txt`, затем `sudo scripts/apple_block_on.sh` (идемпотентен).
3. Учитывайте CNAME-цепочки: Apple-имена бывают через Akamai/Fastly; блокируйте по цепочке имён, а не по адресам CDN.
