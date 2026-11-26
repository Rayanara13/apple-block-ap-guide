---
title: "Установка на Linux (мини-ПК, эталонный сценарий)"
description: "Установка на Linux (мини-ПК, эталонный сценарий)"
lang: ru
---

# Установка на Linux (мини-ПК, эталонный сценарий)

> Скрипты в `scripts/` адаптированы из рабочего стенда под переменные `.env`. Они проверены на синтаксис (`bash -n`, `shellcheck`, `nft -c`, `dnsmasq --test`), но **не запускались на реальном железе в таком виде**. Пройдите [проверку](verification.md) после каждого шага.

## 0. Предупреждения
- Скрипты меняют `nftables`, `ip rule`, `sysctl`, `dnsmasq` и (в `up.sh`) NetworkManager. Не запускайте на машине, где важны текущие правила, без бэкапа (`nft list ruleset > backup.nft`, `ip rule > rules.txt`).
- Не используйте рабочий сервер; лучше отдельный мини-ПК.
- Tailscale/Docker/ufw: скрипты не трогают их конфигурацию, а добавляют узкие правила; адреса частных сетей и CGNAT закрыты для клиентов точки (см. `inet_on.sh`).

## 1. Зависимости
Debian/Ubuntu (пример):
```bash
sudo apt install nftables dnsmasq-base iproute2 network-manager tcpdump wireshark-common python3 curl dnsutils iw
# dumpcap — из пакета wireshark-common (выберите «разрешить» для не-root). conntrack (необязательно): sudo apt install conntrack
sudo systemctl disable --now dnsmasq 2>/dev/null   # системный dnsmasq не нужен: у нас свой отдельный экземпляр
```
Проверка сборки dnsmasq: `dnsmasq --version | grep -i nftset` (должно быть `nftset`, а не `no-nftset`).

## 2. Конфигурация
```bash
git clone <URL-репозитория> && cd apple-block-ap-guide
cp .env.example .env
nano .env     # AP_IFACE, WAN_IFACE обязательно; остальное можно оставить по умолчанию
```
`ip -br link` покажет имена интерфейсов. Сеть по умолчанию — `10.77.0.0/24` (меняйте при необходимости; предполагается маска /24, так как широковещательный адрес вычисляется как `x.x.x.255`).

## 3. Установка служб
```bash
sudo scripts/install.sh
```
Создаются юниты `apple-block-ap-dnsmasq`, `apple-block-ap-captive` (отвечает «Success» на :80) и `apple-block-ap-capture` (pcap, запускается отдельно).

## 4. Поднять точку в режиме M0
```bash
sudo scripts/up.sh
sudo scripts/verify.sh m0
```
- Скрипт сначала загрузит изоляцию (`iso_on.sh`), потом создаст профиль AP в NetworkManager (`ipv4.method manual`: иначе NM включит свой NAT/dnsmasq), поднимет сеть и перезапустит dnsmasq.
- Пароль сети сгенерируется и сохранится в `secrets/ap_password` (права 600, в git не попадает). Подключайте клиентов, введя его с экрана **вашего** компьютера; не отправляйте в чаты.
- Не NetworkManager (hostapd): настройте `hostapd` с WPA2-PSK на `AP_IFACE`, адрес `AP_IP/AP_PREFIX` на интерфейс, затем `sudo scripts/iso_on.sh` и `systemctl restart apple-block-ap-dnsmasq` — остальные шаги те же. Не проверено.

## 5. Запись трафика (по желанию)
```bash
sudo scripts/capture.sh start       # pcap в state/pcap (ротация)
sudo scripts/mark.sh "подключил iPhone"   # метка сценария
```

## 6. Включить интернет с блоком Apple (M2)
```bash
sudo scripts/mode.sh m2             # lockdown -> apple_block_on -> inet_on
sudo scripts/verify.sh m2
```
Блок Apple загружается **раньше**, чем открывается выход (в исходном стенде было наоборот — окно без блока; здесь исправлено, но порядок не проверялся «живым» тестом).

## 7. Туннель (M3, по желанию)
1. Поднимите sing-box (см. образец [`configs/singbox-tun.example.json`](../configs/singbox-tun.example.json), подставьте свои значения; образец не проверялся на вашей версии) — должен появиться интерфейс `tun0`.
2. Убедитесь, что `TUN_GW` в `.env` — адрес «другого конца» TUN (для `198.19.0.1/30` это `198.19.0.2`).
3. `sudo scripts/mode.sh m3`, затем `sudo scripts/verify.sh m3` и **тест fail-closed** из [проверки](verification.md#тест-fail-closed-туннель-упал).

## 8. Вернуться в изоляцию
```bash
sudo scripts/mode.sh m0
sudo scripts/verify.sh m0
```
Дальше: [режимы](modes.md), [проверка](verification.md), [откат](rollback.md).
