IMAGE := huchengsheng/gitlab
VERSION := $(strip $(file <VERSION))
all: build

help:
	@echo ""
	@echo "-- Help Menu"
	@echo ""
	@echo "   1. make build        - build the gitlab image"
	@echo "   2. make quickstart   - start gitlab"
	@echo "   3. make stop         - stop gitlab"
	@echo "   4. make logs         - view logs"
	@echo "   5. make purge        - stop and remove the container"

build:
	@docker build --tag=$(IMAGE):$(VERSION) --build-arg VERSION=$(VERSION) . \
		--build-arg BUILD_DATE="$(shell date +"%Y-%m-%d %H:%M:%S%:z")" \
		--build-arg VCS_REF=$(shell git rev-parse --short HEAD)

release: build

quickstart:
	@docker compose up -d

stop:
	@docker compose stop

purge:
	@docker compose down

logs:
	@docker compose logs -f gitlab
