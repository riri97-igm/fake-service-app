#!/bin/bash

sudo apt update -y
sudo apt-get install unzip curl -y
curl -LO https://github.com/nicholasjackson/fake-service/releases/download/v0.26.2/fake_service_linux_amd64.zip
unzip fake_service_linux_amd64.zip
sudo mv fake-service /usr/bin/fake_service
sudo chmod 755 /usr/bin/fake_service
sudo chown ubuntu:ubuntu /usr/bin/fake_service

sudo tee /usr/lib/systemd/system/statement.service > /dev/null <<EOF
[Unit]
Description=Statement Service
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
Environment="LISTEN_ADDR=0.0.0.0:8083"
Environment="NAME=statement-svc"
Environment="MESSAGE=HelloCloudBank | Retail Banking | statement-svc"
ExecStart=/usr/bin/fake_service
User=ubuntu
Group=ubuntu
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable statement.service
sudo systemctl start statement.service