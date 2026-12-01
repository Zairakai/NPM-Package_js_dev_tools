#!/usr/bin/env bats
#
# Unit Tests - Repository Structure
# The files of the repository itself (not of the npm package) and the contents that must stay, or be corrected with the
# test that names them. They run against the source tree.
#

load '../helpers/test_helper'

setup() {
  setup_test_env
}

teardown() {
  teardown_test_env
}

# Files of the root
# ================

@test "the files of the repository are at the root" {
  for file in LICENSE README.md SECURITY.md CONTRIBUTING.md CODE_OF_CONDUCT.md package.json package-lock.json \
    .editorconfig .gitattributes .gitignore .npmrc .gitlab-ci.yml Makefile knip.config.js; do
    assert_file_exists "${PROJECT_ROOT}/${file}"
  done
}

@test "the thin files for the editor are at the root and re-export config/" {
  for tool in eslint prettier stylelint vitest; do
    assert_file_exists "${PROJECT_ROOT}/${tool}.config.mjs"
    assert_file_contains "${PROJECT_ROOT}/${tool}.config.mjs" "export { default } from './config/${tool}.config.js'"
  done
}

@test "the root markdownlint file and tsconfig.json extend config/" {
  assert_file_contains "${PROJECT_ROOT}/.markdownlint.json" "./config/.markdownlint.json"
  assert_file_contains "${PROJECT_ROOT}/tsconfig.json" "./config/tsconfig.base.json"
}

@test "the ignore files at the root are copies of the ones in config/" {
  for file in .markdownlintignore .prettierignore .stylelintignore; do
    assert_same_file "${PROJECT_ROOT}/${file}" "${PROJECT_ROOT}/config/${file}"
  done
}

@test "the ignore files hold the folders of Laravel" {
  for file in .markdownlintignore .prettierignore .stylelintignore; do
    assert_file_contains "${PROJECT_ROOT}/config/${file}" "storage/"
    assert_file_contains "${PROJECT_ROOT}/config/${file}" "bootstrap/cache/"
  done
}

@test "the assets hold the icon and the banner, in both formats" {
  for file in icon.png icon.svg banner.png banner.svg; do
    assert_file_exists "${PROJECT_ROOT}/assets/${file}"
  done
}

# The base
# ================

@test "package.json requires the base 3" {
  assert_file_contains "${PROJECT_ROOT}/package.json" '"@stanislas-poisson/js-dev-tools": "^3.'
}

@test "config/ re-exports or extends the base, which holds the rules" {
  for tool in eslint prettier stylelint vitest; do
    assert_file_contains "${PROJECT_ROOT}/config/${tool}.config.js" "@stanislas-poisson/js-dev-tools"
  done
  assert_file_contains "${PROJECT_ROOT}/config/tsconfig.base.json" "@stanislas-poisson/js-dev-tools/config/tsconfig.base.json"
  assert_file_contains "${PROJECT_ROOT}/config/.markdownlint.json" "@stanislas-poisson/js-dev-tools/config/.markdownlint.json"
}

@test "the Stylelint scripts lint the SCSS, CSS and Vue files" {
  for script in stylelint stylelint-fix; do
    for extension in scss css vue; do
      assert_file_contains "${PROJECT_ROOT}/scripts/${script}.sh" "src/**/*.${extension}"
      assert_file_contains "${PROJECT_ROOT}/scripts/${script}.sh" "resources/**/*.${extension}"
    done
  done
}

@test "quality-fix runs Stylelint before Prettier, which formats again the style attributes that Stylelint fixes" {
  assert_file_contains "${PROJECT_ROOT}/tools/make/quality.mk" "quality-fix:: eslint-fix stylelint-fix prettier-fix markdownlint-fix"
}

@test "config/stylelint.config.js re-exports the names of the base, for createStylelintConfig" {
  assert_file_contains "${PROJECT_ROOT}/config/stylelint.config.js" "export * from '@stanislas-poisson/js-dev-tools/stylelint'"
}

# Documentation
# ================

@test "the README opens with the banner" {
  assert_file_contains "${PROJECT_ROOT}/README.md" "assets/banner.png"
  run head -n 1 "${PROJECT_ROOT}/README.md"
  [[ "$output" == '<p align="center">' ]]
}

@test "the title of the README is the name of the project, without code" {
  run grep -m1 '^# ' "${PROJECT_ROOT}/README.md"
  [ "$status" -eq 0 ]
  [ "$output" = "# JS Dev Tools" ]
}

@test "the README folds its long sections in details" {
  assert_file_contains "${PROJECT_ROOT}/README.md" "<details>"
  assert_file_contains "${PROJECT_ROOT}/README.md" "<summary>"
}

@test "the documentation site keeps its sources" {
  for file in package.json package-lock.json astro.config.mjs scripts/extract.mjs scripts/project.mjs scripts/generate.mjs scripts/publish.sh \
    src/route-middleware.ts src/components/VersionSelect.astro src/components/Footer.astro data/reasons.json data/intros.json; do
    assert_file_exists "${PROJECT_ROOT}/docs/${file}"
  done
}

@test "only the latest version of the documentation is indexed, at the root of the site" {
  assert_file_contains "${PROJECT_ROOT}/docs/src/route-middleware.ts" "canonical"
  assert_file_contains "${PROJECT_ROOT}/docs/src/route-middleware.ts" "noindex"
}

@test "the documentation site does not let Markdown replace the hyphens and the quotes of the pages" {
  assert_file_contains "${PROJECT_ROOT}/stubs/docs/astro.config.mjs.stub" "smartypants: false"
  assert_file_contains "${PROJECT_ROOT}/docs/astro.config.mjs" "smartypants: false"
}

@test "the documentation site of the package is the one that the setup publishes (stubs/docs)" {
  for file in astro.config.mjs scripts/site.mjs scripts/generate.mjs scripts/publish.sh data/site.json \
    src/content.config.ts src/route-middleware.ts src/styles/custom.css \
    src/components/Footer.astro src/components/RepositoryLink.astro src/components/VersionSelect.astro; do
    assert_file_exists "${PROJECT_ROOT}/stubs/docs/${file}.stub"
    run cmp "${PROJECT_ROOT}/stubs/docs/${file}.stub" "${PROJECT_ROOT}/docs/${file}"
    [ "$status" -eq 0 ]
  done
}

@test "the setup publishes the documentation site, in all and as a group" {
  assert_file_contains "${PROJECT_ROOT}/scripts/setup-project.sh" '["docs"]="docs"'
  assert_file_contains "${PROJECT_ROOT}/scripts/setup-project.sh" "publish_docs()"
  assert_file_contains "${PROJECT_ROOT}/scripts/setup-state.sh" "SETUP_GROUPS=(quality style testing docs)"
}

@test "the generated pages and assets of the documentation are not committed, nor published to npm" {
  assert_file_contains "${PROJECT_ROOT}/.gitignore" "/docs/src/content/docs/"
  assert_file_contains "${PROJECT_ROOT}/.gitignore" "/docs/node_modules"
  assert_file_not_contains "${PROJECT_ROOT}/package.json" '"docs/"'
}

@test "the pipeline publishes the documentation with the script of the project" {
  assert_file_contains "${PROJECT_ROOT}/.gitlab/ci/parts/publish.yml" "bash docs/scripts/publish.sh"
}

# Git
# ================

@test ".gitignore starts with the standard block of the handbook" {
  for text in "# JetBrains (PhpStorm, WebStorm)" "# Visual Studio Code and derivatives" "# Other editors" \
    "# AI assistants" "AGENTS.md" "CLAUDE.md" "GEMINI.md" "*.local.md"; do
    assert_file_contains "${PROJECT_ROOT}/.gitignore" "$text"
  done
}

@test ".gitattributes normalizes the line endings and keeps the Markdown diffs" {
  assert_file_contains "${PROJECT_ROOT}/.gitattributes" "* text=auto eol=lf"
  assert_file_contains "${PROJECT_ROOT}/.gitattributes" "*.md diff=markdown"
}

@test ".npmrc keeps the engine and audit settings" {
  assert_file_contains "${PROJECT_ROOT}/.npmrc" "engine-strict=true"
}

# Settings that must stay
# ================

@test ".editorconfig has the 80 columns of the style guides for JavaScript and the shell" {
  assert_file_contains "${PROJECT_ROOT}/.editorconfig" "[*.{cjs,cts,js,mjs,mts,ts}]"
  assert_file_contains "${PROJECT_ROOT}/.editorconfig" "[*.{bash,bats,sh}]"
  assert_file_contains "${PROJECT_ROOT}/.editorconfig" "max_line_length = 80"
  assert_file_not_contains "${PROJECT_ROOT}/.editorconfig" "max_line_length = 120"
}

@test "the commit-msg stub limits the subject to 50 characters" {
  assert_file_contains "${PROJECT_ROOT}/stubs/githooks/commit-msg" "-gt 50"
  assert_file_not_contains "${PROJECT_ROOT}/stubs/githooks/commit-msg" "-gt 72"
}

# Writing rules
# ================

# The long dashes are written with their bytes: this file does not hold them. Only the titles of the sections of the
# Makefiles (## -- title --) keep them: make help recognizes them.
@test "no long dash (em or en) outside of the titles of the Makefile sections" {
  cd "${PROJECT_ROOT}"
  local em en
  em="$(printf '\xe2\x80\x94')"
  en="$(printf '\xe2\x80\x93')"

  run bash -c "git grep -nIF -e '${em}' -e '${en}' -- . ':!package-lock.json' ':!docs/package-lock.json' | grep -vF ':## ${em}${em} '"

  [ "$status" -eq 1 ]
  [ -z "$output" ]
}
