.PHONY: build
build:
	docker compose build

.PHONY: up
up: build
	docker compose up --detach

.PHONY: down
down:
	docker compose down --remove-orphans

.PHONY: psql
psql: up
	docker compose exec postgres psql

.PHONY:shell
shell:
	docker compose exec postgres bash

.PHONY: run
run:
	docker compose exec postgres sh -c 'cat config | psql -f cgol.sql'