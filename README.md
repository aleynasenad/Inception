*This project has been created as part of the 42 curriculum by aldurmaz.*

# Inception

## Table of Contents

- [Description](#description)
- [Project Overview](#project-overview)
- [Architecture](#architecture)
- [Technical Choices](#technical-choices)
- [Instructions](#instructions)
- [Services](#services)
- [Resources](#resources)
- [AI Usage](#ai-usage)

## Description

Inception is a system administration project from the 42 curriculum. Its goal is to introduce Docker, containerization, network configuration, and service management by building a small infrastructure from scratch.

The project consists of a multi-container environment using Docker Compose. It runs a WordPress website powered by PHP-FPM, stores its data in a MariaDB database, and serves web traffic securely through an NGINX reverse proxy using TLS.

Each service is built from its own Dockerfile using Debian Bookworm as the base image. The infrastructure is configured to keep services isolated, communicate through a dedicated Docker network, and preserve data across container restarts.

## Project Overview

The infrastructure includes three main services:

- **NGINX:** Acts as the web server and HTTPS entry point. It handles incoming requests on port 443 and forwards PHP requests to WordPress through FastCGI.
- **WordPress:** Runs the website using PHP-FPM. It communicates with MariaDB to store and retrieve website data.
- **MariaDB:** Provides the relational database used by WordPress.

The project also includes:

- Docker Compose for service orchestration.
- A dedicated Docker bridge network for internal communication.
- Persistent storage for WordPress files and MariaDB data.
- Docker secrets for sensitive credentials.
- Self-signed TLS certificates for HTTPS communication.
- Shell scripts to configure and start each service.

## Architecture

The infrastructure follows this communication flow:

```text
                 Web Browser
                      |
                      | HTTPS (443)
                      |
                 +---------+
                 |  NGINX  |
                 +---------+
                      |
                      | FastCGI (9000)
                      |
                 +-----------+
                 | WordPress|
                 | PHP-FPM   |
                 +-----------+
                      |
                      | MySQL (3306)
                      |
                 +-----------+
                 |  MariaDB  |
                 +-----------+

          Dedicated Docker Bridge Network
```

Only NGINX exposes a port to the host machine. WordPress and MariaDB communicate internally through the Docker network.

## Technical Choices

### 1. Virtual Machines vs Docker

A Virtual Machine (VM) virtualizes an entire operating system, including its own kernel and system resources. Each VM runs independently on a hypervisor.

Docker containers share the host operating system kernel while isolating applications and their dependencies.

| Virtual Machines | Docker |
|---|---|
| Includes a complete guest OS | Shares the host kernel |
| Requires more system resources | Generally lightweight |
| Usually takes longer to start | Starts quickly |
| Provides hardware-level virtualization | Provides process-level isolation |

**Why Docker?**

Docker allows each service to run in an isolated environment without requiring a separate operating system. It makes the infrastructure easier to build, reproduce, manage, and maintain.

### 2. Secrets vs Environment Variables

Environment variables are commonly used to configure applications, such as database names, usernames, and domain names.

However, sensitive information such as passwords should not be stored directly in environment variables when a more appropriate secret-management mechanism is available.

| Environment Variables | Docker Secrets |
|---|---|
| Used for general configuration | Used for sensitive information |
| Passed to containers as environment values | Mounted as files inside containers |
| Can be exposed through process or configuration inspection | Provides a separate mechanism for handling sensitive data |

**Why Docker Secrets?**

This project uses environment variables for non-sensitive configuration and Docker secrets for passwords.

Secrets are mounted inside containers under `/run/secrets/`, allowing startup scripts to read credentials without placing password values directly in the Compose environment configuration.

### 3. Docker Network vs Host Network

Docker provides different networking modes for container communication.

| Docker Bridge Network | Host Network |
|---|---|
| Provides an isolated network for containers | Shares the host network namespace |
| Containers communicate using service names | Containers use the host network directly |
| Port publishing controls external access | No separate port mapping is required |
| Offers network isolation | Provides less network isolation |

**Why a Docker Bridge Network?**

This project uses a dedicated bridge network named `inception`.

The services communicate through their Docker Compose service names:

- `nginx`
- `wordpress`
- `mariadb`

This keeps internal communication separate from the host network. Only port 443 is exposed to the host.

### 4. Docker Volumes vs Bind Mounts

Both volumes and bind mounts allow data to persist beyond the lifecycle of a container.

| Docker Volumes | Bind Mounts |
|---|---|
| Managed by Docker | Managed through host filesystem paths |
| Stored in Docker-managed locations | Stored at explicitly defined host paths |
| Easier to manage through Docker | Provides direct access to host files |
| More portable across host directory layouts | Depends on the configured host path |

**Why Bind Mounts?**

This project uses named Docker volumes backed by bind mounts to store persistent data in specific host directories.

The configured locations are:

- `/home/aldurmaz/data/mariadb`
- `/home/aldurmaz/data/wordpress`

This ensures that database files and WordPress website files remain available even when containers are stopped, removed, and recreated.

## Instructions

### Requirements

Before running the project, make sure the following tools are installed:

- Docker Engine
- Docker Compose
- GNU Make

### Configuration

The project uses the following files:

- `srcs/.env` for non-sensitive environment configuration.
- `secrets/db_password.txt` for the MariaDB application user password.
- `secrets/db_root_password.txt` for the MariaDB root password.
- `secrets/credentials.txt` for WordPress administrator and regular user credentials.

These files are intentionally excluded from version control.

Create the required configuration and secret files before starting the infrastructure.

The `.env` file must contain the required domain, database, and WordPress configuration values. Passwords must be stored in the corresponding secret files.

### Host Configuration

Add the following entry to the host machine's `/etc/hosts` file:

```text
127.0.0.1 aldurmaz.42.fr
```

The domain must resolve to the machine running the infrastructure.

### Building and Running

From the root directory of the repository, run:

```bash
make
```

This builds the Docker images and starts all services in detached mode.

### Available Make Commands

| Command | Description |
|---|---|
| `make` | Builds images and starts all services |
| `make build` | Builds Docker images |
| `make up` | Starts the services |
| `make down` | Stops and removes containers |
| `make clean` | Stops and removes containers |
| `make fclean` | Removes containers, images, and Compose volumes |
| `make re` | Performs a full cleanup and rebuild |
| `make restart` | Restarts all services |
| `make restart SERVICE=wordpress` | Restarts a specific service |
| `make status` | Displays container status |
| `make logs` | Displays service logs |
| `make logs-mariadb` | Follows MariaDB logs |
| `make logs-wordpress` | Follows WordPress logs |
| `make logs-nginx` | Follows NGINX logs |

**Note:** The `fclean` and `re` commands perform destructive Docker cleanup operations. Back up important data before using them.

### Accessing the Website

Once all containers are running, access the website through:

```text
https://aldurmaz.42.fr
```

The WordPress administration panel is available at:

```text
https://aldurmaz.42.fr/wp-admin
```

The project uses a self-signed TLS certificate. Therefore, the browser may display a security warning when accessing the website.

### Checking the Services

To check whether all services are running:

```bash
make status
```

To inspect service logs:

```bash
make logs
```

To stop the infrastructure:

```bash
make down
```

## Services

### NGINX

- Based on Debian Bookworm.
- Installs and configures NGINX.
- Uses a self-signed TLS certificate.
- Listens on port 443.
- Forwards PHP requests to WordPress through FastCGI.
- Serves WordPress files through a shared persistent volume.

### WordPress

- Based on Debian Bookworm.
- Uses PHP 8.2 and PHP-FPM.
- Uses WP-CLI to download and configure WordPress.
- Connects to MariaDB using its internal Docker service name.
- Creates the administrator and regular WordPress user during initial setup.
- Runs PHP-FPM on port 9000.

### MariaDB

- Based on Debian Bookworm.
- Provides the database for WordPress.
- Uses Docker secrets to configure database credentials.
- Initializes the database when the data directory is empty.
- Configures the database and users during startup.
- Listens on port 3306 for internal Docker network communication.

## Resources

The following resources were used to understand and implement the project:

- [Docker Documentation](https://docs.docker.com/)
- [Docker Compose Documentation](https://docs.docker.com/compose/)
- [Dockerfile Reference](https://docs.docker.com/reference/dockerfile/)
- [Docker Networking](https://docs.docker.com/engine/network/)
- [Docker Volumes](https://docs.docker.com/engine/storage/volumes/)
- [Docker Secrets](https://docs.docker.com/compose/how-tos/use-secrets/)
- [NGINX Documentation](https://nginx.org/en/docs/)
- [MariaDB Documentation](https://mariadb.com/kb/en/documentation/)
- [WordPress Developer Resources](https://developer.wordpress.org/)
- [WP-CLI Documentation](https://make.wordpress.org/cli/handbook/)

## AI Usage

AI tools were used as learning and development assistants throughout this project.

They were mainly used for:

- Understanding Docker concepts, containerization, networking, volumes, and service orchestration.
- Explaining Docker Compose configurations and Dockerfile instructions.
- Understanding the roles of NGINX, PHP-FPM, WordPress, and MariaDB.
- Troubleshooting container startup issues, database connection errors, and persistent storage behavior.
- Reviewing shell scripts and configuration files.
- Understanding TLS configuration and Docker secrets.
- Improving documentation and organizing technical explanations.

AI assistance was also used to discuss possible implementation approaches and debug problems encountered during development.

All suggested solutions were reviewed, adapted, and tested in the project environment. AI was used as a support tool for learning and problem-solving, not as a replacement for understanding the implementation.

The final goal was to understand how each service works, how the infrastructure communicates, and how to build and manage the entire environment independently.