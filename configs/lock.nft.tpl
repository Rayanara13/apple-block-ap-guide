# Страховочный слой для режима M0: независим от apple_ap_iso. Даже при ошибке в нём ни один пересылаемый пакет не уйдёт.
# Имя цепочки «fwd» в nftables зарезервировано, поэтому lk_fwd / lk_post.
table inet apple_ap_lock {
	chain lk_fwd {
		type filter hook forward priority -500; policy accept;
		iifname "@AP_IFACE@" counter drop comment "LOCK_fwd_from_ap"
		oifname "@AP_IFACE@" counter drop comment "LOCK_fwd_to_ap"
	}
	chain lk_post {
		type filter hook postrouting priority 500; policy accept;
		ip saddr @AP_NET@ oifname != "@AP_IFACE@" oifname != "lo" counter drop comment "LOCK_post_ap_src_out"
	}
}
