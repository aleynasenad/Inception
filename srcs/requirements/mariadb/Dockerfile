# Dockerfile: Image'ın nasıl oluşturulacağını tarif eder.
# Image: Dockerfile tarifine göre oluşturulan kalıptır.
# Container: Bu image kullanılarak başlatılan çalışan örnektir.

FROM debian:bookworm

RUN apt-get update && apt-get install -y mariadb-server

COPY tools/setup.sh /usr/local/bin/setup.sh

CMD chmod +x /usr/local/bin/setup.sh

ENTRYPOINT ["/usr/local/bin/setup.sh"]

#WORKDIR

#EXPOSE