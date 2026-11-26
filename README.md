# Apple-block AP — Wi-Fi точка, которая не пускает трафик к Apple

> **Если у вас угнали Apple ID или заблокировали iPhone — начните здесь: [что делать в первые часы](docs/help/README.md).**
> Коротко: ничего не платить, не включать телефон в обычную сеть и не давать ему выйти в интернет — [почему](docs/help/kak-ne-dat-stirat-iphone-udalenno-derzhat-offline.md).

Руководство и набор скриптов для Linux (мини-ПК, OpenWrt — не проверено): Wi-Fi точка, которая даёт клиентам обычный интернет, но **режет весь трафик к Apple** (iCloud, «Локатор»/Find My, APNs, App Store, Private Relay) и подробно логирует попытки. Есть отдельный режим **жёсткой изоляции**: ни одного пакета наружу — для телефона, который мошенники пытаются заблокировать или стереть удалённо.

Для кого: пострадавшие от мошенников с Apple ID и те, кто им помогает; исследователи, которым нужно увидеть, куда «стучится» iPhone; владельцы собственных устройств. *Keywords: apple id stolen, find my, activation lock, iPhone scam, lost mode, remote erase, iCloud lock.*

## Режимы

| Режим | Интернет | Apple | Когда нужен |
|---|---|---|---|
| **M0** жёсткая изоляция | нет | недостижим физически | заблокированный/«чужой» iPhone: команда удалённого стирания не дойдёт |
| M1 интернет напрямую | да | **не режется** | замер «что устройство вообще делает» |
| **M2** интернет + блок Apple | да | режется (DNS + IP) | обычная работа без связи с Apple |
| M3 M2 + туннель | да, через VPS/sing-box | режется до туннеля | если провайдер блокирует часть сервисов (напр. Telegram) |

Подробно: [режимы и порядок включения](docs/modes.md).

## Быстрый старт (Linux, M0 → M2)

```bash
git clone <URL-репозитория> && cd apple-block-ap-guide
cp .env.example .env && nano .env          # AP_IFACE, WAN_IFACE и т.д.
sudo scripts/install.sh                    # systemd-юниты (dnsmasq, captive)
sudo scripts/up.sh                         # точка в режиме M0 (изоляция), пароль сгенерируется в secrets/
sudo scripts/verify.sh m0                  # убедиться: наружу ничего
sudo scripts/mode.sh m2                    # интернет + блок Apple (блок включается РАНЬШЕ выхода)
sudo scripts/verify.sh m2
sudo scripts/mode.sh m0                    # вернуться в полную изоляцию
```

Полная инструкция: [установка на Linux](docs/03-setup-linux.md). Скрипты собраны из рабочего стенда, но **в параметризованном виде не запускались на реальном железе** — проверены только синтаксис (`bash -n`, `shellcheck`, `nft -c`, `dnsmasq --test`). Перед использованием пройдите [проверку](docs/verification.md).

## Документация

[Оглавление](docs/index.md) · [Модель угроз](docs/01-threat-model.md) · [Железо](docs/02-hardware.md) · [Слои защиты](docs/index.md#слои-защиты) · [Проверка](docs/verification.md) · [Если не работает](docs/troubleshooting.md) · [Ограничения и обходы](docs/limitations.md) · [Откат](docs/rollback.md) · [FAQ](docs/faq.md) · [Для пострадавших](docs/help/README.md)

## Важно

Только для **ваших собственных устройств** и сетей. Это не волшебная кнопка: точка не снимает чужую блокировку активации, не возвращает аккаунт и не заменяет Apple, банк и полицию. См. [SECURITY.md](SECURITY.md).

## Лицензия

Код (`scripts/`, `configs/`) — [MIT](LICENSE). Документация (`docs/`, README) — [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/deed.ru).
