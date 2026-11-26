# Блок Apple для режимов M2/M3. Приоритет -310 — раньше изоляции (-300) и раньше conntrack.
# Списки адресов подставляются из data/*.txt (через запятую) скриптом apple_block_on.sh.
table ip apple_ap_block {
  set apple_net { type ipv4_addr; flags interval; auto-merge; elements = { @APPLE_NETS@ } }
  set private_relay { type ipv4_addr; flags interval; auto-merge; elements = { @PRIVATE_RELAY@ } }
  set apple_cdn { type ipv4_addr; flags timeout; timeout 2h; elements = { @CDN_SEEN@ } }
  set apple_dyn { type ipv4_addr; flags timeout; timeout 2h; }
  set doh { type ipv4_addr; elements = { @DOH_IPS@ } }
  chain pre {
    type filter hook prerouting priority -310; policy accept;
    iifname "@AP_IFACE@" ip daddr @apple_net limit rate 5/second log prefix "APL-NET " level info
    iifname "@AP_IFACE@" ip daddr @apple_net counter drop comment "L3_apple_net"
    iifname "@AP_IFACE@" ip daddr @private_relay limit rate 5/second log prefix "APL-PR " level info
    iifname "@AP_IFACE@" ip daddr @private_relay counter drop comment "L3_private_relay"
    iifname "@AP_IFACE@" ip daddr @apple_cdn limit rate 5/second log prefix "APL-CDN " level info
    iifname "@AP_IFACE@" ip daddr @apple_cdn counter drop comment "L3_apple_cdn_seen"
    iifname "@AP_IFACE@" ip daddr @apple_dyn counter drop comment "L3_apple_dns_dyn"
    iifname "@AP_IFACE@" meta l4proto { tcp, udp } th dport 853 limit rate 5/second log prefix "APL-DOT " level info
    iifname "@AP_IFACE@" meta l4proto { tcp, udp } th dport 853 counter drop comment "L2_dot_doq"
    iifname "@AP_IFACE@" ip daddr @doh meta l4proto { tcp, udp } th dport 443 limit rate 5/second log prefix "APL-DOH " level info
    iifname "@AP_IFACE@" ip daddr @doh meta l4proto { tcp, udp } th dport 443 counter drop comment "L2_doh_known"
  }
  chain dns_redir {
    type nat hook prerouting priority dstnat; policy accept;
    iifname "@AP_IFACE@" ip daddr != @AP_IP@ meta l4proto { tcp, udp } th dport 53 counter dnat to @AP_IP@:53 comment "L2_dns_redirect"
  }
}
