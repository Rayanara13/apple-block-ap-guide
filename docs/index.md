---
title: "Руководство: Wi-Fi точка с блокировкой Apple и режимом жёсткой изоляции"
description: "Руководство: Wi-Fi точка с блокировкой Apple и режимом жёсткой изоляции"
lang: ru
---

# Руководство: Wi-Fi точка с блокировкой Apple и режимом жёсткой изоляции

Руководство описывает Wi-Fi точку доступа на Linux, которая:
- даёт клиентам обычный интернет и при этом **режет весь трафик к Apple** (DNS, IP, принудительный DNS, DoH/DoT, Private Relay);
- умеет **полную изоляцию** (режим M0) — ни одного пакета наружу, для устройства, до которого не должна дойти команда Apple (например, удалённое стирание);
- подробно логирует попытки обращения к Apple (DNS, nft-счётчики, pcap).

> **Если вы пострадали от мошенников** (угнали Apple ID, заблокировали iPhone) — сначала [страница помощи](help/README.md). Техническая часть ниже не заменяет Apple, банк и полицию.

## Что здесь есть

### Основное
1. [Модель угроз: зачем держать телефон офлайн](01-threat-model.md)
2. [Требования к железу](02-hardware.md)
3. [Установка на Linux (мини-ПК, эталон)](03-setup-linux.md)
4. [OpenWrt / GL.iNet (не проверено)](04-setup-openwrt.md)
5. [Режимы M0–M3 и порядок включения](modes.md)

### Слои защиты
- [DNS-фильтрация](layers/dns.md)
- [Принудительный DNS, DoH/DoT/DoQ, DDR](layers/forced-dns.md)
- [Блокировка по IP: сети Apple, AS36183 (Private Relay), CDN](layers/ip-blocks.md)
- [IPv6](layers/ipv6.md)
- [Captive-портал: чтобы iOS не писал «нет интернета»](layers/captive-portal.md)
- [Выход через туннель и fail-closed](layers/tunnel-failclosed.md)
- [rp_filter и пометка ответов](layers/rp-filter.md)

### Эксплуатация
- [Логи и наблюдение](logging.md)
- [Проверка и приёмка (с командами)](verification.md)
- [Если что-то не работает](troubleshooting.md)
- [Ограничения и обходы](limitations.md)
- [Откат](rollback.md)
- [FAQ](faq.md)

### Для пострадавших
- [Помощь пострадавшим](help/README.md): [угнали Apple ID](help/moshenniki-ukrali-apple-id-chto-delat.md) · [заблокировали через Локатор](help/iphone-zablokirovan-cherez-lokator-trebuyut-dengi.md) · [привязали к чужому Apple ID через бота](help/iphone-privyazan-k-chuzhomu-apple-id-cherez-bota.md) · [Activation Lock](help/activation-lock-blokirovka-aktivatsii-mozhno-li-snyat.md) · [держать офлайн](help/kak-ne-dat-stirat-iphone-udalenno-derzhat-offline.md)

### Для авторов репозитория
- [Настройки GitHub: описание, topics](github-meta.md)

## Статус проверенности
Принципы и правила (nft, dnsmasq, маршрутизация) получены на рабочем стенде (мини-ПК под Linux, NetworkManager, sing-box). Скрипты в этом репозитории — **параметризованная и обобщённая версия**: они прошли проверку синтаксиса (`bash -n`, `shellcheck`, `nft -c`, `dnsmasq --test`), но не запускались на реальном железе в таком виде. Всё, что не проверено, помечено словами «не проверено» в тексте.
