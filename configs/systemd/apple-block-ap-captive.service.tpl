[Unit]
Description=Captive-check "Success" responder on the AP address only
After=network.target

[Service]
Environment=AP_IP=@AP_IP@
Environment=LOG_FILE=@STATE_DIR@/logs/http80.jsonl
ExecStart=/usr/bin/python3 @ROOT@/scripts/captive_ok.py
Restart=on-failure

[Install]
WantedBy=multi-user.target
