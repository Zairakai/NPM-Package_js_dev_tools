#!/usr/bin/env bats
#
# Integration Tests - scripts/extension.sh and scripts/build.sh
# The commands of a browser extension run in the Node image, like the other tool scripts. The tests run them with fake
# `node`, `npx` and `docker` commands that record what they are given.
#

load '../helpers/test_helper'

setup() {
  setup_test_env
  setup_fake_project

  export CALL_LOG="${TEST_TEMP_DIR}/calls.log"
  : > "$CALL_LOG"
  fake_command node 'echo "node $*" >> "${CALL_LOG}"'
  fake_command npx 'echo "npx $* BROWSER=${BROWSER:-}" >> "${CALL_LOG}"'
  fake_command npm 'echo "npm $*" >> "${CALL_LOG}"'
  mkdir -p "${FAKE_PROJECT}/tools"
  EXTENSION="${FAKE_PROJECT}/node_modules/@zairakai/js-dev-tools/scripts/extension.sh"
}

teardown() {
  teardown_test_env
}

@test "dev builds on every change, for chromium by default" {
  run bash "$EXTENSION" dev
  [ "$status" -eq 0 ]
  [ "$(cat "$CALL_LOG")" = "npx vite build --watch BROWSER=chromium" ]
}

@test "dev builds for the browser it is given" {
  run bash "$EXTENSION" dev firefox
  [ "$status" -eq 0 ]
  [ "$(cat "$CALL_LOG")" = "npx vite build --watch BROWSER=firefox" ]
}

@test "package, browsers, browser-add and browser-remove run the tools of the project" {
  run bash "$EXTENSION" package
  [ "$status" -eq 0 ]
  run bash "$EXTENSION" browsers
  [ "$status" -eq 0 ]
  run bash "$EXTENSION" browser-add brave "Brave" manifests/brave.json
  [ "$status" -eq 0 ]
  run bash "$EXTENSION" browser-remove brave
  [ "$status" -eq 0 ]
  run cat "$CALL_LOG"
  [ "${lines[0]}" = "node tools/package.mjs" ]
  [ "${lines[1]}" = "node tools/browsers.mjs list" ]
  [ "${lines[2]}" = "node tools/browsers.mjs add brave Brave manifests/brave.json" ]
  [ "${lines[3]}" = "node tools/browsers.mjs remove brave" ]
}

@test "an unknown command is refused" {
  run bash "$EXTENSION" deploy
  [ "$status" -eq 1 ]
  [[ "$output" == *"Unknown command"* ]]
  [ ! -s "$CALL_LOG" ]
}

@test "extension.sh and build.sh run in the Node image, not on the host" {
  unset DEV_TOOLS_NO_DOCKER CI GITLAB_CI
  export DEV_TOOLS_DOCKERENV="${TEST_TEMP_DIR}/no-dockerenv"
  fake_command docker 'echo "docker $*" >> "${CALL_LOG}"'

  run bash "$EXTENSION" package
  [ "$status" -eq 0 ]
  run bash "${FAKE_PROJECT}/node_modules/@zairakai/js-dev-tools/scripts/build.sh"
  [ "$status" -eq 0 ]

  run cat "$CALL_LOG"
  [[ "${lines[0]}" == "docker run --rm -u "*" zairakai/node:latest-dev bash /app/node_modules/@zairakai/js-dev-tools/scripts/extension.sh package" ]]
  [[ "${lines[1]}" == "docker run --rm -u "*" zairakai/node:latest-dev bash /app/node_modules/@zairakai/js-dev-tools/scripts/build.sh" ]]
  [ "${#lines[@]}" -eq 2 ]
}
