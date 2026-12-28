FROM debian:bookworm

# PHP, WordPress'in yazıldığı programlama dilidir. NGINX tek başına PHP kodlarını çalıştıramaz.
# PHP-FPM, PHP kodlarını çalıştıran süreç yöneticisidir. NGINX gelen isteği PHP-FPM'e iletir, PHP-FPM de sonucu üretir.
# PHP-FPM varsayılan olarak 9000 portunda dinleyecek şekilde yapılandırılabilir.
# NGINX bu porta bağlanacak. Bu HTTP portu değil, FastCGI iletişim portudur.

# Burada mariadb-client kurmamızın sebebi, WordPress kurulumumuz sırasında
# MariaDB'nin hazır olup olmadığını kontrol edebilmek ve gerekirse veritabanına komut gönderebilmektir.

RUN apt-get update && apt-get install -y \
    php8.2 \
    php8.2-cli \
    php8.2-phar \
    php8.2-fpm \
    php8.2-mysql \
    php8.2-curl \
    php8.2-gd \
    php8.2-mbstring \
    php8.2-xml \
    php8.2-zip \
    curl \
    mariadb-client \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /var/www/html

COPY tools/setup.sh /usr/local/bin/setup.sh

RUN chmod +x /usr/local/bin/setup.sh

RUN curl -o /usr/local/bin/wp \
    https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar \
    && chmod +x /usr/local/bin/wp

EXPOSE 9000

ENTRYPOINT ["/usr/local/bin/setup.sh"]