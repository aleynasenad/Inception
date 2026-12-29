NAME = inception
COMPOSE = docker compose --env-file srcs/.env -f srcs/docker-compose.yml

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

.PHONY: all build up down clean fclean re