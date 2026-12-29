
NAME = inception

COMPOSE = docker compose --env-file srcs/.env -f srcs/docker-compose.yml

SERVICE ?=

all: build up

build:
	$(COMPOSE) build

up:
	$(COMPOSE) up -d

down:
	$(COMPOSE) down

clean: down

fclean:
	$(COMPOSE) down --rmi all --volumes

re: fclean all

restart:
	$(COMPOSE) restart $(SERVICE)

status:
	$(COMPOSE) ps

logs:
	$(COMPOSE) logs

logs-mariadb:
	$(COMPOSE) logs -f mariadb

logs-wordpress:
	$(COMPOSE) logs -f wordpress

logs-nginx:
	$(COMPOSE) logs -f nginx

.PHONY: all build up down clean fclean re restart status logs logs-mariadb logs-wordpress logs-nginx
