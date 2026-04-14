IMAGE_NAME := skcha/gotenberg-hwp
GOTENBERG_VERSION := 8.26.0
H2O_VERSION := 0.7.10
TAG := $(GOTENBERG_VERSION)-$(H2O_VERSION)

.PHONY: all build push help

all: build

build:
	docker buildx build --platform linux/amd64,linux/arm64 \
		--build-arg GOTENBERG_VERSION=v$(GOTENBERG_VERSION) \
		--build-arg H2O_VERSION=v$(H2O_VERSION) \
		-t $(IMAGE_NAME):$(TAG) --push .

push: build

help:
	@echo "Available targets:"
	@echo "  build  - Build the Docker image $(IMAGE_NAME):$(TAG)"
	@echo "  push   - Push the Docker image to the registry"
	@echo "  all    - Same as build (default)"
