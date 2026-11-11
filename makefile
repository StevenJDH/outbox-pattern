# This file is part of Outbox Pattern <https://github.com/StevenJDH/outbox-pattern>.
# Copyright (c) 2025-2026 Steven Jenkins De Haro
#
# This source code is licensed under the MIT license found in the
# LICENSE file in the root directory of this source tree or at
# https://opensource.org/licenses/MIT.

# Variables
MVN=mvnw
DOCKER=docker
DOCKER_COMPOSE=$(DOCKER) compose
PROJECT_NAME=outbox-pattern
COMPOSE_FILE=./local/docker-compose.yaml
COMPOSE=$(DOCKER_COMPOSE) --project-name $(PROJECT_NAME) -f $(COMPOSE_FILE)

SPRING_BOOT_DIR=_examples/Java - Spring Boot (Layered)
QUARKUS_DIR=_examples/Java - Quarkus (DDD)
TARGET_EXAMPLE_DIR=${SPRING_BOOT_DIR}
EXAMPLE_RUN_GOAL=spring-boot:run -Dspring-boot.run.profiles=local

app ?= spring
ifeq ($(app),quarkus)
TARGET_EXAMPLE_DIR=${QUARKUS_DIR}
EXAMPLE_RUN_GOAL=clean quarkus:dev
endif

ifeq ($(OS),Windows_NT)
BLANK_LINE=cmd /c echo.
else
BLANK_LINE=printf '\n'
endif

name ?=

# Default target.
.DEFAULT_GOAL := help

# Display available commands.
.PHONY: help
help:
	@$(BLANK_LINE)
	@echo Outbox Pattern makefile commands:
	@$(BLANK_LINE)
	@echo   make start               Start default Docker Compose services.
	@echo   make start-all           Start all services including rest-example.
	@echo   make logs                Follow logs from all Compose services.
	@echo   make logs name=kafka-ui  Follow logs for a specific service.
	@echo   make build [Options]     Build the selected Maven project.
	@echo   make run [Options]       Run the selected example.
	@echo   make compile             Build the Quarkus native Docker image.
	@echo   make stop                Stop containers and remove volumes.
	@echo   make cleanup             Remove containers, volumes and service images.
	@echo   make full-pipeline       Start default services and run the example.
	@echo   make all                 Alias for full-pipeline.
	@$(BLANK_LINE)
	@echo Options:
	@$(BLANK_LINE)
	@echo   app=spring               Select Spring Boot (default)
	@echo   app=quarkus              Select Quarkus

# A shorter alias to run the full pipeline.
.PHONY: all
all: full-pipeline

# Start Docker Compose services.
.PHONY: start
start:
	$(COMPOSE) up -d

# Start Docker Compose services.
.PHONY: start-all
start-all:
	$(COMPOSE) --profile rest-example up -d

# Stream all logs or for a specific service, e.g., make logs name=kafka-ui.
.PHONY: logs
logs:
	$(COMPOSE) --profile rest-example logs --follow $(name)

# Build Maven project.
.PHONY: build
build:
	cd "$(TARGET_EXAMPLE_DIR)" && \
	$(MVN) clean package -DskipTests

# Run Maven project (you can change this to whatever you need, e.g., run a Java class, tests, etc.).
.PHONY: run
run:
	cd "$(TARGET_EXAMPLE_DIR)" && \
	$(MVN) $(EXAMPLE_RUN_GOAL)

# Compile Quarkus native image using multi-stage Dockerfile.
.PHONY: compile
compile:
	cd "$(QUARKUS_DIR)" && \
	$(MVN) git-commit-id:revision && \
	$(DOCKER) build -f src/main/docker/Dockerfile.native-micro-multistage -t stevenjdh/outbox-pattern .

.PHONY: docker-down
docker-down:
	$(COMPOSE) --profile rest-example down --volumes --remove-orphans --timeout 20 $(FLAGS)

# Stop Docker Compose services with a grace period before forcefully stopping.
.PHONY: stop
stop: FLAGS=
stop: docker-down

# Clean up Docker Compose services, volumes, and cached images pulled by the compose file.
.PHONY: cleanup
cleanup: FLAGS=--rmi all
cleanup: docker-down

# Full pipeline: start docker and run the app.
.PHONY: full-pipeline
full-pipeline: start run
