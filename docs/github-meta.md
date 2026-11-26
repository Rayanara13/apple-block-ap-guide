---
title: "Для публикации на GitHub"
description: "Для публикации на GitHub"
lang: ru
---

# Для публикации на GitHub

## Предлагаемое название репозитория
`apple-block-ap-guide`

## Описание (About, до ~350 символов)
Руководство и скрипты: Wi-Fi точка на Linux/OpenWrt, которая даёт интернет, но режет трафик к Apple (iCloud, Find My, APNs), и режим полной изоляции для iPhone, заблокированного мошенниками. Что делать, если угнали Apple ID. Apple ID stolen / Activation Lock / Find My scam — гайд на русском.

## Topics
`apple-id`, `icloud`, `find-my`, `activation-lock`, `iphone`, `scam`, `fraud`, `openwrt`, `dnsmasq`, `nftables`, `sing-box`, `wifi-access-point`, `network-isolation`, `privacy`, `russian`, `guide`

## Настройки репозитория
- Включить **Issues** и **Discussions**; **Security → Private vulnerability reporting** — включить.
- Включить **GitHub Pages** (Settings → Pages → Branch `main`, папка `/docs`), чтобы страницы помощи индексировались поисковиками. Страницы в `docs/help/` написаны под запросы «мошенники украли Apple ID», «iPhone заблокировали через Локатор», «Activation Lock», «привязали к чужому Apple ID».
- Social preview: любая простая картинка с названием.
- Закрепить в README ссылку на `docs/help/README.md` (уже сделано).

## Перед первым push
1. `git status` — убедиться, что нет `.env`, `secrets/`, `state/`, `*.pcap`.
2. Запустить проверку приватности: `git grep -n -I -E "<ваши IP>|<ваш логин>|<MAC>"` по своим личным данным.
3. Проверить ссылки на `support.apple.com` в `docs/help/`: Apple иногда переносит страницы.
4. Заменить в README `<URL-репозитория>`.
