#!/usr/bin/env bats
#
# Integration Tests - the skip rules of the scripts
#

load '../helpers/test_helper'

setup() {
  setup_test_env
  setup_fake_project
  cd "$FAKE_PROJECT" || return
}

teardown() {
  teardown_test_env
}

run_script() {
  run bash "node_modules/@zairakai/js-dev-tools/scripts/$1.sh"
}

@test "typecheck.sh skips a project without TypeScript and without tsconfig.json" {
  mkdir -p src node_modules/some-package
  touch src/index.scss node_modules/some-package/index.d.ts
  run_script typecheck
  [ "$status" -eq 0 ]
  [[ "$output" == *"skipping"* ]]
}

@test "typecheck.sh skips Vue components written in JavaScript without tsconfig.json" {
  mkdir -p src
  echo '<script setup></script>' > src/App.vue
  run_script typecheck
  [ "$status" -eq 0 ]
  [[ "$output" == *"skipping"* ]]
}

@test "typecheck.sh fails on TypeScript files without tsconfig.json" {
  mkdir -p src
  echo 'export {}' > src/index.ts
  run_script typecheck
  [ "$status" -eq 1 ]
  [[ "$output" == *"No tsconfig.json"* ]]
}

@test "typecheck.sh fails on a Vue component in TypeScript without tsconfig.json" {
  mkdir -p src
  echo '<script setup lang="ts"></script>' > src/App.vue
  run_script typecheck
  [ "$status" -eq 1 ]
}

@test "stylelint.sh skips a project without style sheets" {
  printf '#!/usr/bin/env bash\nexit 1\n' > node_modules/.bin/stylelint
  chmod +x node_modules/.bin/stylelint
  run_script stylelint
  [ "$status" -eq 0 ]
  [[ "$output" == *"skipping"* ]]
}

@test "eslint.sh skips a project without script files" {
  printf '#!/usr/bin/env bash\nexit 1\n' > node_modules/.bin/eslint
  chmod +x node_modules/.bin/eslint
  run_script eslint
  [ "$status" -eq 0 ]
  [[ "$output" == *"skipping"* ]]
}

@test "DEV_TOOLS_SKIP leaves a listed tool out" {
  mkdir -p src
  echo 'export {}' > src/index.ts
  DEV_TOOLS_SKIP="stylelint typecheck" run_script typecheck
  [ "$status" -eq 0 ]
  [[ "$output" == *"DEV_TOOLS_SKIP"* ]]
}

@test "DEV_TOOLS_SKIP leaves the other tools in" {
  mkdir -p src
  echo 'export {}' > src/index.ts
  DEV_TOOLS_SKIP="stylelint" run_script typecheck
  [ "$status" -eq 1 ]
}
