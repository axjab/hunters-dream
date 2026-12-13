# Build, test and publish the outpost and forge images. Run `make help`.
.DEFAULT_GOAL := help

ENGINE ?= docker
AGENT_UID ?= 1000
AGENT_GID ?= 1000

override version := $(shell cat VERSION)
registry := ghcr.io/axjab
image_roles := outpost forge
commands := help build test push

# Stop on a typo before any command runs.
unknown_goals := $(filter-out $(commands) $(image_roles),$(MAKECMDGOALS))
ifneq ($(unknown_goals),)
$(error Unknown command or image: $(unknown_goals). Run make help)
endif

# Image names after a command select images; without any, a command uses both.
roles := $(or $(sort $(filter $(image_roles),$(MAKECMDGOALS))),$(image_roles))

.PHONY: $(commands) check-version $(image_roles)

help:
	@echo 'Usage: make <command> [forge|outpost]'
	@echo
	@echo '  make help            Show this help (same as plain make)'
	@echo '  make build           Build both images'
	@echo '  make build forge     Build one image; make forge and make outpost are short forms'
	@echo '  make test            Shell checks and home tests; with Docker installed,'
	@echo '                       also build the images and run the image smoke tests'
	@echo '  make test forge      The same, smoke-testing only that image'
	@echo '  make push            Publish both local images (release step; never builds)'
	@echo '  make push forge      Publish only that image'
	@echo
	@echo 'Settings: ENGINE=docker|podman (build, push), AGENT_UID=1000 AGENT_GID=1000 (build)'
	@echo 'Images:   $(registry)/<outpost|forge>:$(version), version from VERSION'
	@echo 'Run the demo with ./do/up; see README.md.'

build: check-version
	@set -e; for role in $(roles); do \
		"$(ENGINE)" build --target "$$role" \
			--build-arg "AGENT_UID=$(AGENT_UID)" --build-arg "AGENT_GID=$(AGENT_GID)" \
			--label "org.opencontainers.image.version=$(version)" \
			--label "org.opencontainers.image.source=https://github.com/axjab/hunters-dream" \
			-t "$(registry)/$$role:$(version)" .; \
	done

# Smoke tests run under Docker, so they build with Docker whatever ENGINE says.
# A host without Docker skips them; a Docker that is installed but broken fails.
test:
	tests/check.sh
	tests/test-runtime.sh
	@if ! command -v docker >/dev/null 2>&1; then \
		echo 'Docker is not installed: skipped image build and smoke tests.' >&2; \
	else \
		$(MAKE) --no-print-directory ENGINE=docker build $(roles) \
			&& tests/smoke-images.sh $(roles); \
	fi

# Check that every selected tag exists locally before publishing any of them.
push: check-version
	@set -e; for role in $(roles); do \
		"$(ENGINE)" image inspect "$(registry)/$$role:$(version)" >/dev/null; \
	done
	@set -e; for role in $(roles); do \
		"$(ENGINE)" push "$(registry)/$$role:$(version)"; \
	done

# A bare image name builds it: make forge is make build forge.
# After a command, image names only select images.
ifeq ($(filter $(commands),$(MAKECMDGOALS)),)
$(image_roles): build
endif
$(image_roles):
	@:

check-version:
	@printf '%s\n' "$(version)" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+([.-][a-zA-Z0-9.-]+)?$$' \
		|| { echo 'Invalid VERSION' >&2; exit 1; }
