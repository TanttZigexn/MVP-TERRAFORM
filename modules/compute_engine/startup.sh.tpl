#!/bin/bash
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive

apt-get update -qq
apt-get install -y -qq docker.io mysql-server redis-server apt-transport-https ca-certificates gnupg curl
curl -fsSL https://packages.cloud.google.com/apt/doc/apt-key.gpg | gpg --dearmor -o /usr/share/keyrings/cloud.google.gpg
echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" > /etc/apt/sources.list.d/google-cloud-sdk.list
apt-get update -qq
apt-get install -y -qq google-cloud-cli

# ── Docker ────────────────────────────────────────────────────────────
systemctl enable docker
systemctl start docker
if id ubuntu &>/dev/null; then
  usermod -aG docker ubuntu || true
fi
gcloud auth configure-docker ${region}-docker.pkg.dev --quiet

# ── Redis: bind all interfaces ────────────────────────────────────────
sed -i 's/^bind 127.0.0.1.*/bind 0.0.0.0/' /etc/redis/redis.conf
systemctl enable redis-server
systemctl restart redis-server

# ── MySQL: bind all interfaces + create DB/user ───────────────────────
sed -i 's/^bind-address\s*=.*/bind-address = 0.0.0.0/' /etc/mysql/mysql.conf.d/mysqld.cnf
systemctl enable mysql
systemctl restart mysql

%{ if db_name != "" ~}
mysql -e "CREATE DATABASE IF NOT EXISTS \`${db_name}\`;"
%{ endif ~}

%{ if db_username != "" && db_password != "" ~}
mysql -e "CREATE USER IF NOT EXISTS '${db_username}'@'localhost' IDENTIFIED BY '${db_password}';"
mysql -e "ALTER USER '${db_username}'@'localhost' IDENTIFIED BY '${db_password}';"
mysql -e "GRANT ALL PRIVILEGES ON \`${db_name}\`.* TO '${db_username}'@'localhost';"

mysql -e "CREATE USER IF NOT EXISTS '${db_username}'@'%' IDENTIFIED BY '${db_password}';"
mysql -e "ALTER USER '${db_username}'@'%' IDENTIFIED BY '${db_password}';"
mysql -e "GRANT ALL PRIVILEGES ON \`${db_name}\`.* TO '${db_username}'@'%';"

mysql -e "FLUSH PRIVILEGES;"
%{ endif ~}

echo "THE S VM bootstrap done (Docker + MySQL + Redis)"
