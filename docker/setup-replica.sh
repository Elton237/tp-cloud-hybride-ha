#!/bin/bash
set -e

echo ">>> Arrêt de PostgreSQL pour cloner le Primary..."
pg_ctl stop -D "$PGDATA" || true

echo ">>> Suppression des données locales..."
rm -rf "$PGDATA"/*

echo ">>> Clonage du Primary via pg_basebackup..."
PGPASSWORD=$REPLICATION_PASSWORD pg_basebackup \
  -h $PRIMARY_HOST \
  -p 5432 \
  -U $REPLICATION_USER \
  -D "$PGDATA" \
  -Fp -Xs -P -R

echo ">>> Configuration du mode standby..."
cat >> "$PGDATA/postgresql.auto.conf" <<EOF
primary_conninfo = 'host=$PRIMARY_HOST port=5432 user=$REPLICATION_USER password=$REPLICATION_PASSWORD'
hot_standby = on
EOF

touch "$PGDATA/standby.signal"

echo ">>> Replica prêt."