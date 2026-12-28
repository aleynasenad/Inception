# Veritabanını oluştur
# WordPress kullanıcısını oluştur
# Kullanıcıya yetki ver
# MariaDB servisini başlat

#Bu işlemlerin hepsini Dockerfile'a yazmak yerine bir shell script'e koyabiliriz.

#Dockerfile bize MariaDB'nin nasıl kurulacağını söylüyordu;
#setup.sh ise container başladığında MariaDB'nin nasıl hazırlanıp çalıştırılacağını yönetecek.

#Script'in görevleri
#MariaDB container'ı ilk kez başlatıldığında:
##1. Gerekli şifreleri secrets dosyalarından okuyacak.
##2. MariaDB veri klasörünün daha önce başlatılıp başlatılmadığını kontrol edecek.
##3. İlk çalıştırmaysa veritabanını hazırlayacak.
##4. WordPress için veritabanı ve kullanıcı oluşturacak.
##5. Kullanıcıya veritabanı üzerinde gerekli yetkileri verecek.
##6. MariaDB sunucusunu ön planda çalıştıracak.

#Container yeniden başlatıldığında ise mevcut verileri koruyacak, veritabanını tekrar oluşturmaya çalışmayacak.

#!/bin/sh : Bu dosyanın Bash ile çalıştırılacağını belirtir.
set -e #Script içerisindeki bir komut hata verirse script'in devam etmesini engeller.

DATADIR = "/var/lib/mysql"
SOCKET = "/run/mysqld/mysqld.sock"

echo "[MariaDB] Starting setup..."

# Secrets dosyalarını okumak
# Şifreleri Dockerfile içine yazmıyoruz. Container çalışırken Docker Secrets aracılığıyla dosya olarak sunacağız.
MYSQL_ROOT_PASSWORD = $(cat /run/secrets/db_root_password)
MYSQL_PASSWORD = $(cat /run/secrets/db_password)

# Ortam değişkenlerini kontrol etmek
# MYSQL_DATABASE veya MYSQL_USER tanımlanmamışsa hata ver ve script'i durdur.
: "${MYSQL_DATABASE:?MYSQL_DATABASE is not set}"
: "${MYSQL_USER:?MYSQL_USER is not set}"

# Prepare directories
mkdir -p /run/mysqld
chown -R mysql:mysql /run/mysqld
chown -R mysql:mysql "$DATADIR"

# Initialize database if necessary / İlk kurulum kontrolü
# -d: Belirtilen yol bir klasör mü diye kontrol eder.
# Yani MariaDB'nin sistem veritabanı klasörü yoksa ilk kurulum yapılacak.
# Bu kontrol sayesinde container her açıldığında veritabanını tekrar oluşturmuyoruz.
# Veritabanı daha önce oluşturulmuş mu?
if [ ! -d "$DATADIR/mysql" ]; then
	echo "[MariaDB] Initializing database..."

	mariadb-install-db --user=mysql --datadir="$DATADIR"

	# İlk kurulumda veritabanı henüz yapılandırılmadığı için önce geçici bir MariaDB sunucusu başlatıyoruz.
	mariadbd --user=mysql \
		--datadir="$DATADIR" \
		--socket="$SOCKET" \
		--skip-networking \
		--pid-file=/run/mysqld/temp.pid &

	TEMP_PID=$!

	# Wait for MariaDB to become ready
	until mariadb-admin --socket="$SOCKET" -uroot ping --silent; do
		sleep 1
	done

	echo "[MariaDB] Configuring database and users..."

	# Configure database and user
	# CREATE DATABASE: Veritabanını oluşturur.
	# CREATE USER: Kullanıcı oluşturur.
	# GRANT: Kullanıcıya yetki verir.
	# FLUSH PRIVILEGES: Yetki değişikliklerinin uygulanmasını sağlar.
	# ROOT : MariaDB üzerinde yönetici yetkilerine sahip
	# MYSQL_USER : WordPress'in veritabanına bağlanmak için kullanacağı kullanıcı
	# ALTER USER 'root'@'localhost' IDENTIFIED BY '${MYSQL_ROOT_PASSWORD}' burası MariaDB'nin root hesabının şifresini belirliyor.
	mariadb --socket="$SOCKET" -uroot << SQL
	CREATE DATABASE IF NOT EXISTS \`${MYSQL_DATABASE}\`;

	CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%'
	 BY '${MYSQL_PASSWORD}';

	GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.*
	TO '${MYSQL_USER}'@'%';

	ALTER USER 'root'@'localhost'
	IDENTIFIED BY '${MYSQL_ROOT_PASSWORD}';

	FLUSH PRIVILEGES;
SQL

	# Stop temporary server
	mariadb-admin --socket="$SOCKET" -uroot \
    -p"$MYSQL_ROOT_PASSWORD" shutdown

	#- mariadb-admin: MariaDB sunucusunu yönetir.
	#- shutdown: Sunucuyu düzgün şekilde kapatır.
	#- wait "$TEMP_PID": Arka planda başlattığımız geçici sunucunun kapanmasını bekler.

	wait "$TEMP_PID"
fi

echo "[MariaDB] Starting MariaDB server..."

exec mariadbd --user=mysql --console
# Artık geçici sunucuya ihtiyacımız yok. Asıl MariaDB sunucusunu başlatıyoruz.
# exec, Bash sürecinin yerini MariaDB sürecine bırakır.
# Böylece MariaDB container'ın ana süreci (PID 1) olur ve Docker'ın durdurma sinyallerini düzgün şekilde alabilir.