#!/bin/bash
set -e

echo "=========================================="
echo "  Node-RED + PostgreSQL + Timescale + Grafana"
echo "=========================================="

# -------------------------------
# Update package index
# -------------------------------
echo "Updating package index..."
sudo apt update

# -------------------------------
# Install lsb-release (needed for codename detection)
# -------------------------------
echo "Installing lsb-release..."
sudo apt install -y lsb-release curl wget gnupg2 ca-certificates lsb-release software-properties-common build-essential

# -------------------------------
# Detect Debian codename
# -------------------------------
CODENAME=$(lsb_release -cs)
echo "Detected Debian version: $CODENAME"

# -------------------------------
# Install Node.js 18 LTS
# -------------------------------
echo "Installing Node.js 18 LTS..."
curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
sudo apt install -y nodejs

echo "Installing Node-RED..."
sudo npm install -g --unsafe-perm node-red

# -------------------------------
# Create Node-RED systemd service
# -------------------------------
echo "Creating Node-RED service..."
NODE_USER=$(logname)
sudo tee /etc/systemd/system/node-red.service > /dev/null <<EOF
[Unit]
Description=Node-RED
After=network.target

[Service]
Type=simple
User=$NODE_USER
ExecStart=/usr/bin/env node-red
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable node-red
sudo systemctl start node-red

# -------------------------------
# Install PostgreSQL 15
# -------------------------------
echo "Installing PostgreSQL 15..."
sudo apt install -y postgresql-15 postgresql-client-15

# -------------------------------
# Install TimescaleDB 2
# -------------------------------
echo "Adding TimescaleDB repository..."
curl -fsSL https://packagecloud.io/timescale/timescaledb/gpgkey | sudo gpg --dearmor -o /usr/share/keyrings/timescaledb.gpg

echo "deb [signed-by=/usr/share/keyrings/timescaledb.gpg] https://packagecloud.io/timescale/timescaledb/debian/ $CODENAME main" | \
sudo tee /etc/apt/sources.list.d/timescaledb.list

sudo apt update
echo "Installing TimescaleDB..."
sudo apt install -y timescaledb-2-postgresql-15

echo "Running timescaledb-tune..."
sudo timescaledb-tune --yes

sudo systemctl restart postgresql

# Enable Timescale extension
echo "Creating TimescaleDB extension in default database..."
sudo -u postgres psql -c "CREATE EXTENSION IF NOT EXISTS timescaledb;"

# -------------------------------
# Install Grafana OSS
# -------------------------------
echo "Adding Grafana repository..."
sudo mkdir -p /etc/apt/keyrings
wget -q -O - https://packages.grafana.com/gpg.key | \
sudo gpg --dearmor -o /etc/apt/keyrings/grafana.gpg

echo "deb [signed-by=/etc/apt/keyrings/grafana.gpg] https://packages.grafana.com/oss/deb stable main" | \
sudo tee /etc/apt/sources.list.d/grafana.list

sudo apt update
echo "Installing Grafana..."
sudo apt install -y grafana

sudo systemctl enable grafana-server
sudo systemctl start grafana-server

# -------------------------------
# Done
# -------------------------------
echo ""
echo "=========================================="
echo " INSTALLATION COMPLETE"
echo "=========================================="
echo ""
echo "Node-RED   : http://<server-ip>:1880"
echo "Grafana    : http://<server-ip>:3000"
echo "PostgreSQL : running locally (port 5432)"
echo ""
echo "Grafana default login: admin / admin"
echo "You should change the password on first login."
echo ""
echo "Node-RED is running as user: $NODE_USER"
echo "You can check status with: sudo systemctl status node-red"
