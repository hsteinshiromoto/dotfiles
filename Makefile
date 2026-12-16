SHELL:=/usr/bin/env bash

default: help

PROJECT_ROOT=$(git rev-parse --show-toplevel)
PLAYBOOK_PACKAGES=packages.yml
PLAYBOOK_DOTFILES=dotfiles.yml

.PHONY: clean help tree playbook espanso-test stow stow-check unstow

## Install all plygin managers
plugins:
	$(eval ARG="a")

	@echo "Installing ALL plugin managers ..."
	bash bin/get_plugin_managers.sh -$(ARG)


## Preview what stow would do, change nothing
stow-check:
	stow --no --verbose --target="$$HOME" .

## Replace stale symlinks into this repo and (re)stow everything into $HOME
stow:
	find "$$HOME" -maxdepth 4 \( -path "$$HOME/Library" -o -path "$(CURDIR)" \) -prune \
		-o -type l -lname "$(CURDIR)/*" -print -delete
	stow --restow --verbose --target="$$HOME" .

## Remove the dotfile symlinks from $HOME
unstow:
	stow --delete --verbose --target="$$HOME" .

## Create Public Keys
public_keys:
	bash bin/get_ssh_pub_keys.sh

## Changelog
changelog:
	git cliff --unreleased --prepend CHANGELOG.md

## Re-apply local changes to the Blade Runner bloom shaders after an upstream refresh
ghostty-shaders:
	node .config/ghostty/shaders/apply-local-changes.mjs
	node .config/ghostty/shaders/glowcheck.mjs

## Check the Blade Runner bloom shaders carry their local changes (exit 1 if not)
ghostty-shaders-check:
	node .config/ghostty/shaders/apply-local-changes.mjs --check
	node .config/ghostty/shaders/glowcheck.mjs

## Build NeoVim Docker Image
nvim:
	docker buildx build -f nvim.Dockerfile -t ghcr.io/hsteinshiromoto/dotfiles.linux/dotfiles.linux:nvim .

## Print tree
tree:
	tree -ad -I .git -I .*cache

## Remove log flies
clean:
	rm -r *.log

## Run the espanso date-helper doctests
espanso-test:
	python3 -m doctest .config/espanso/scripts/obsidian_date.py && echo "doctests pass"

## Tree Sitter Update
ts:
	nvim --headless -c "lua require('nvim-treesitter').update(nil, {summary=true, max_jobs=4}):wait(600000)" -c "qa"
# ---
# Self Documenting Commands
# ---

# Inspired by <http://marmelab.com/blog/2016/02/29/auto-documented-makefile.html>
# sed script explained:
# /^##/:
# 	* save line in hold space
# 	* purge line
# 	* Loop:
# 		* append newline + line to hold space
# 		* go to next line
# 		* if line starts with doc comment, strip comment character off and loop
# 	* remove target prerequisites
# 	* append hold space (+ newline) to line
# 	* replace newline plus comments by `---`
# 	* print line
# Separate expressions are necessary because labels cannot be delimited by
# semicolon; see <http://stackoverflow.com/a/11799865/1968>
help:
	@echo "$$(tput bold)Available rules:$$(tput sgr0)"
	@echo
	@sed -n -e "/^## / { \
		h; \
		s/.*//; \
		:doc" \
		-e "H; \
		n; \
		s/^## //; \
		t doc" \
		-e "s/:.*//; \
		G; \
		s/\\n## /---/; \
		s/\\n/ /g; \
		p; \
	}" ${MAKEFILE_LIST} \
	| LC_ALL='C' sort --ignore-case \
	| awk -F '---' \
		-v ncol=$$(tput cols) \
		-v indent=19 \
		-v col_on="$$(tput setaf 6)" \
		-v col_off="$$(tput sgr0)" \
	'{ \
		printf "%s%*s%s ", col_on, -indent, $$1, col_off; \
		n = split($$2, words, " "); \
		line_length = ncol - indent; \
		for (i = 1; i <= n; i++) { \
			line_length -= length(words[i]) + 1; \
			if (line_length <= 0) { \
				line_length = ncol - indent - length(words[i]) - 1; \
				printf "\n%*s ", -indent, " "; \
			} \
			printf "%s ", words[i]; \
		} \
		printf "\n"; \
	}' \
	| more $(shell test $(shell uname) = Darwin && echo '--no-init --raw-control-chars')
