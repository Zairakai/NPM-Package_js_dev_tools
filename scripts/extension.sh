#!/usr/bin/env bash
#
# The commands of a browser extension that `make` runs (tools/make/extension.mk). They run in the Node image like the
# other tool scripts: the bindings of the build (Vite) are the ones of the image that installed node_modules.
# The tests in a real browser (`make e2e`) are not here: they need a screen, so they run on the host.
#
# Usage:
#   bash scripts/extension.sh dev [browser]
#   bash scripts/extension.sh package
#   bash scripts/extension.sh browsers
#   bash scripts/extension.sh browser-add <id> <label> [manifest]
#   bash scripts/extension.sh browser-remove <id>

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/config.sh"
maybe_dockerize "$0" "$@"

command="${1:-}"
[[ $# -eq 0 ]] || shift

cd "$PROJECT_ROOT"

case "$command" in
  dev)
    # exec: Vite is the process of the container, so that Ctrl-C reaches it
    BROWSER="${1:-chromium}" exec npx vite build --watch
    ;;
  package)
    node tools/package.mjs
    ;;
  browsers)
    node tools/browsers.mjs list
    ;;
  browser-add)
    node tools/browsers.mjs add "$@"
    ;;
  browser-remove)
    node tools/browsers.mjs remove "$@"
    ;;
  *)
    log_error "Unknown command '${command}'. Expected: dev, package, browsers, browser-add, browser-remove"
    exit 1
    ;;
esac
