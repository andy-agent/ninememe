.PHONY: dev-up dev-down test unit-test integration-test lint format

dev-up:
	docker-compose up -d

dev-down:
	docker-compose down

test:
	pytest tests/ -v --cov=.

unit-test:
	pytest tests/unit/ -v

integration-test:
	pytest tests/integration/ -v

e2e-test:
	pytest tests/e2e/ -v

lint:
	flake8 . --max-line-length=100
	black . --check

format:
	black . --line-length=100

run:
	python main.py

docker-build:
	docker build -t neutralnet:v23.0 .
