#!/bin/sh

set -e

echo "[NGINX] Starting setup..."

: "${DOMAIN_NAME:?DOMAIN_NAME is not set}"

SSL_DIR="/etc/nginx/ssl"

mkdir -p "$SSL_DIR"

if [ ! -f "$SSL_DIR/inception.crt" ] || [ ! -f "$SSL_DIR/inception.key" ]; then
    echo "[NGINX] Generating self-signed SSL certificate..."

    openssl req \
        -x509 \
        -nodes \
        -days 365 \
        -newkey rsa:2048 \
        -keyout "$SSL_DIR/inception.key" \
        -out "$SSL_DIR/inception.crt" \
        -subj "/CN=$DOMAIN_NAME" \
        -addext "subjectAltName=DNS:$DOMAIN_NAME"
fi

chmod 600 "$SSL_DIR/inception.key"

echo "[NGINX] Checking configuration..."

nginx -t

echo "[NGINX] Starting NGINX..."

exec nginx -g "daemon off;"