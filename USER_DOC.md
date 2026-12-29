# User Documentation

This document explains how to use the Inception WordPress stack.

## 1. Services


The project is made of three services. Each service runs in its own Docker container.

| Service | Purpose |
|---|---|
| **NGINX** | The web server and the only public entry point. It serves the website over HTTPS (port `443`). |
| **WordPress + PHP-FPM** | Runs the WordPress website and processes PHP requests. |
| **MariaDB** | Stores WordPress data, including posts, pages, users and settings. |

The containers communicate through the private Docker network named `inception`.

Two named Docker volumes are used to preserve data:
- `mariadb_data` stores the database.
- `wordpress_data` stores WordPress website files.

## 2. Start and stop the project

Run these commands from the repository root (the directory containing the `Makefile`).

### Start

The intended Makefile entry point is:

```bash
make
```

The equivalent Docker Compose command is:

```bash
docker compose --env-file srcs/.env -f srcs/docker-compose.yml up -d --build
```

The first launch may take longer because Docker images have to be built.

> If `make` does not build and start the stack, check the root `Makefile`: its default target must call the Docker Compose command above.

### Stop

Stop and remove the containers and the project network:

```bash
docker compose --env-file srcs/.env -f srcs/docker-compose.yml down
```

This command does **not** delete the named volumes. Website files and database data are preserved.

> Do not use `docker compose down -v` unless you intentionally want to delete the persistent volumes and their data.

## 3. Access the website

The domain is configured by `DOMAIN_NAME` in `srcs/.env`.

For this project, the configured domain is expected to be:

```text
aldurmaz.42.fr
```

Open the website in a browser:

```text
https://aldurmaz.42.fr
```

The NGINX service is exposed on HTTPS port `443`.

The domain must resolve to the IP address of the Ubuntu virtual machine. If it does not, add or correct the domain-to-VM-IP entry in the VM's `/etc/hosts` file. Replace `<VM_IP>` with the VM's actual IP address:

```text
<VM_IP> aldurmaz.42.fr
```

If NGINX uses a self-signed TLS certificate, the browser may display a security warning. This is expected in a local development environment; verify that you are opening the project domain before proceeding.

## 4. Access the WordPress administration panel

Open:

```text
https://aldurmaz.42.fr/wp-admin
```

Sign in with the WordPress administrator username and password stored in:

```text
secrets/credentials.txt
```

The regular WordPress user credentials are stored in the same file.

The credentials file uses entries such as:

```text
WP_ADMIN_PASSWORD=...
WP_USER_PASSWORD=...
```

Do not publish these values or share the file.

## 5. Locate and manage credentials

Sensitive values are kept outside the Compose file and supplied to containers through Docker secrets.

| File | Purpose |
|---|---|
| `secrets/credentials.txt` | WordPress administrator and regular user passwords. |
| `secrets/db_password.txt` | Password for the MariaDB user used by WordPress. |
| `secrets/db_root_password.txt` | MariaDB root password. |
| `srcs/.env` | Non-secret configuration such as the domain, database name, database username, WordPress title and account names/emails. |

Keep all secret files private. They must not be committed to Git.

To change a WordPress login password, use the WordPress administration panel. Updating a password in a local file alone does not automatically change an existing WordPress account password.

To change the MariaDB application-user password, update the secret and the password of the existing MariaDB user consistently. Changing the secret file alone does not update a password already stored in MariaDB.

## 6. Check that the services are running

From the repository root, check the container status:

```bash
docker compose --env-file srcs/.env -f srcs/docker-compose.yml ps
```

All three services should be running:
- `nginx`
- `wordpress`
- `mariadb`

View the logs of all services:

```bash
docker compose --env-file srcs/.env -f srcs/docker-compose.yml logs
```

Follow the logs live:

```bash
docker compose --env-file srcs/.env -f srcs/docker-compose.yml logs -f
```

Check one service at a time:

```bash
docker compose --env-file srcs/.env -f srcs/docker-compose.yml logs nginx
docker compose --env-file srcs/.env -f srcs/docker-compose.yml logs wordpress
docker compose --env-file srcs/.env -f srcs/docker-compose.yml logs mariadb
```

Check the NGINX configuration:

```bash
docker exec nginx nginx -t
```

Check that MariaDB responds:

```bash
docker exec -it mariadb mariadb-admin -uroot -p ping
```

Enter the MariaDB password from `secrets/db_root_password.txt` when prompted.

## 7. Data persistence

Stopping or recreating containers does not normally remove data stored in named volumes.

The project uses:
- `mariadb_data` mounted at `/var/lib/mysql` in the MariaDB container.
- `wordpress_data` mounted at `/var/www/html` in both the WordPress and NGINX containers.

List the volumes:

```bash
docker volume ls
```

Inspect a volume to see its actual Docker mountpoint:

```bash
docker volume inspect <volume_name>
```

Do not delete these volumes when you want to keep the website and database.
