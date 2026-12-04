## —— Browser extension ——

# The targets of a browser extension (Vite build, one folder per browser). The build itself is `make build`.
# They run the scripts of the project: tools/package.mjs, tools/browsers.mjs and the scripts of package.json.

.PHONY: dev
dev: ## Rebuild on every change (BROWSER=firefox for one browser)
	@BROWSER=$${BROWSER:-chromium} npx vite build --watch

.PHONY: package
package: ## Make the zips of the built extension, in dist/
	@node tools/package.mjs

.PHONY: e2e
e2e: ## Run the extension in a real browser, with the accessibility checks (BROWSER=chrome|edge|firefox)
	@npm run e2e

.PHONY: browsers
browsers: ## List the supported browsers
	@node tools/browsers.mjs list

.PHONY: browser-add
browser-add: ## Support a browser: make browser-add ID=<id> LABEL="<label>" MANIFEST=manifests/<id>.json
	@node tools/browsers.mjs add "$(ID)" "$(LABEL)" "$(MANIFEST)"

.PHONY: browser-remove
browser-remove: ## Stop supporting a browser: make browser-remove ID=<id>
	@node tools/browsers.mjs remove "$(ID)"
