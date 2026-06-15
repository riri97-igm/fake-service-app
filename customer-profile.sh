#!/bin/bash

sudo apt update -y
sudo apt-get install unzip curl -y
curl -LO https://github.com/nicholasjackson/fake-service/releases/download/v0.26.2/fake_service_linux_amd64.zip
unzip fake_service_linux_amd64.zip
sudo mv fake-service /usr/bin/fake_service
sudo chmod 755 /usr/bin/fake_service
sudo chown ubuntu:ubuntu /usr/bin/fake_service

sudo tee /usr/lib/systemd/system/customer-profile.service > /dev/null <<EOF
[Unit]
Description=Customer Profile Service
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
Environment="LISTEN_ADDR=0.0.0.0:8081"
Environment="UPSTREAM_URIS=http://account.hellocloudbank.com"
Environment="NAME=customer-profile-svc"
Environment="MESSAGE=HelloCloudBank | Retail Banking | customer-profile-svc"
ExecStart=/usr/bin/fake_service
User=ubuntu
Group=ubuntu
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable customer-profile.service
sudo systemctl start customer-profile.service