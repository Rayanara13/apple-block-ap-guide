# Отдельный dnsmasq только для Wi-Fi точки (НЕ системный).
user=nobody
group=nogroup
port=53
interface=@AP_IFACE@
except-interface=lo
listen-address=@AP_IP@
bind-interfaces
no-resolv
no-hosts
no-poll
domain-needed
# M0: все имена -> адрес точки (AAAA без данных)
address=/#/@AP_IP@
dhcp-authoritative
dhcp-range=@DHCP_FROM@,@DHCP_TO@,255.255.255.0,12h
dhcp-option=3,@AP_IP@
dhcp-option=6,@AP_IP@
dhcp-leasefile=@STATE_DIR@/logs/dnsmasq.leases
pid-file=
log-queries=extra
log-dhcp
log-facility=@STATE_DIR@/logs/dnsmasq.log
