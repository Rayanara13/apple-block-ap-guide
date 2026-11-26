---
title: "Принудительный DNS: перехват :53, блок DoH/DoT/DoQ, DDR"
description: "Принудительный DNS: перехват :53, блок DoH/DoT/DoQ, DDR"
lang: ru
---

# Принудительный DNS: перехват :53, блок DoH/DoT/DoQ, DDR

Цель — чтобы клиент не мог получить адреса мимо вашего DNS (иначе блок по имени обходится).

| Приём | Как реализовано | Счётчик nft |
|---|---|---|
| Любой DNS на :53 (tcp/udp) к чужому серверу | DNAT на `<AP_IP>:53` (цепочка `dns_redir`, `dstnat`) | `L2_dns_redirect` |
| DNS-over-TLS / DNS-over-QUIC | drop tcp/udp **853** | `L2_dot_doq` |
| DNS-over-HTTPS к известным резолверам | drop tcp/udp **443** к адресам из [`data/doh_resolvers_v4.txt`](../../data/doh_resolvers_v4.txt) | `L2_doh_known` |
| DDR (автообнаружение шифрованного DNS) | зона `resolver.arpa` → NXDOMAIN | — |
| Private Relay (`mask.icloud.com`, `mask-h2`, `mask-api`) | NXDOMAIN (зона `icloud.com`) + блок AS36183 ([ip-blocks](ip-blocks.md)) | `L3_private_relay` |

## Нюансы
- Перехват :53 работает только когда выход разрешён (в M0 DNS на чужие адреса просто дропается в `c_pre`).
- Список DoH — **неполный**: у клиента может быть DoH на адресе, которого в списке нет, или DoH по имени. Расширяйте список; для имён используйте SNI-анализ pcap. Обход невозможно закрыть полностью — см. [ограничения](../limitations.md).
- Клиент может спрашивать `_dns.resolver.arpa` и пытаться использовать DDR: NXDOMAIN отключает это.
- Через **iCloud Private Relay**: при NXDOMAIN для `mask.icloud.com` iOS сама отключает Частный узел для этой сети. Если Частный узел включён в настройках сети, на такой сети он ходит на адреса Akamai (AS36183) по QUIC; блок IP закрывает этот путь.

## Проверка
```bash
dig @10.77.0.1 icloud.com | grep status       # NXDOMAIN
dig @10.77.0.1 _dns.resolver.arpa | grep status
# с клиента точки: DNS на чужой адрес должен ответить точка (DNAT):
dig @8.8.8.8 example.com                       # ответит точка, не Google
sudo nft list table ip apple_ap_block | grep -E "L2_"
```
