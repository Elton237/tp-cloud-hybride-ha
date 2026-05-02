#!/bin/bash
# Mise à jour et installation des dépendances
sudo apt-get update
sudo apt-get install -y gnupg curl

# Ajout des dépôts Pritunl
sudo tee /etc/apt/sources.list.d/pritunl.list << EOF
deb https://repo.pritunl.com/stable/apt jammy main
EOF

# Ajout des clés GPG avec une méthode plus robuste
sudo apt-key adv --keyserver hkp://keyserver.ubuntu.com --recv 7568D9BB

sudo apt-get update
sudo apt-get install -y pritunl
sudo systemctl start pritunl
sudo systemctl enable pritunl

# --- Configuration DuckDNS ---
DUCKDNS_DOMAIN="elton-vpn-aws"
DUCKDNS_TOKEN="60067e7d-5108-489d-90d0-976361e8dfbd"

# Mise à jour immédiate de l'IP (DuckDNS verra l'IP de ton NAT Gateway)
curl -k "https://www.duckdns.org/update?domains=$DUCKDNS_DOMAIN&token=$DUCKDNS_TOKEN&verbose=true"

# Tâche Cron pour garder l'IP à jour
(crontab -l 2>/dev/null; echo "*/5 * * * * curl -k \"https://www.duckdns.org/update?domains=$DUCKDNS_DOMAIN&token=$DUCKDNS_TOKEN\" >/dev/null 2>&1") | crontab -