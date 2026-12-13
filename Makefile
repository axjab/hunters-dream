# The main interface of this repository: build, test, run and publish the outpost and
# forge images. Run `make help`. Recipes stay thin and call scripts in tests/ and do/.
.DEFAULT_GOAL := help

ENGINE ?= docker
AGENT_UID ?= 1000
AGENT_GID ?= 1000
RUNTIME ?=
RECREATE ?=

override version := $(shell cat VERSION)
registry := ghcr.io/axjab
image_roles := outpost forge
commands := help build test push up down enter run
# Proof of concept, kept out of $(commands) so tests/check.sh does not require it in README.
poc_commands := wizard

# Proof of concept: colour only on a terminal (GNU Make sets MAKE_TERMOUT and
# MAKE_TERMERR) and only when NO_COLOR is unset, so piped output stays plain.
esc := $(shell printf '\033')
ifeq ($(NO_COLOR),)
ifneq ($(MAKE_TERMERR),)
red := $(esc)[1;31m
red_off := $(esc)[0m
endif
ifneq ($(MAKE_TERMOUT),)
bold := $(esc)[1m
cyan := $(esc)[36m
off := $(esc)[0m
endif
endif

# Stop on a typo before any command runs.
unknown_goals := $(filter-out $(commands) $(poc_commands) $(image_roles),$(MAKECMDGOALS))
ifneq ($(unknown_goals),)
$(error $(red)Unknown command or image: $(unknown_goals). Run make help$(red_off))
endif

# Image names after a command select images; without any, a command uses both.
named := $(sort $(filter $(image_roles),$(MAKECMDGOALS)))
roles := $(or $(named),$(image_roles))
# Shell commands take one image, forge by default.
one_role = $(if $(word 2,$(named)),$(error make $@ takes one image),$(or $(named),forge))

.PHONY: $(commands) $(poc_commands) check-version $(image_roles)

help:
	@echo '$(bold)Usage: make <command> [forge|outpost]$(off)'
	@echo
	@echo '$(cyan)Images$(off)'
	@echo '  make help            Show this help (same as plain make)'
	@echo '  make build           Build both images'
	@echo '  make build forge     Build one image; make forge and make outpost are short forms'
	@echo '  make test            Shell checks and home tests; with Docker installed,'
	@echo '                       also build the images and run the image smoke tests'
	@echo '  make test forge      The same, smoke-testing only that image'
	@echo '  make push            Publish both local images (release step; never builds)'
	@echo '  make push forge      Publish only that image'
	@echo
	@echo '$(cyan)Demo (compose.yaml, Docker)$(off)'
	@echo '  make up              Start both demo instances, building any missing image'
	@echo '  make up forge        Start only that instance'
	@echo '  make enter [forge]   Open a shell in a running demo instance (default forge)'
	@echo '  make run [forge]     Open a disposable shell in an image, without keys or SSH'
	@echo '  make down            Stop and remove the demo containers; volumes are kept'
	@echo
	@echo '$(cyan)Proof of concept$(off)'
	@echo '  make wizard          Ask what to do, confirm, then run that command'
	@echo
	@echo 'Settings: ENGINE=docker|podman (build, push, run)'
	@echo '          AGENT_UID=1000 AGENT_GID=1000 (build)'
	@echo '          RUNTIME=kata (up: run the demo as microVMs)'
	@echo '          RECREATE=1 (up: recreate containers, e.g. after changing keys)'
	@echo 'Images:   $(registry)/<outpost|forge>:$(version), version from VERSION'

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

# The demo uses Docker Compose, so up, enter and down ignore ENGINE.
up: check-version
	RUNTIME='$(RUNTIME)' do/up $(if $(RECREATE),--force-recreate) $(named)

enter:
	do/enter $(one_role)

run: check-version
	ENGINE='$(ENGINE)' do/run $(one_role)

down:
	$(if $(named),$(error make down stops the whole demo; it takes no image name))
	docker compose down

# Proof of concept: an interactive menu. It never offers push, and it asks before running.
wizard:
	@if [ ! -t 0 ]; then echo '$(red)make wizard needs a terminal; run a make command directly.$(red_off)' >&2; exit 1; fi
	@printf '$(bold)What do you want to do?$(off)\n  1) build  2) test  3) up  4) enter\n> '; \
	read -r answer; \
	case $$answer in 1) command=build;; 2) command=test;; 3) command=up;; 4) command=enter;; \
		*) echo '$(red)No such choice.$(red_off)' >&2; exit 1;; esac; \
	printf '$(bold)Which image?$(off)\n  1) forge  2) outpost  3) both\n> '; \
	read -r answer; \
	case $$answer in 1) image=forge;; 2) image=outpost;; 3) image=;; \
		*) echo '$(red)No such choice.$(red_off)' >&2; exit 1;; esac; \
	printf 'Run $(cyan)make %s %s$(off)? [y/N] ' "$$command" "$$image"; \
	read -r answer; \
	case $$answer in y|Y) ;; *) echo 'Cancelled.'; exit 0;; esac; \
	exec $(MAKE) --no-print-directory $$command $$image

# A bare image name builds it: make forge is make build forge.
# After a command, image names only select images.
ifeq ($(filter $(commands) $(poc_commands),$(MAKECMDGOALS)),)
$(image_roles): build
endif
$(image_roles):
	@:

check-version:
	@printf '%s\n' "$(version)" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+([.-][a-zA-Z0-9.-]+)?$$' \
		|| { echo '$(red)Invalid VERSION$(red_off)' >&2; exit 1; }
