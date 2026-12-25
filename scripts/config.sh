#!/usr/bin/env bash
# Zairakai NPM Dev Tools - Central Configuration

set -euo pipefail

# PATH DETECTION
# ================
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Vendor context: node_modules/@zairakai/js-dev-tools/scripts/
# Dev context:    npm/dev-tools/scripts/
if [[ "$SCRIPT_DIR" =~ /node_modules/@zairakai/js-dev-tools/scripts ]]; then
  PROJECT_ROOT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
  DEV_TOOLS_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
else
  PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
  DEV_TOOLS_ROOT="$PROJECT_ROOT"
fi

export PROJECT_ROOT
export DEV_TOOLS_ROOT

# PACKAGE MANAGER DETECTION
# ================
detect_package_manager() {
  if [[ -f "$PROJECT_ROOT/yarn.lock" ]] || [[ -f "$PROJECT_ROOT/.yarnrc.yml" ]]; then
    echo "yarn"
  else
    echo "npm"
  fi
}

PM="$(detect_package_manager)"
export PM

# PROJECT TYPE DETECTION
# ================
detect_project_type() {
  if [[ -f "${PROJECT_ROOT}/artisan" ]] && [[ -d "${PROJECT_ROOT}/resources/js" ]]; then
    echo "laravel-app"
    return 0
  fi
  # A browser extension lists the browsers it supports, with one manifest per browser
  if [[ -f "${PROJECT_ROOT}/browsers.json" ]] && [[ -f "${PROJECT_ROOT}/manifests/base.json" ]]; then
    echo "extension"
    return 0
  fi
  echo "npm-package"
}

PROJECT_TYPE="$(detect_project_type)"
export PROJECT_TYPE

# The folder that ESLint checks and fixes: one rule for both scripts, so that a fix touches what a check reports.
# LINT_TARGET overrides it. An extension has code outside src/ (the tools, the tests, the config of the build).
resolve_lint_target() {
  if [[ -n "${LINT_TARGET:-}" ]]; then
    echo "$LINT_TARGET"
    return 0
  fi

  case "$PROJECT_TYPE" in
    laravel-app)
      echo "resources/js/"
      ;;
    extension)
      echo "."
      ;;
    *)
      # src/, or the whole project when there is no src/
      if [[ -d "${PROJECT_ROOT}/src" ]]; then
        echo "src/"
      else
        echo "."
      fi
      ;;
  esac
}

# DOCKER AUTO-DISPATCH
# ================
# Tool scripts that need a real Node runtime (eslint, prettier, stylelint, knip,
# tsc/vue-tsc, vitest, npm outdated) call maybe_dockerize right after sourcing
# this file. The script transparently re-execs itself inside Docker instead of
# depending on whatever Node happens to be on the host: in the "node" service
# when a docker-compose stack is already running for this project, otherwise in
# a one-off container of the Node image (DEV_TOOLS_NODE_IMAGE).
#
# Utility scripts (doctor.sh, install-hooks.sh, git-*.sh, setup-project.sh) never
# call this - they inspect or act on the host on purpose and must keep doing so.
#
# Opt out with DEV_TOOLS_NO_DOCKER=true. Override image, target service/mount with
# DEV_TOOLS_NODE_SERVICE / DEV_TOOLS_NODE_SERVICE_MOUNT if a project's compose
# file diverges from the "node" / "/app" convention.
DEV_TOOLS_DOCKER_ENV_VARS=(CI COVERAGE DEV_TOOLS_SKIP)

maybe_dockerize() {
  local script_path="$1"
  shift

  # Already running inside a container - nothing to dispatch.
  # (DEV_TOOLS_DOCKERENV only lets a test point to another file: its pipeline runs inside a container.)
  [[ -f "${DEV_TOOLS_DOCKERENV:-/.dockerenv}" ]] && return 0

  # Explicit opt-out.
  [[ "${DEV_TOOLS_NO_DOCKER:-false}" == "true" ]] && return 0

  # CI runners execute inside a single job image, not this dev compose stack.
  [[ "${CI:-false}" == "true" || "${GITLAB_CI:-false}" == "true" ]] && return 0

  if ! command -v docker >/dev/null 2>&1; then
    log_warning "docker not found: running on the host (node_modules may not match this system)"
    return 0
  fi

  local rel_script="${script_path#"${PROJECT_ROOT}"/}"
  local env_flags=()
  local var
  for var in "${DEV_TOOLS_DOCKER_ENV_VARS[@]}"; do
    [[ -n "${!var:-}" ]] && env_flags+=(-e "$var")
  done

  cd "$PROJECT_ROOT"

  # A running compose stack comes first: reuse its "node" service. Never start
  # it as a side effect of running a quality check.
  if [[ -f "${PROJECT_ROOT}/docker-compose.yml" ]]; then
    local service="${DEV_TOOLS_NODE_SERVICE:-node}"
    local mount="${DEV_TOOLS_NODE_SERVICE_MOUNT:-/app}"
    if docker compose ps --status running --services 2>/dev/null | grep -qx "$service"; then
      log_step "Dispatching to '${service}' container..."
      exec docker compose exec -T "${env_flags[@]}" "$service" bash "${mount}/${rel_script}" "$@"
    fi
  fi

  # No stack running (or none at all): one-off container from the Node image,
  # so node_modules (native bindings) always match the runtime that installed them.
  local image="${DEV_TOOLS_NODE_IMAGE:-zairakai/node:latest-dev}"
  log_step "Dispatching to a one-off '${image}' container..."
  exec docker run --rm -u "$(id -u):$(id -g)" \
    -v "${PROJECT_ROOT}:/app" -w /app -e HOME=/tmp \
    "${env_flags[@]}" "$image" bash "/app/${rel_script}" "$@"
}
export -f maybe_dockerize

# BINARY PATHS
# ================
BIN_DIR="${PROJECT_ROOT}/node_modules/.bin"
export ESLINT_BIN="${BIN_DIR}/eslint"
export PRETTIER_BIN="${BIN_DIR}/prettier"
export STYLELINT_BIN="${BIN_DIR}/stylelint"
export VITEST_BIN="${BIN_DIR}/vitest"
export MARKDOWNLINT_BIN="${BIN_DIR}/markdownlint-cli2"

# CONFIG RESOLUTION
# ================
# Cascade: project root → config/dev-tools/ → config/ → bundled default
resolve_config() {
  local filename="$1"

  # 1. Project root (full override)
  if [[ -f "${PROJECT_ROOT}/${filename}" ]]; then
    echo "${PROJECT_ROOT}/${filename}"
    return 0
  fi

  # 2. config/dev-tools/ (published - can extend bundled default)
  if [[ -f "${PROJECT_ROOT}/config/dev-tools/${filename}" ]]; then
    echo "${PROJECT_ROOT}/config/dev-tools/${filename}"
    return 0
  fi

  # 3. config/ (local usage or internal package structure)
  if [[ -f "${PROJECT_ROOT}/config/${filename}" ]]; then
    echo "${PROJECT_ROOT}/config/${filename}"
    return 0
  fi

  # 4. Bundled default in dev-tools package (fallback when in node_modules)
  if [[ -f "${DEV_TOOLS_ROOT}/config/${filename}" ]]; then
    echo "${DEV_TOOLS_ROOT}/config/${filename}"
    return 0
  fi

  echo ""
}

export -f resolve_config

# COLORS
# ================
export RED='\033[0;31m'
export GREEN='\033[0;32m'
export YELLOW='\033[1;33m'
export BLUE='\033[0;34m'
export CYAN='\033[0;36m'
export MAGENTA='\033[0;35m'
export NC='\033[0m'

# LOGGING
# ================
log_info()    { echo -e "${CYAN}ℹ ${NC}$*"; }
log_success() { echo -e "${GREEN}✅ ${NC}$*"; }
log_warning() { echo -e "${YELLOW}⚠️  ${NC}$*"; }
log_error()   { echo -e "${RED}❌ ${NC}$*" >&2; }
log_step()    { echo -e "${BLUE}→${NC} $*"; }
log_header()  { echo -e "\n${MAGENTA}  $*${NC}\n${MAGENTA}════════════════${NC}\n"; }

export -f log_info
export -f log_success
export -f log_warning
export -f log_error
export -f log_step
export -f log_header

# BINARY CHECKS
# ================
ensure_bin() {
  local bin="$1"
  local name="${2:-$(basename "$bin")}"
  if [[ ! -f "$bin" ]]; then
    log_error "${name} not found in node_modules/.bin/"
    log_error "Run: ${PM} install"
    return 1
  fi
}
export -f ensure_bin

ensure_bin_optional() {
  local bin="$1"
  local name="${2:-$(basename "$bin")}"
  if [[ ! -f "$bin" ]]; then
    log_warning "${name} not installed - skipping (optional)"
    return 1
  fi
  return 0
}
export -f ensure_bin_optional

# Check if files matching any of the given patterns exist.
#
# Variadic: accepts one or more glob patterns, returns success if ANY matches.
# Callers needing a brace-alternation pattern (e.g. *.{js,ts,vue}) must leave that
# portion unquoted at the call site so bash's brace expansion splits it into
# separate arguments BEFORE this function ever sees it - brace expansion only
# applies to unquoted literal text, never to the contents of a variable, so a
# pattern like "**/*.{js,ts}" passed as a single quoted string is matched
# literally (and never matches a real file) instead of being expanded.
has_files() {
  local pattern
  for pattern in "$@"; do
    # SC2086: unquoted intentionally - we need word splitting + glob expansion via nullglob+globstar
    # shellcheck disable=SC2086
    if ( shopt -s nullglob globstar; set -- $pattern; [ $# -gt 0 ] ); then
      return 0
    fi
  done
  return 1
}
export -f has_files

# Skip rules, the same for every script
# ----------------

# Nothing to check: say why, and end well
skip_tool() {
  log_info "$1 - skipping"
  exit 0
}

# A project leaves a tool out on purpose: DEV_TOOLS_SKIP="typecheck stylelint"
skip_if_disabled() {
  local tool="$1"

  if [[ " ${DEV_TOOLS_SKIP:-} " == *" ${tool} "* ]]; then
    skip_tool "${tool} is listed in DEV_TOOLS_SKIP"
  fi
}

# The files of the project that match one of the names, without the dependencies and the builds
find_project_files() {
  local name
  local names=()

  for name in "$@"; do
    names+=(-o -name "$name")
  done

  find "$PROJECT_ROOT" -mindepth 1 \( -name node_modules -o -name vendor -o -name dist -o -name build -o -name coverage \
    -o -name docs -o -name storage -o -name .git \) -prune -o -type f \( "${names[@]:1}" \) -print
}

# ERROR COUNTER
# ================
ERROR_COUNT=0
export ERROR_COUNT
init_error_counter()      { ERROR_COUNT=0; }
increment_error_counter() { ERROR_COUNT=$((ERROR_COUNT + 1)); }
get_error_count()         { echo "$ERROR_COUNT"; }

exit_with_error_count() {
  local name="${1:-Checks}"
  if [[ $ERROR_COUNT -eq 0 ]]; then
    log_header "✅ All ${name} Passed"
    return 0
  else
    log_header "❌ ${ERROR_COUNT} ${name} Failed"
    return 1
  fi
}

export -f init_error_counter
export -f increment_error_counter
export -f get_error_count
export -f exit_with_error_count

run_check() {
  local name="$1"
  local cmd="$2"
  log_info "Running: ${name}"
  if eval "$cmd"; then
    log_success "${name} passed"
  else
    log_error "${name} failed"
    increment_error_counter
    return 1
  fi
}

# BACKUP
# ================
BACKUP_DIR=""
backup_file() {
  local file="$1"
  local base="${2:-${PROJECT_ROOT}/.dev-tools-backup}"
  [[ ! -f "$file" || -L "$file" ]] && return 1
  if [[ -z "$BACKUP_DIR" ]]; then
    BACKUP_DIR="${base}/$(date -u +%Y%m%d-%H%M%S)"
    mkdir -p "$BACKUP_DIR"
  fi
  local rel="${file#"${PROJECT_ROOT}"/}"
  local dest="${BACKUP_DIR}/${rel}"
  mkdir -p "$(dirname "$dest")"
  cp "$file" "$dest" 2>/dev/null
}

# HELPERS
# ================
command_exists() { command -v "$1" >/dev/null 2>&1; }
ensure_dir() {
  if [[ ! -d "$1" ]]; then
    mkdir -p "$1"
    log_step "Created directory: $1"
  fi
}

# FILE PROTECTION (SHA-256)
# ================
file_hash() {
  local file="$1"
  if command_exists sha256sum; then
    sha256sum "$file" | cut -d' ' -f1
  elif command_exists shasum; then
    shasum -a 256 "$file" | cut -d' ' -f1
  else
    echo ""
  fi
}

# ENVIRONMENT DETECTION
# ================
export IS_CI="${CI:-false}"
export IS_GITLAB_CI="${GITLAB_CI:-false}"
export IS_GITHUB_ACTIONS="${GITHUB_ACTIONS:-false}"

# TOOL CONFIG RESOLUTION
# ================
# Pre-resolved at startup so individual scripts don't call resolve_config themselves.
ESLINT_CONFIG="$(resolve_config "eslint.config.js")"
export ESLINT_CONFIG

PRETTIER_CONFIG="$(resolve_config "prettier.config.js")"
PRETTIER_IGNORE="$(resolve_config ".prettierignore")"
export PRETTIER_CONFIG PRETTIER_IGNORE

STYLELINT_CONFIG="$(resolve_config "stylelint.config.js")"
STYLELINT_IGNORE="$(resolve_config ".stylelintignore")"
export STYLELINT_CONFIG STYLELINT_IGNORE

MARKDOWNLINT_CONFIG="$(resolve_config ".markdownlint.json")"
MARKDOWNLINT_IGNORE="$(resolve_config ".markdownlintignore")"
export MARKDOWNLINT_CONFIG MARKDOWNLINT_IGNORE

VITEST_CONFIG="$(resolve_config "vitest.config.js")"
export VITEST_CONFIG

KNIP_CONFIG="$(resolve_config "knip.config.js")"
export KNIP_CONFIG

TSUP_CONFIG="$(resolve_config "tsup.config.js")"
export TSUP_CONFIG

# VALIDATION
# ================
cd "$PROJECT_ROOT"

if [[ ! -d "${PROJECT_ROOT}/node_modules" ]]; then
  log_error "Dependencies not installed. Run: ${PM} install"
  exit 1
fi

# The common root files of an npm package, one "<stub in stubs/root>|<file of the project>" per line.
# The license names its author: it goes only in the packages of the @zairakai scope.
root_files() {
  echo "npmrc.stub|.npmrc"
  echo "gitattributes.stub|.gitattributes"

  if grep -qE '"name"[[:space:]]*:[[:space:]]*"@zairakai/' "${PROJECT_ROOT}/package.json" 2> /dev/null; then
    echo "LICENSE.stub|LICENSE"
  fi
}
