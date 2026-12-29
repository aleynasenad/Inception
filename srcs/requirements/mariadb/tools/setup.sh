#!/bin/sh

set -e

DATADIR="/var/lib/mysql"
SOCKET="/run/mysqld/mysqld.sock"

echo "[MariaDB] Starting setup..."

MYSQL_ROOT_PASSWORD=$(cat /run/secrets/db_root_password)
MYSQL_PASSWORD=$(cat /run/secrets/db_password)

: "${MYSQL_DATABASE:?MYSQL_DATABASE is not set}"
: "${MYSQL_USER:?MYSQL_USER is not set}"

mkdir -p /run/mysqld
chown -R mysql:mysql /run/mysqld
chown -R mysql:mysql "$DATADIR"

if [ ! -d "$DATADIR/mysql" ]; then
    echo "[MariaDB] Initializing database..."
    mariadb-install-db --user=mysql --datadir="$DATADIR"
fi

echo "[MariaDB] Starting temporary MariaDB server..."

mariadbd --user=mysql \
    --datadir="$DATADIR" \
    --socket="$SOCKET" \
    --skip-networking \
    --skip-grant-tables \
    --pid-file=/run/mysqld/temp.pid &

TEMP_PID=$!

until mariadb-admin --socket="$SOCKET" -uroot ping --silent; do
    sleep 1
done

echo "[MariaDB] Configuring database and users..."

mariadb --socket="$SOCKET" -uroot <<SQL
FLUSH PRIVILEGES;
CREATE DATABASE IF NOT EXISTS \`${MYSQL_DATABASE}\`;

CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%'
IDENTIFIED BY '${MYSQL_PASSWORD}';

ALTER USER '${MYSQL_USER}'@'%'
IDENTIFIED BY '${MYSQL_PASSWORD}';

GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.*
TO '${MYSQL_USER}'@'%';

ALTER USER 'root'@'localhost'
IDENTIFIED BY '${MYSQL_ROOT_PASSWORD}';

FLUSH PRIVILEGES;
SQL

echo "[MariaDB] Shutting down temporary server..."

mariadb-admin --socket="$SOCKET" -uroot \
    -p"$MYSQL_ROOT_PASSWORD" shutdown

wait "$TEMP_PID"

echo "[MariaDB] Starting MariaDB server..."

exec mariadbd --user=mysql --console --bind-address=0.0.0.0
