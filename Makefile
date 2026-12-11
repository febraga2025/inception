# **************************************************************************** #
#                                                                              #
#                                                         :::      ::::::::    #
#    Makefile                                           :+:      :+:    :+:    #
#                                                     +:+ +:+         +:+      #
#    By: febraga- <febraga-@student.42porto.com>    +#+  +:+       +#+         #
#                                                 +#+#+#+#+#+   +#+            #
#    Created: 2026/12/10 18:36:47 by febraga-          #+#    #+#              #
#    Updated: 2026/12/10 18:36:47 by febraga-         ###   ########.fr        #
#                                                                              #
# **************************************************************************** #


COMPOSE = docker compose -f srcs/docker-compose.yml
DATA_PATH = /home/febraga-/data

all: up

.PHONY: all check dirs build up down ps logs clean fclean logs-follow re

check:
	@command -v docker >/dev/null 2>&1 || { echo "Error: Docker is not installed."; exit 1; }
	@docker compose version >/dev/null 2>&1 || { echo "Error: Docker Compose is not available."; exit 1; }
	@docker info >/dev/null 2>&1 || { echo "Error: Docker daemon is not running or accessible."; exit 1; }
	@echo "Docker and Docker Compose are ready."

dirs:
	@mkdir -p $(DATA_PATH)/mariadb
	@mkdir -p $(DATA_PATH)/wordpress
	@echo "Data directories are ready."

build: check dirs
	@$(COMPOSE) build

up: check dirs
	@$(COMPOSE) up -d --build

down:
	@$(COMPOSE) down

ps:
	@$(COMPOSE) ps

logs:
	@$(COMPOSE) logs

logs-follow:
	@$(COMPOSE) logs -f

clean: down

fclean:
	@$(COMPOSE) down --rmi all

re: fclean all
