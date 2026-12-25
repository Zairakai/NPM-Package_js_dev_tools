#!/usr/bin/env bats
#
# Integration Tests - scripts/setup-project.sh
# Tests the project setup and publish functionality.
#

load '../helpers/test_helper'

setup() {
  setup_test_env
  setup_fake_project
}

teardown() {
  teardown_test_env
}

# --help
# ================

@test "setup-project.sh --help outputs usage information" {
  run bash "${SCRIPT_DIR}/setup-project.sh" --help
  [ "$status" -eq 0 ]
  [[ "$output" =~ "Usage:" ]]
  [[ "$output" =~ "--publish" ]]
  [[ "$output" =~ "--force" ]]
}

@test "setup-project.sh --help lists config groups" {
  run bash "${SCRIPT_DIR}/setup-project.sh" --help
  [ "$status" -eq 0 ]
  [[ "$output" =~ "quality" ]]
  [[ "$output" =~ "style" ]]
  [[ "$output" =~ "testing" ]]
}

@test "setup-project.sh --help lists gitlab-ci keys" {
  run bash "${SCRIPT_DIR}/setup-project.sh" --help
  [ "$status" -eq 0 ]
  [[ "$output" =~ "gitlab-ci" ]]
}

# Unknown option
# ================

@test "setup-project.sh exits 1 on unknown option" {
  run bash "${SCRIPT_DIR}/setup-project.sh" --invalid-option
  [ "$status" -eq 1 ]
  [[ "$output" =~ "Unknown option" ]] || [[ "$output" =~ "ERROR" ]]
}

# Running inside js-dev-tools itself (source and target are the same file)
# ================

@test "setup-project.sh in CI mode keeps .editorconfig when run inside js-dev-tools itself" {
  local self_dir="${TEST_TEMP_DIR}/self"
  mkdir -p "$self_dir/node_modules"
  cp -r "${PROJECT_ROOT}/scripts" "${PROJECT_ROOT}/config" "${PROJECT_ROOT}/stubs" "$self_dir/"
  cp "${PROJECT_ROOT}/.editorconfig" "${PROJECT_ROOT}/package.json" "$self_dir/"
  cd "$self_dir"

  CI=true run bash "scripts/setup-project.sh"

  [ "$status" -eq 0 ]
  assert_file_exists "${self_dir}/.editorconfig"
}

# Script structure checks
# ================

@test "setup-project.sh sources config.sh" {
  run grep -q "source.*config.sh" "${SCRIPT_DIR}/setup-project.sh"
  [ "$status" -eq 0 ]
}

@test "setup-project.sh has correct shebang" {
  run head -n1 "${SCRIPT_DIR}/setup-project.sh"
  [[ "$output" =~ "#!/usr/bin/env bash" ]]
}

@test "setup-project.sh declares PUBLISHABLE associative array" {
  run grep -q "declare -A PUBLISHABLE" "${SCRIPT_DIR}/setup-project.sh"
  [ "$status" -eq 0 ]
}

@test "setup-project.sh declares PUBLISH_GROUPS associative array" {
  run grep -q "declare -A PUBLISH_GROUPS" "${SCRIPT_DIR}/setup-project.sh"
  [ "$status" -eq 0 ]
}

@test "setup-project.sh has eslint in PUBLISHABLE" {
  run grep -q '\["eslint"\]' "${SCRIPT_DIR}/setup-project.sh"
  [ "$status" -eq 0 ]
}

@test "setup-project.sh has knip in PUBLISHABLE" {
  run grep -q '\["knip"\]' "${SCRIPT_DIR}/setup-project.sh"
  [ "$status" -eq 0 ]
}

@test "setup-project.sh has vitest in PUBLISHABLE" {
  run grep -q '"vitest"' "${SCRIPT_DIR}/setup-project.sh"
  [ "$status" -eq 0 ]
}

@test "setup-project.sh handles gitlab-ci with project-type dispatch" {
  run grep -q 'publish_gitlab_ci\b' "${SCRIPT_DIR}/setup-project.sh"
  [ "$status" -eq 0 ]
}

@test "setup-project.sh dispatches to npm handler for npm-package type" {
  run grep -q 'publish_gitlab_ci_npm' "${SCRIPT_DIR}/setup-project.sh"
  [ "$status" -eq 0 ]
}

@test "setup-project.sh dispatches to laravel handler for laravel-app type" {
  run grep -q 'publish_gitlab_ci_laravel' "${SCRIPT_DIR}/setup-project.sh"
  [ "$status" -eq 0 ]
}

@test "setup-project.sh uses stubs/quality/ for eslint publish" {
  run grep -q 'stubs/quality/eslint.config.js.stub' "${SCRIPT_DIR}/setup-project.sh"
  [ "$status" -eq 0 ]
}

@test "setup-project.sh uses stubs/testing/ for vitest publish" {
  run grep -q 'stubs/testing/vitest.config.js.stub' "${SCRIPT_DIR}/setup-project.sh"
  [ "$status" -eq 0 ]
}

@test "setup-project.sh uses gitlab-ci/gitlab-ci.yml.stub for npm pipeline" {
  run grep -q 'stubs/gitlab-ci/gitlab-ci.yml.stub' "${SCRIPT_DIR}/setup-project.sh"
  [ "$status" -eq 0 ]
}

@test "setup-project.sh uses gitlab-ci/gitlab-pipeline-js-app.yml.stub for laravel pipeline" {
  run grep -q 'stubs/gitlab-ci/gitlab-pipeline-js-app.yml.stub' "${SCRIPT_DIR}/setup-project.sh"
  [ "$status" -eq 0 ]
}

@test "setup-project.sh supports hooks publish" {
  run grep -q 'publish_hooks' "${SCRIPT_DIR}/setup-project.sh"
  [ "$status" -eq 0 ]
}

# --publish=gitlab-ci (in fake project context)
# ================

@test "setup-project.sh --publish=gitlab-ci writes the installed ref and includes the jobs of the project" {
  cd "$FAKE_PROJECT"
  echo '{"version":"9.8.7"}' > node_modules/@zairakai/js-dev-tools/package.json
  run bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=gitlab-ci
  [ "$status" -eq 0 ]
  grep -q 'ref: 9.8.7' .gitlab-ci.yml
  grep -q "local: '.gitlab/ci/project.yml'" .gitlab-ci.yml
}

@test "setup-project.sh --publish=gitlab-ci --force names the jobs it removes" {
  cd "$FAKE_PROJECT"
  printf 'variables:\n  A: "1"\n\nmy:job:\n  script: true\n' > .gitlab-ci.yml
  run bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=gitlab-ci --force
  [ "$status" -eq 0 ]
  [[ "$output" == *"Removed from .gitlab-ci.yml: my:job."* ]]
}

@test "setup-project.sh --publish=gitlab-ci --force goes through on a file without any job" {
  cd "$FAKE_PROJECT"
  printf 'variables:\n  A: "1"\n' > .gitlab-ci.yml
  run bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=gitlab-ci --force
  [ "$status" -eq 0 ]
  [[ "$output" != *"Removed from .gitlab-ci.yml"* ]]
}

# --publish=eslint (in fake project context)
# ================

@test "setup-project.sh --publish=eslint creates config/dev-tools/eslint.config.js" {
  cd "$FAKE_PROJECT"

  run bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=eslint

  assert_file_exists "${FAKE_PROJECT}/config/dev-tools/eslint.config.js"
}

@test "published eslint.config.js imports from @zairakai/js-dev-tools" {
  cd "$FAKE_PROJECT"
  bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=eslint

  run grep -q "@zairakai/js-dev-tools" "${FAKE_PROJECT}/config/dev-tools/eslint.config.js"
  [ "$status" -eq 0 ]
}

@test "setup-project.sh --publish=prettier creates config/dev-tools/prettier.config.js" {
  cd "$FAKE_PROJECT"

  run bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=prettier

  assert_file_exists "${FAKE_PROJECT}/config/dev-tools/prettier.config.js"
}

@test "setup-project.sh --publish=style creates all style configs" {
  cd "$FAKE_PROJECT"

  run bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=style

  assert_file_exists "${FAKE_PROJECT}/config/dev-tools/prettier.config.js"
  assert_file_exists "${FAKE_PROJECT}/config/dev-tools/stylelint.config.js"
  assert_file_exists "${FAKE_PROJECT}/config/dev-tools/.prettierignore"
  assert_file_exists "${FAKE_PROJECT}/config/dev-tools/.stylelintignore"
  assert_file_exists "${FAKE_PROJECT}/config/dev-tools/.markdownlint.json"
  assert_file_exists "${FAKE_PROJECT}/config/dev-tools/.markdownlintignore"
}

# Root bridges
# ================

@test "setup-project.sh --publish=quality creates the ESLint bridge at the root" {
  cd "$FAKE_PROJECT"

  run bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=quality

  assert_file_exists "${FAKE_PROJECT}/eslint.config.mjs"
  run grep -F "export { default } from './config/dev-tools/eslint.config.js'" "${FAKE_PROJECT}/eslint.config.mjs"
  [ "$status" -eq 0 ]
}

@test "setup-project.sh --publish=style creates the Prettier and Stylelint bridges at the root" {
  cd "$FAKE_PROJECT"

  run bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=style

  assert_file_exists "${FAKE_PROJECT}/prettier.config.mjs"
  assert_file_exists "${FAKE_PROJECT}/stylelint.config.mjs"
  assert_file_exists "${FAKE_PROJECT}/.markdownlint.json"
}

@test "setup-project.sh does not create a bridge when the project has its own config" {
  cd "$FAKE_PROJECT"
  echo "export default []" > "${FAKE_PROJECT}/eslint.config.js"

  run bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=quality

  [ ! -f "${FAKE_PROJECT}/eslint.config.mjs" ]
  assert_file_exists "${FAKE_PROJECT}/config/dev-tools/eslint.config.js"
}

@test "setup-project.sh --publish=testing creates the Vitest bridge at the root" {
  cd "$FAKE_PROJECT"

  run bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=testing

  assert_file_exists "${FAKE_PROJECT}/vitest.config.mjs"
  run grep -F "export { default } from './config/dev-tools/vitest.config.js'" "${FAKE_PROJECT}/vitest.config.mjs"
  [ "$status" -eq 0 ]
}

@test "setup-project.sh does not create a Vitest bridge when the project has a vite.config" {
  cd "$FAKE_PROJECT"
  echo "export default {}" > "${FAKE_PROJECT}/vite.config.js"

  run bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=testing

  [ ! -f "${FAKE_PROJECT}/vitest.config.mjs" ]
}

@test "setup-project.sh --publish=style copies the ignore files at the root" {
  cd "$FAKE_PROJECT"

  run bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=style

  for name in .prettierignore .stylelintignore .markdownlintignore; do
    assert_file_exists "${FAKE_PROJECT}/${name}"
    run cmp "${FAKE_PROJECT}/${name}" "${FAKE_PROJECT}/config/dev-tools/${name}"
    [ "$status" -eq 0 ]
  done
}

@test "setup-project.sh keeps the ignore file that the project already has at the root" {
  cd "$FAKE_PROJECT"
  echo "my-own-folder/" > "${FAKE_PROJECT}/.prettierignore"

  run bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=style

  run cat "${FAKE_PROJECT}/.prettierignore"
  [ "$output" = "my-own-folder/" ]
}

@test "setup-project.sh --force refreshes the ignore file that the project has at the root" {
  cd "$FAKE_PROJECT"
  echo "my-own-folder/" > "${FAKE_PROJECT}/.prettierignore"

  run bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=style --force

  run cmp "${FAKE_PROJECT}/.prettierignore" "${FAKE_PROJECT}/config/dev-tools/.prettierignore"
  [ "$status" -eq 0 ]
}

@test "setup-project.sh --publish creates the thin files and the ignore copies at the root" {
  cd "$FAKE_PROJECT"

  run bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish

  for name in eslint.config.mjs prettier.config.mjs stylelint.config.mjs vitest.config.mjs .markdownlint.json \
    .prettierignore .stylelintignore .markdownlintignore; do
    assert_file_exists "${FAKE_PROJECT}/${name}"
  done
}

# --publish=all
# ================

@test "setup-project.sh --publish creates all config files" {
  cd "$FAKE_PROJECT"

  run bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish

  assert_file_exists "${FAKE_PROJECT}/config/dev-tools/eslint.config.js"
  assert_file_exists "${FAKE_PROJECT}/config/dev-tools/prettier.config.js"
  assert_file_exists "${FAKE_PROJECT}/config/dev-tools/stylelint.config.js"
  assert_file_exists "${FAKE_PROJECT}/config/dev-tools/.markdownlint.json"
  assert_file_exists "${FAKE_PROJECT}/config/dev-tools/.markdownlintignore"
  assert_file_exists "${FAKE_PROJECT}/config/dev-tools/vitest.config.js"
  assert_file_exists "${FAKE_PROJECT}/tsconfig.json"
}

# Helper - simulate a Laravel app project
# ================

setup_fake_laravel_project() {
  touch "${FAKE_PROJECT}/artisan"
  mkdir -p "${FAKE_PROJECT}/resources/js"
}

# --publish=gitlab-ci (npm-package type - default fake project)
# ================

@test "setup-project.sh --publish=gitlab-ci creates .gitlab-ci.yml for npm-package" {
  cd "$FAKE_PROJECT"

  run bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=gitlab-ci

  assert_file_exists "${FAKE_PROJECT}/.gitlab-ci.yml"
}

@test "published .gitlab-ci.yml includes zairakai/npm-packages/js-dev-tools project" {
  cd "$FAKE_PROJECT"
  bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=gitlab-ci

  run grep -q "zairakai/npm-packages/js-dev-tools" "${FAKE_PROJECT}/.gitlab-ci.yml"
  [ "$status" -eq 0 ]
}

@test "published .gitlab-ci.yml references pipeline-js-package.yml" {
  cd "$FAKE_PROJECT"
  bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=gitlab-ci

  run grep -q "pipeline-js-package.yml" "${FAKE_PROJECT}/.gitlab-ci.yml"
  [ "$status" -eq 0 ]
}

# --publish=gitlab-ci (laravel-app type - fake project with artisan)
# ================

@test "setup-project.sh --publish=gitlab-ci creates .gitlab/pipeline-js-app.yml for laravel-app" {
  setup_fake_laravel_project
  cd "$FAKE_PROJECT"

  run bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=gitlab-ci

  assert_file_exists "${FAKE_PROJECT}/.gitlab/pipeline-js-app.yml"
}

@test "--publish=gitlab-ci (laravel) creates .gitlab-ci.yml when none exists" {
  setup_fake_laravel_project
  cd "$FAKE_PROJECT"
  bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=gitlab-ci

  assert_file_exists "${FAKE_PROJECT}/.gitlab-ci.yml"
}

@test "--publish=gitlab-ci (laravel) injects include into existing .gitlab-ci.yml" {
  setup_fake_laravel_project
  cd "$FAKE_PROJECT"

  # Create a pre-existing .gitlab-ci.yml (like the PHP one)
  echo "# Existing PHP pipeline" > "${FAKE_PROJECT}/.gitlab-ci.yml"
  echo "include:" >> "${FAKE_PROJECT}/.gitlab-ci.yml"
  echo "  - project: 'zairakai/packagist/laravel-dev-tools'" >> "${FAKE_PROJECT}/.gitlab-ci.yml"

  bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=gitlab-ci

  run grep -q "pipeline-js-app.yml" "${FAKE_PROJECT}/.gitlab-ci.yml"
  [ "$status" -eq 0 ]
}

@test "--publish=gitlab-ci (laravel) does not duplicate injection" {
  setup_fake_laravel_project
  cd "$FAKE_PROJECT"

  # First injection
  bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=gitlab-ci

  # Second injection - should be skipped
  run bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=gitlab-ci

  count="$(grep -c "pipeline-js-app.yml" "${FAKE_PROJECT}/.gitlab-ci.yml" || echo 0)"
  [ "$count" -eq 1 ]
}

# --force
# ================

@test "--force overwrites an existing published file" {
  cd "$FAKE_PROJECT"

  # First publish
  bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=eslint

  # Modify the published file
  echo "// modified" >> "${FAKE_PROJECT}/config/dev-tools/eslint.config.js"

  # Force overwrite
  bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=eslint --force

  # File should no longer contain the modification
  run grep -q "// modified" "${FAKE_PROJECT}/config/dev-tools/eslint.config.js"
  [ "$status" -ne 0 ]
}

# ci-quality.sh - structure checks
# ================

@test "ci-quality.sh uses error counter pattern" {
  run grep -q "init_error_counter" "${SCRIPT_DIR}/ci-quality.sh"
  [ "$status" -eq 0 ]
}

@test "ci-quality.sh uses run_check pattern" {
  run grep -q "run_check" "${SCRIPT_DIR}/ci-quality.sh"
  [ "$status" -eq 0 ]
}

@test "ci-quality.sh exits with error count" {
  run grep -q "exit_with_error_count" "${SCRIPT_DIR}/ci-quality.sh"
  [ "$status" -eq 0 ]
}

# extension type (fake project with browsers.json and manifests/base.json)
# ================

setup_fake_extension_project() {
  echo '[{"id":"chromium","label":"Chromium","manifest":"manifests/chromium.json"}]' > "${FAKE_PROJECT}/browsers.json"
  mkdir -p "${FAKE_PROJECT}/manifests"
  echo '{}' > "${FAKE_PROJECT}/manifests/base.json"
}

@test "setup-project.sh --publish=gitlab-ci publishes nothing for an extension" {
  setup_fake_extension_project
  cd "$FAKE_PROJECT"

  run bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=gitlab-ci

  [ "$status" -eq 0 ]
  [[ "$output" =~ "extension" ]]
  [ ! -f "${FAKE_PROJECT}/.gitlab-ci.yml" ]
}

@test "setup-project.sh --publish=governance publishes only the code of conduct for an extension" {
  setup_fake_extension_project
  cd "$FAKE_PROJECT"

  run bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=governance

  [ "$status" -eq 0 ]
  assert_file_exists "${FAKE_PROJECT}/CODE_OF_CONDUCT.md"
  [ ! -f "${FAKE_PROJECT}/CONTRIBUTING.md" ]
  [ ! -f "${FAKE_PROJECT}/SECURITY.md" ]
}

@test "setup-project.sh --publish=governance publishes the three files for a package" {
  cd "$FAKE_PROJECT"

  run bash "node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh" --publish=governance

  [ "$status" -eq 0 ]
  assert_file_exists "${FAKE_PROJECT}/CODE_OF_CONDUCT.md"
  assert_file_exists "${FAKE_PROJECT}/CONTRIBUTING.md"
  assert_file_exists "${FAKE_PROJECT}/SECURITY.md"
}

# Common root files
# ================

# Runs the setup in the fake project, named $1. The tests stay in it: they never write in this repository.
setup_named_project() {
  cd "$FAKE_PROJECT" || return 1
  printf '{\n  "name": "%s"\n}\n' "$1" > package.json
  run bash node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh "${@:2}"
  [ "$status" -eq 0 ]
}

@test "setup creates the root files of a @zairakai npm package" {
  setup_named_project "@zairakai/sample"

  cmp .npmrc "${PROJECT_ROOT}/.npmrc"
  cmp .gitattributes "${PROJECT_ROOT}/.gitattributes"
  cmp LICENSE "${PROJECT_ROOT}/LICENSE"
}

@test "setup writes no license in a package of another scope" {
  setup_named_project "acme-sample"

  assert_file_exists .npmrc
  [ ! -e LICENSE ]
}

@test "setup keeps a modified root file, in CI too" {
  echo "registry=https://example.test" > "${FAKE_PROJECT}/.npmrc"

  CI=true setup_named_project "@zairakai/sample"

  [ "$(cat .npmrc)" = "registry=https://example.test" ]
}

@test "setup --force replaces a modified root file" {
  echo "registry=https://example.test" > "${FAKE_PROJECT}/.npmrc"

  setup_named_project "@zairakai/sample" --force

  cmp .npmrc "${PROJECT_ROOT}/.npmrc"
}

@test "the root stubs are the files of this package" {
  cmp "${PROJECT_ROOT}/stubs/root/npmrc.stub" "${PROJECT_ROOT}/.npmrc"
  cmp "${PROJECT_ROOT}/stubs/root/gitattributes.stub" "${PROJECT_ROOT}/.gitattributes"
  cmp "${PROJECT_ROOT}/stubs/root/LICENSE.stub" "${PROJECT_ROOT}/LICENSE"
}
