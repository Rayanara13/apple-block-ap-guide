[Unit]
Description=pcap capture on the AP interface (rotating)
After=network.target

[Service]
ExecStart=/usr/bin/dumpcap -i @AP_IFACE@ -P -q -b duration:3600 -b filesize:200000 -w @STATE_DIR@/pcap/ap.pcap
Restart=on-failure

[Install]
WantedBy=multi-user.target
