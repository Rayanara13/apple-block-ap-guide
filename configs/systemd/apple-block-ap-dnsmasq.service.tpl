[Unit]
Description=dnsmasq for the Apple-block Wi-Fi AP (AP interface only)
After=network.target

[Service]
ExecStart=/usr/sbin/dnsmasq --keep-in-foreground --conf-file=@STATE_DIR@/dnsmasq.conf
Restart=on-failure

[Install]
WantedBy=multi-user.target
