# NGINX burada üç temel iş yapacak:
# 1. Tarayıcıdan gelen HTTPS isteklerini karşılayacak.
# 2. HTTPS bağlantısını TLS sertifikasıyla güvenli hâle getirecek.
# 3. PHP dosyalarının çalıştırılması için istekleri PHP-FPM'e iletecek.

# Burada iki farklı iletişim türü var:
#- Tarayıcı ↔ NGINX: HTTPS
#- NGINX ↔ PHP-FPM: FastCGI

FROM debian:bookworm

# - nginx: Web sunucusunu kurar.
# - openssl: TLS sertifikası oluşturmak için kullanacağız.
#
#

RUN apt-get update && apt-get install -y \
    nginx \
    openssl \
    && rm -rf /var/lib/apt/lists/*

# COPY conf/nginx.conf: Kendi NGINX yapılandırmamızı image içerisine kopyalar.
COPY conf/nginx.conf /etc/nginx/nginx.conf

COPY tools/setup.sh /usr/local/bin/setup.sh

RUN chmod +x /usr/local/bin/setup.sh

#EXPOSE 443: HTTPS için kullanılacak portu belirtir.
EXPOSE 443

#ENTRYPOINT: Container başlatıldığında setup script'imizi çalıştırır.
ENTRYPOINT ["/usr/local/bin/setup.sh"]