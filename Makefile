#!/usr/bin/make -f

# 2026-12-16	Jud Cole Astro portfolio Web site make configuration

LOCAL_FOLDER := dist
REMOTE_FOLDER := jc-portfolio
REMOTE_HOST := fd-debian-scw
REMOTE_PATH := /data/nginx/www

CURRENT_DATE := $(shell date +%F)
CURRENT_DATE_TIME := $(shell date +%FT%T%Z)

NVM := ~/.nvm/nvm.sh
NVM_INSTALLED := $(shell test -f "$(HOME)/.nvm/nvm.sh"; echo $$?)
NODE_PACKAGER ?= pnpm

# spell-checker: ignore astrojs

# help: @ List the available make tasks
help:
	@echo -e '\nBuild and deploy the Astro portfolio Web site'
	@echo -e '---------------------------------------------\n'
	@grep -Eoh '[0-9a-zA-Z_\.\-]+:.*?@ .*' $(MAKEFILE_LIST) | \
	awk 'BEGIN {FS = ":.*?@ "}; {printf "\033[36m%-12s\033[0m %s\n", $$1, $$2}' | sort
	@echo -e ''

# build: @ Build the Web site
build: packages
	${NODE_PACKAGER} build

# check: @ Check all source files for errors
check: packages
	${NODE_PACKAGER} run check
	${NODE_PACKAGER} run lint

# clean: @ Clean up all generated files
clean:
	# ${NODE_PACKAGER} cache clean
	${NODE_PACKAGER} run clean

# deploy: @ Build and deploy the Web site to the live site
deploy: build
	rsync -r -v ${LOCAL_FOLDER}/ ${REMOTE_HOST}:${REMOTE_PATH}/${REMOTE_FOLDER}

# dev: @ Serve the Web site on localhost and watch for changes
dev: packages
	${NODE_PACKAGER} run dev

# fmt-check: @ Check the format of all source files
fmt-check: packages
	${NODE_PACKAGER} run format:check

# fmt-fix: @ Format all source files
fmt-fix: packages
	${NODE_PACKAGER} run format:fix

# install: @ Install package manager and all package dependencies
install:
ifneq ($(NVM_INSTALLED),0)
	@echo "NVM not installed"
	# Install latest npm
	# ${NVM} install --lts --latest-npm
endif
	@if ! [ $$(command -v corepack) ]; then npm install --global corepack@latest; corepack --version; fi
ifeq ($(NODE_PACKAGER), yarn)
	@if ! [ $$(command -v ${NODE_PACKAGER}) ]; then corepack enable ${NODE_PACKAGER}; corepack use pnpm@latest; corepack ${NODE_PACKAGER} --version; fi
else ifeq ($(NODE_PACKAGER), pnpm)
	@if ! [ $$(command -v ${NODE_PACKAGER}) ]; then corepack enable ${NODE_PACKAGER}; corepack use pnpm@latest; corepack ${NODE_PACKAGER} --version; fi
endif
	COREPACK_ENABLE_DOWNLOAD_PROMPT=0 ${NODE_PACKAGER} --version
	if [ -z "$$(${NODE_PACKAGER} list astro)" ]; then ${NODE_PACKAGER} install; fi

# Sub-task to install dependent packages
packages:
ifeq ($(NODE_PACKAGER), yarn)
	@if ! [ -f "yarn.lock" ]; then yarn install; fi
else ifeq ($(NODE_PACKAGER), pnpm)
	@if ! [ -f "pnpm-lock.yaml" ]; then ${NODE_PACKAGER} install; fi
endif

# preview: @ Build and preview the Web site on localhost
preview: build
	${NODE_PACKAGER} run preview

# scan: @ Scan all dependencies for issues
scan:
	${NODE_PACKAGER} run scan

# zip: @ Zip up the unique source files
zip:
	-rm ${PWD}-$(CURRENT_DATE).7z
	7z a ${PWD}-$(CURRENT_DATE) -bt -mhe=on -mmt8 -mx9 -r '-x!.git' '-x!build' '-x!node_modules' '-x!*.7z' '-x!*.lock' .
