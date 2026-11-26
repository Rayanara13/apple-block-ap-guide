# Режим M0 «жёсткая изоляция»: клиенты видят только точку (DHCP, DNS, captive на :80). Наружу — ничего.
# Шаблон: плейсхолдеры вида @ИМЯ@ подставляются скриптами из .env (scripts/env.sh, функция render).
table inet apple_ap_iso {
  chain c_pre {
    type filter hook prerouting priority -300; policy accept;
    iifname "@AP_IFACE@" meta nfproto ipv6 limit rate 10/second burst 20 packets log prefix "APAP-V6 " level info
    iifname "@AP_IFACE@" meta nfproto ipv6 counter drop comment "v6_from_ap"
    iifname "@AP_IFACE@" ip daddr { @AP_IP@, 255.255.255.255 } counter accept comment "to_ap_local"
    iifname "@AP_IFACE@" ip daddr { 224.0.0.0/4, @AP_BCAST@ } counter drop comment "mcast_bcast"
    iifname "@AP_IFACE@" limit rate 20/second burst 50 packets log prefix "APAP-OUT " level info
    iifname "@AP_IFACE@" counter drop comment "egress_attempts"
  }
  chain c_fwd {
    type filter hook forward priority -300; policy accept;
    iifname "@AP_IFACE@" counter drop comment "fwd_from_ap"
    oifname "@AP_IFACE@" counter drop comment "fwd_to_ap"
  }
  chain c_in {
    type filter hook input priority -300; policy accept;
    iifname "@AP_IFACE@" udp dport 67 counter accept comment "dhcp"
    iifname "@AP_IFACE@" ip daddr @AP_IP@ udp dport 53 counter accept comment "dns_udp"
    iifname "@AP_IFACE@" ip daddr @AP_IP@ tcp dport 53 counter accept comment "dns_tcp"
    iifname "@AP_IFACE@" ip daddr @AP_IP@ tcp dport 80 counter accept comment "captive_http"
    iifname "@AP_IFACE@" limit rate 20/second burst 50 packets log prefix "APAP-IN " level info
    iifname "@AP_IFACE@" counter drop comment "input_dropped"
  }
  chain c_out {
    type filter hook output priority -300; policy accept;
    oifname "@AP_IFACE@" udp sport { 53, 67 } counter accept comment "dns_dhcp_replies"
    oifname "@AP_IFACE@" tcp sport { 53, 80 } counter accept comment "dns_http_replies"
    oifname "@AP_IFACE@" counter drop comment "host_to_ap_other"
  }
}
