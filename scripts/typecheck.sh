#!/usr/bin/env bash
#
# TypeScript Type Checking (tsc --noEmit)
# Validates types without emitting output files.
# Equivalent to PHPStan for TypeScript.
#
# Usage:
#   bash scripts/typecheck.sh
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/config.sh"
skip_if_disabled typecheck
maybe_dockerize "$0" "$@"

TSC_BIN="${BIN_DIR}/tsc"
VUE_TSC_BIN="${BIN_DIR}/vue-tsc"

log_header "TypeScript Type Checking"

# What there is to check comes first: a project without TypeScript needs no tsconfig.json
if [[ -z "$(find_project_files '*.ts' '*.tsx' '*.vue')" ]]; then
  skip_tool "No TypeScript or Vue files found"
fi

if [[ ! -f "${PROJECT_ROOT}/tsconfig.json" ]]; then
  # A Vue component without lang="ts" is JavaScript
  typed_components=""
  while IFS= read -r file; do
    grep -qE 'lang=.ts' "$file" && typed_components="$file"
  done < <(find_project_files '*.vue')

  if [[ -z "$(find_project_files '*.ts' '*.tsx')" && -z "$typed_components" ]]; then
    skip_tool "No TypeScript file and no tsconfig.json"
  fi

  log_error "No tsconfig.json found at project root"
  log_info "Publish one with:"
  log_info "  bash node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh --publish=tsconfig"
  exit 1
fi

log_info "Config: tsconfig.json"
log_info "Mode: --noEmit (type validation only)"

# Prefer vue-tsc when available (handles .vue SFC imports correctly)
if [[ -x "$VUE_TSC_BIN" ]]; then
  log_info "Checker: vue-tsc (Vue SFC support)"
  "$VUE_TSC_BIN" --noEmit
else
  ensure_bin "$TSC_BIN" "tsc (typescript)"
  log_info "Checker: tsc"
  "$TSC_BIN" --noEmit
fi

log_success "TypeScript type checking passed"
