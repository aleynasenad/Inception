#!/bin/sh

set -e

DB_PASSWORD=$(cat /run/secrets/db_password)
WP_ADMIN_PASSWORD=$(sed -n 's/^WP_ADMIN_PASSWORD=//p' /run/secrets/credentials)
WP_USER_PASSWORD=$(sed -n 's/^WP_USER_PASSWORD=//p' /run/secrets/credentials)

DB_HOST="${WORDPRESS_DB_HOST%:*}"
DB_PORT="${WORDPRESS_DB_HOST##*:}"

if [ "$DB_HOST" = "$DB_PORT" ]; then
    DB_PORT=3306
fi

: "${WORDPRESS_DB_NAME:?}"
: "${WORDPRESS_DB_USER:?}"
: "${DOMAIN_NAME:?}"
: "${WP_TITLE:?}"
: "${WP_ADMIN_USER:?}"
: "${WP_ADMIN_EMAIL:?}"
: "${WP_USER:?}"
: "${WP_USER_EMAIL:?}"
: "${WP_ADMIN_PASSWORD:?}"
: "${WP_USER_PASSWORD:?}"

echo "[WordPress] Waiting for MariaDB..."

WAIT=0

until mariadb \
    -h"$DB_HOST" \
    -P"$DB_PORT" \
    -u"$WORDPRESS_DB_USER" \
    -p"$DB_PASSWORD" \
    "$WORDPRESS_DB_NAME" \
    -e "SELECT 1" >/dev/null 2>&1
do
    if [ "$WAIT" -ge 60 ]; then
        echo "[WordPress] MariaDB connection timeout!"
        exit 1
    fi

    sleep 2
    WAIT=$((WAIT + 2))
done

if [ ! -f wp-load.php ]; then
    wp core download --allow-root
fi

if [ ! -f wp-config.php ]; then
    wp config create \
        --dbname="$WORDPRESS_DB_NAME" \
        --dbuser="$WORDPRESS_DB_USER" \
        --dbpass="$DB_PASSWORD" \
        --dbhost="$WORDPRESS_DB_HOST" \
        --allow-root
fi

if ! wp core is-installed --allow-root; then
    wp core install \
        --url="https://$DOMAIN_NAME" \
        --title="$WP_TITLE" \
        --admin_user="$WP_ADMIN_USER" \
        --admin_password="$WP_ADMIN_PASSWORD" \
        --admin_email="$WP_ADMIN_EMAIL" \
        --allow-root
fi

if ! wp user get "$WP_USER" --field=ID --allow-root >/dev/null 2>&1; then
    wp user create \
        "$WP_USER" \
        "$WP_USER_EMAIL" \
        --role=author \
        --user_pass="$WP_USER_PASSWORD" \
        --allow-root
fi

chown -R www-data:www-data /var/www/html

mkdir -p /run/php

echo "[WordPress] Starting PHP-FPM..."

exec php-fpm8.2 -F