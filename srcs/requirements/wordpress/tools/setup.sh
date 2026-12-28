# WordPress dosyalarını hazırlar.
# Gerekli yapılandırmayı oluşturur.
# Secrets dosyasından şifreyi okur.
# Veritabanı bağlantı bilgilerini ayarlar.
# PHP-FPM'i başlatır.

# WP-CLI (WordPress Command Line Interface) , WordPress'i terminal üzerinden yönetmemizi sağlayan komut satırı aracıdır.
# Yönetici hesabı oluşturma, WordPress yapılandırma dosyasını hazırlama ve site kurulumunu tamamlama gibi işlemleri yapabiliriz.
#

# 1. Secret dosyalarından şifreleri okuyacak.
# 2. Gerekli ortam değişkenlerini kontrol edecek.
# 3. MariaDB'nin hazır olmasını bekleyecek.
# 4. WordPress dosyalarını indirecek.
# 5. wp-config.php dosyasını oluşturacak.
# 6. WordPress kurulumunu yapacak.
# 7. PHP-FPM'i başlatacak.


#!/bin/sh

set -e

echo "[WordPress] Starting setup..."

# Read secrets
DB_PASSWORD=$(cat /run/secrets/db_password)

WP_ADMIN_PASSWORD=$(sed -n 's/^WP_ADMIN_PASSWORD=//p' /run/secrets/credentials)
WP_USER_PASSWORD=$(sed -n 's/^WP_USER_PASSWORD=//p' /run/secrets/credentials)

# Check required environment variables
: "${WORDPRESS_DB_HOST:?}"
: "${WORDPRESS_DB_NAME:?}"
: "${WORDPRESS_DB_USER:?}"
: "${DOMAIN_NAME:?}"
: "${WP_TITLE:?}"
: "${WP_ADMIN_USER:?}"
: "${WP_ADMIN_EMAIL:?}"
: "${WP_USER:?}"
: "${WP_USER_EMAIL:?}"

: "${WP_ADMIN_PASSWORD:?WP_ADMIN_PASSWORD is missing}"
: "${WP_USER_PASSWORD:?WP_USER_PASSWORD is missing}"

# Wait for MariaDB
DB_HOST="${WORDPRESS_DB_HOST%:*}"
DB_PORT="${WORDPRESS_DB_HOST##*:}"

if [ "$DB_HOST" = "$DB_PORT" ]; then
    DB_PORT=3306
fi

echo "[WordPress] Waiting for MariaDB..."

until mariadb \
    -h"$DB_HOST" \
    -P"$DB_PORT" \
    -u"$WORDPRESS_DB_USER" \
    -p"$DB_PASSWORD" \
    "$WORDPRESS_DB_NAME" \
    -e "SELECT 1" >/dev/null 2>&1
do
    sleep 2
done

echo "[WordPress] MariaDB is ready."

# Download WordPress if not already downloaded
#container her yeniden başlatıldığında setup.sh yeniden çalışır.
#Eğer kontrol koymasaydık WordPress'i her seferinde indirmeye çalışırdık.
if [ ! -f wp-load.php ]; then
    echo "[WordPress] Downloading WordPress..."

    wp core download --allow-root
fi

# Create wp-config.php if it does not exist
#Bu dosya WordPress'in yapılandırma dosyasıdır.
if [ ! -f wp-config.php ]; then
    echo "[WordPress] Creating wp-config.php..."

    wp config create \
        --dbname="$WORDPRESS_DB_NAME" \
        --dbuser="$WORDPRESS_DB_USER" \
        --dbpass="$DB_PASSWORD" \
        --dbhost="$WORDPRESS_DB_HOST" \
        --allow-root
fi

# Install WordPress if not already installed
if ! wp core is-installed --allow-root; then
    echo "[WordPress] Installing WordPress..."

    wp core install \
        --url="https://$DOMAIN_NAME" \
        --title="$WP_TITLE" \
        --admin_user="$WP_ADMIN_USER" \
        --admin_password="$WP_ADMIN_PASSWORD" \
        --admin_email="$WP_ADMIN_EMAIL" \
        --allow-root

    wp user create \
        "$WP_USER" \
        "$WP_USER_EMAIL" \
        --role=author \
        --user_pass="$WP_USER_PASSWORD" \
        --allow-root
fi

# Set PHP-FPM to listen on port 9000
sed -i 's|^listen = .*|listen = 9000|' \
    /etc/php/8.2/fpm/pool.d/www.conf

chown -R www-data:www-data /var/www/html

mkdir -p /run/php

echo "[WordPress] Starting PHP-FPM..."

exec php-fpm8.2 -F