#!/usr/bin/env bats
#
# Unit Tests for maybe_dockerize (scripts/config.sh)
# A tool script re-executes itself in Docker: in the "node" service of a running compose stack, or else in a one-off
# container of the Node image. The tests run it with a fake `docker` that records its arguments.
#

load '../helpers/test_helper'

setup() {
  setup_test_env
  make_script_project

  # Nothing of the environment of the pipeline (CI, container) must change what is tested.
  unset CI GITLAB_CI COVERAGE DEV_TOOLS_NO_DOCKER DEV_TOOLS_NODE_IMAGE DEV_TOOLS_NODE_OPTIONS
  export DEV_TOOLS_DOCKERENV="${TEST_TEMP_DIR}/no-dockerenv"

  export DOCKER_LOG="${TEST_TEMP_DIR}/docker.args"
  : > "$DOCKER_LOG"
  # Every call is one line; "compose ps" answers with the services that are running.
  fake_command docker 'printf "%s\n" "$*" >> "$DOCKER_LOG"; [[ "$1 $2" != "compose ps" ]] || printf "%s" "${FAKE_RUNNING:-}"'
}

teardown() {
  teardown_test_env
}

# Runs maybe_dockerize for a script of the project, as a tool script does (it replaces the shell with docker).
dockerize() {
  run bash -c 'source "$PROJECT/scripts/config.sh" && maybe_dockerize "$PROJECT/scripts/knip.sh" --flag value && echo "host"'
}

@test "without a compose file, the script runs in a one-off container of the Node image" {
  dockerize
  [ "$status" -eq 0 ]
  [[ "$output" != *host* ]]
  run grep -c . "$DOCKER_LOG"
  [ "$output" -eq 1 ]
  line="$(cat "$DOCKER_LOG")"
  [[ "$line" == run\ --rm\ -u\ * ]]
  [[ "$line" == *"-v ${PROJECT}:/app -w /app"* ]]
  [[ "$line" == *" zairakai/node:latest-dev bash /app/scripts/knip.sh --flag value" ]]
}

@test "the container does not open the Node inspector, and keeps the memory limit" {
  dockerize
  line="$(cat "$DOCKER_LOG")"
  [[ "$line" == *"-e NODE_OPTIONS=--max-old-space-size=1024"* ]]
  [[ "$line" != *"--inspect"* ]]
}

@test "the image and the options of Node can be changed" {
  export DEV_TOOLS_NODE_IMAGE="example/node:1" DEV_TOOLS_NODE_OPTIONS="--max-old-space-size=2048"
  dockerize
  line="$(cat "$DOCKER_LOG")"
  [[ "$line" == *" example/node:1 bash /app/scripts/knip.sh"* ]]
  [[ "$line" == *"-e NODE_OPTIONS=--max-old-space-size=2048"* ]]
}

@test "COVERAGE goes into the container, and nothing else of the environment" {
  export COVERAGE=true SOME_OTHER=1
  dockerize
  line="$(cat "$DOCKER_LOG")"
  [[ "$line" == *"-e COVERAGE "* ]]
  [[ "$line" != *SOME_OTHER* ]]
}

@test "a compose stack with a running node service is used before a one-off container" {
  touch "${PROJECT}/docker-compose.yml"
  export FAKE_RUNNING=$'web\nnode'
  dockerize
  [ "$status" -eq 0 ]
  run grep -c "^compose exec -T " "$DOCKER_LOG"
  [ "$output" -eq 1 ]
  run grep -c "^run " "$DOCKER_LOG"
  [ "$output" -eq 0 ]
  grep -q "node bash /app/scripts/knip.sh --flag value" "$DOCKER_LOG"
}

@test "the service and the mount of the compose stack can be changed" {
  touch "${PROJECT}/docker-compose.yml"
  export FAKE_RUNNING="frontend" DEV_TOOLS_NODE_SERVICE=frontend DEV_TOOLS_NODE_SERVICE_MOUNT=/srv
  dockerize
  grep -q "frontend bash /srv/scripts/knip.sh" "$DOCKER_LOG"
}

@test "a compose stack whose node service is not running gives a one-off container, and starts nothing" {
  touch "${PROJECT}/docker-compose.yml"
  export FAKE_RUNNING="web"
  dockerize
  run grep -c "^run " "$DOCKER_LOG"
  [ "$output" -eq 1 ]
  run grep -c -E "^compose (up|start|run)" "$DOCKER_LOG"
  [ "$output" -eq 0 ]
}

@test "nothing is dispatched when DEV_TOOLS_NO_DOCKER is true" {
  export DEV_TOOLS_NO_DOCKER=true
  dockerize
  [[ "$output" == *host* ]]
  [ ! -s "$DOCKER_LOG" ]
}

@test "nothing is dispatched in a CI job" {
  CI=true dockerize
  [[ "$output" == *host* ]]
  [ ! -s "$DOCKER_LOG" ]

  GITLAB_CI=true dockerize
  [[ "$output" == *host* ]]
  [ ! -s "$DOCKER_LOG" ]
}

@test "nothing is dispatched when already in a container" {
  touch "$DEV_TOOLS_DOCKERENV"
  dockerize
  [[ "$output" == *host* ]]
  [ ! -s "$DOCKER_LOG" ]
}

@test "without docker, the script warns and goes on on the host" {
  # A PATH with the few tools that config.sh needs, and no docker.
  local bin="${TEST_TEMP_DIR}/path-without-docker" tool
  mkdir -p "$bin"
  for tool in dirname cat grep sed tr id date mkdir rm uname wc cut head tail basename readlink; do
    command -v "$tool" > /dev/null 2>&1 && ln -sf "$(command -v "$tool")" "${bin}/${tool}"
  done
  run env PATH="$bin" "$BASH" -c 'source "$PROJECT/scripts/config.sh" && maybe_dockerize "$PROJECT/scripts/knip.sh" && echo "host"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"docker not found"* ]]
  [[ "$output" == *host* ]]
}
