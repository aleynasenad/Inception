#!/bin/sh

set -e

echo "[NGINX] Starting setup..."

: "${DOMAIN_NAME:?DOMAIN_NAME is not set}"

SSL_DIR="/etc/nginx/ssl"

mkdir -p "$SSL_DIR"

if [ ! -f "$SSL_DIR/inception.crt" ] || [ ! -f "$SSL_DIR/inception.key" ]; then
    echo "[NGINX] Generating self-signed SSL certificate..."

    #openssl req:Sertifika oluşturma işlemini başlatır.
    #-x509: Kendinden imzalı sertifika oluşturur.
    #-nodes: Özel anahtarın şifrelenmeden oluşturulmasını sağlar. Böylece NGINX başlarken parola beklemez.
    #-days 365: Sertifikanın geçerlilik süresini belirler.
    #-newkey rsa:2048: Yeni bir RSA özel anahtarı oluşturur.
    #-subj: Sertifikanın Common Name alanını belirler.
    #-addext: Sertifikaya alan adı bilgisini Subject Alternative Name olarak ekler.
    #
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
#NGINX'i arka plana atmak yerine ön planda çalıştırır. Böylece container'ın ana süreci olur.