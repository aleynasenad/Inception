# Developer Documentation

This document describes how to configure, build, run and maintain the Inception project.

## 1. Architecture

The stack contains three services, each built from its own Dockerfile:

- **NGINX**: HTTPS entry point on port `443`.
- **WordPress + PHP-FPM**: application service.
- **MariaDB**: database service.

The services communicate through the user-defined bridge network `inception`.

Persistent data is stored in two named volumes:
- `mariadb_data` → `/var/lib/mysql` in the MariaDB container.
- `wordpress_data` → `/var/www/html` in the WordPress and NGINX containers.

The Compose file is `srcs/docker-compose.yml`. Environment variables are read from `srcs/.env`.

## 2. Prerequisites


Development and execution must take place inside the Ubuntu virtual machine.

Install or make sure the following tools are available:

- Docker Engine
- Docker Compose plugin (`docker compose`)
- GNU Make
- Git
- A text editor

Check the installations:

```bash
docker --version
docker compose version
make --version
git --version
```

The user running Docker must have permission to use the Docker daemon. If the current user is not in the Docker group, use the appropriate system administrator procedure or run Docker commands with `sudo`.

## 3. Repository structure

The relevant project structure is:

```text
Inception/
├── Makefile
├── README.md
├── USER_DOC.md
├── DEV_DOC.md
├── secrets/
│   ├── credentials.txt
│   ├── db_password.txt
│   └── db_root_password.txt
└── srcs/
    ├── .env
    ├── docker-compose.yml
    └── requirements/
        ├── mariadb/
        │   ├── Dockerfile
        │   ├── conf/
        │   └── tools/
        ├── nginx/
        │   ├── Dockerfile
        │   ├── conf/
        │   └── tools/
        └── wordpress/
            ├── Dockerfile
            ├── conf/
            └── tools/
```

## 4. Configure the environment

### 4.1 Environment variables

Create or edit `srcs/.env`. Do not put passwords in this file.

The current project configuration uses these variables:

```dotenv
DOMAIN_NAME=aldurmaz.42.fr

MYSQL_DATABASE=wordpress
MYSQL_USER=wordpress_user

WP_TITLE=My Inception Website
WP_ADMIN_USER=owner
WP_ADMIN_EMAIL=owner@example.com
WP_USER=user
WP_USER_EMAIL=user@example.com
```

Use the values required by your own VM and project. Do not add spaces around the `=` sign.

### 4.2 Secrets

Create the following files if they do not exist:

```text
secrets/credentials.txt
secrets/db_password.txt
secrets/db_root_password.txt
```

`secrets/credentials.txt` contains the WordPress account passwords:

```dotenv
WP_ADMIN_PASSWORD=replace_with_a_strong_admin_password
WP_USER_PASSWORD=replace_with_a_strong_user_password
```

`secrets/db_password.txt` must contain the password for `MYSQL_USER`.

`secrets/db_root_password.txt` must contain the MariaDB root password.

Use strong, different passwords. Do not leave the database password files empty.

Restrict access to the secret files:

```bash
chmod 600 secrets/credentials.txt
chmod 600 secrets/db_password.txt
chmod 600 secrets/db_root_password.txt
```

Make sure `.env` and the `secrets/` directory are excluded from Git. Check before pushing:

```bash
git status
git check-ignore -v srcs/.env secrets/credentials.txt secrets/db_password.txt secrets/db_root_password.txt
```

Never print secret contents in logs, commit them, or include them in documentation.

## 5. Domain configuration

The domain is set by `DOMAIN_NAME` in `srcs/.env`. It must resolve to the Ubuntu VM's IP address.

Find the VM IP address:

```bash
hostname -I
```

Add the appropriate mapping to the VM's `/etc/hosts` file, replacing `<VM_IP>` with the actual address:

```text
<VM_IP> aldurmaz.42.fr
```

The NGINX service is the only service exposed to the host, through port `443`.

## 6. Build and launch

Run all commands from the repository root.

### 6.1 Makefile

The Makefile is intended to be the project entry point. Its default target should build and launch the Compose stack.

```bash
make
```

The Makefile should invoke the Compose file and environment file using:

```bash
docker compose --env-file srcs/.env -f srcs/docker-compose.yml up -d --build
```

If the Makefile does not yet contain this target, the Compose command above can be used directly. Check the actual Makefile targets before relying on additional commands such as `make down`, `make clean` or `make re`.

### 6.2 Docker Compose

Build images and start containers in detached mode:

```bash
docker compose --env-file srcs/.env -f srcs/docker-compose.yml up -d --build
```

Start the stack without rebuilding:

```bash
docker compose --env-file srcs/.env -f srcs/docker-compose.yml up -d
```

Stop and remove containers and the project network:

```bash
docker compose --env-file srcs/.env -f srcs/docker-compose.yml down
```

Rebuild a single service and recreate it:

```bash
docker compose --env-file srcs/.env -f srcs/docker-compose.yml build nginx
docker compose --env-file srcs/.env -f srcs/docker-compose.yml up -d --no-deps --force-recreate nginx
```

Replace `nginx` with `wordpress` or `mariadb` when needed.

## 7. Container management commands

Show running containers:

```bash
docker ps
```

Show all containers, including stopped ones:

```bash
docker ps -a
```

Show Compose service status:

```bash
docker compose --env-file srcs/.env -f srcs/docker-compose.yml ps
```

Show logs:

```bash
docker compose --env-file srcs/.env -f srcs/docker-compose.yml logs
docker compose --env-file srcs/.env -f srcs/docker-compose.yml logs -f
docker compose --env-file srcs/.env -f srcs/docker-compose.yml logs nginx
docker compose --env-file srcs/.env -f srcs/docker-compose.yml logs wordpress
docker compose --env-file srcs/.env -f srcs/docker-compose.yml logs mariadb
```

Open a shell inside a container:

```bash
docker exec -it nginx sh
docker exec -it wordpress sh
docker exec -it mariadb sh
```

Test NGINX configuration:

```bash
docker exec nginx nginx -t
```

Inspect the processes in a container:

```bash
docker exec -it mariadb ps -ef
```

## 8. Volume management and persistence

The Compose project declares two named volumes:

| Volume | Container path | Data |
|---|---|---|
| `mariadb_data` | `/var/lib/mysql` | MariaDB database files |
| `wordpress_data` | `/var/www/html` | WordPress core, themes, plugins and uploaded files |

List volumes:

```bash
docker volume ls
```

Inspect a volume and its mountpoint:

```bash
docker volume inspect <volume_name>
```

The exact Docker volume name may include the Compose project prefix. Use `docker volume ls` to find the actual name.

The project requirement specifies that persistent volume data must be located under `/home/<login>/data` on the VM host while remaining Docker named volumes. Verify the actual mountpoint with `docker volume inspect`. The Compose volume definitions must use the appropriate local-driver options for the required host paths; do not assume the default Docker volume location satisfies this requirement.

Stopping the stack with `docker compose down` preserves named volumes.

**Warning:** The following command removes the project's containers, network and named volumes. It permanently deletes the database and WordPress files stored in those volumes:

```bash
docker compose --env-file srcs/.env -f srcs/docker-compose.yml down -v
```

Use it only when you intentionally want a clean reset.

## 9. Troubleshooting

### A service is not running

Check status and logs:

```bash
docker compose --env-file srcs/.env -f srcs/docker-compose.yml ps
docker compose --env-file srcs/.env -f srcs/docker-compose.yml logs <service>
```

### WordPress cannot connect to MariaDB

Check that:
- MariaDB is running.
- `MYSQL_DATABASE` and `MYSQL_USER` in `.env` match the values used by the MariaDB setup script.
- `db_password.txt` contains the expected non-empty password.
- The WordPress database host is set to the MariaDB Compose service name and its internal port (normally `mariadb:3306`).

### The website cannot be reached

Check that:
- NGINX is running.
- Port `443` is available on the VM.
- The domain in `srcs/.env` resolves to the VM IP.
- The NGINX configuration and TLS certificate paths are correct.

### Configuration changes do not appear

Rebuild and recreate the affected service:

```bash
docker compose --env-file srcs/.env -f srcs/docker-compose.yml build <service>
docker compose --env-file srcs/.env -f srcs/docker-compose.yml up -d --no-deps --force-recreate <service>
```

Replace `<service>` with `nginx`, `wordpress` or `mariadb`.

## 10. Security notes

- Do not commit `.env` or files from `secrets/`.
- Do not put passwords in Dockerfiles, Compose files or this documentation.
- Use Docker secrets for confidential values.
- Do not delete named volumes unless the stored data is no longer needed.
- Expose only NGINX on the required HTTPS port.
