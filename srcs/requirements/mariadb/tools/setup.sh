#!/bin/sh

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