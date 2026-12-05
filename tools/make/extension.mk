## —— Browser extension ——

# The targets of a browser extension (Vite build, one folder per browser). The build itself is `make build`.
# They run in the Node image through scripts/extension.sh, which calls the scripts of the project: tools/package.mjs,
# tools/browsers.mjs and Vite. `make e2e` is the exception: the browser needs a screen, so it runs on the host.

.PHONY: dev
dev: ## Rebuild on every change (BROWSER=firefox for one browser)
	@bash $(NPM_DIRECTORY_TOOLS_SCRIPTS_DIR)/extension.sh dev "$${BROWSER:-chromium}"

.PHONY: package
package: ## Make the zips of the built extension, in dist/
	@bash $(NPM_DIRECTORY_TOOLS_SCRIPTS_DIR)/extension.sh package

.PHONY: e2e
e2e: ## Run the extension in a real browser, with the accessibility checks (BROWSER=chrome|edge|firefox)
	@npm run e2e

.PHONY: browsers
browsers: ## List the supported browsers
	@bash $(NPM_DIRECTORY_TOOLS_SCRIPTS_DIR)/extension.sh browsers

.PHONY: browser-add
browser-add: ## Support a browser: make browser-add ID=<id> LABEL="<label>" MANIFEST=manifests/<id>.json
	@bash $(NPM_DIRECTORY_TOOLS_SCRIPTS_DIR)/extension.sh browser-add "$(ID)" "$(LABEL)" "$(MANIFEST)"

.PHONY: browser-remove
browser-remove: ## Stop supporting a browser: make browser-remove ID=<id>
	@bash $(NPM_DIRECTORY_TOOLS_SCRIPTS_DIR)/extension.sh browser-remove "$(ID)"
