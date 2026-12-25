<p align="center">
  <img src="https://gitlab.com/zairakai/npm-packages/js-dev-tools/-/raw/main/assets/banner.png" width="720" alt="JS Dev Tools: the development toolkit of the Zairakai JavaScript and TypeScript projects" style="display: block; width: 100%; max-width: 720px; margin: 0 auto;">
</p>

# JS Dev Tools

[![Main][pipeline-main-badge]][pipeline-main-link]
[![Develop][pipeline-develop-badge]][pipeline-develop-link]
[![Coverage][coverage-badge]][pipeline-main-link]

[![npm][npm-badge]][npm-link]
[![Base][base-badge]][base]
[![Docs][docs-badge]][docs]
[![GitLab Release][gitlab-release-badge]][gitlab-release]
[![License][license-badge]][license]

[![Node.js][node-badge]][node]
[![ESLint][eslint-badge]][eslint]
[![Prettier][prettier-badge]][prettier]
[![Stylelint][stylelint-badge]][stylelint]
[![Vitest][vitest-badge]][vitest]
[![Knip][knip-badge]][knip]

One unified toolkit to set up JavaScript/TypeScript quality tooling. Context-aware by default: it adapts to both standalone packages and full-stack applications.

## Why @zairakai/js-dev-tools?

| Concept | Benefit |
| :--- | :--- |
| **Unified Logic** | The same quality gate for all your projects. Only the target (package or app) changes, not the rigor. |
| **Concentrated Configs** | Centralized, opinionated configurations for all your tools. Avoid configuration drift across projects. |
| **Unified Workflow** | One set of `make` commands to rule them all. Whether it's a small library or a large application, the quality gate remains the same. |
| **Auto-Syncing CI** | Automatically updates GitLab CI ref tags in your `.gitlab-ci.yml` when you update the package. Keep your pipelines current without manual effort. |
| **Shared base** | The ESLint, Prettier, Stylelint, Vitest, TypeScript and markdownlint rules live in [`@stanislas-poisson/js-dev-tools`](https://github.com/Stanislas-Poisson/js-dev-tools), which this package requires. The paths of this package (`@zairakai/js-dev-tools/eslint`, `/prettier`, ...) stay the same. |
| **Zero Friction** | Automated setup script handles the heavy lifting on install. |

## Features

| Tool | Responsibility |
| :--- | :--- |
| **ESLint** | Flat config with TypeScript, Vue 3, and import rules. |
| **Prettier** | The defaults of Prettier (80 columns), with the PHP and Blade plugins and the sorting of the imports. |
| **Stylelint** | SCSS linting with the property order of the style guides, and `createStylelintConfig` to change it. |
| **Markdownlint** | Consistent Markdown across all documentation. |
| **Vitest** | Unit testing with v8 coverage of every file of `src/`: 75 % required, 90 % as the good level. |
| **Knip** | Dead code and unused dependency detection. |
| **TypeScript** | Shared `tsconfig.base.json` for TypeScript 6 and the web: strict mode, unchecked indexed access, isolated modules. |
| **GitLab CI** | Reusable pipeline templates for npm packages and Laravel full-stack. |
| **Git Hooks** | Automated quality checks, ticket prefixing and a commit subject of 50 characters at most. |
| **Makefile** | Unified `make quality`, `make test`, `make ci` targets (delegated to core). |
| **Shell Scripts** | Automated setup and config publishing. |

On install, the `postinstall` script sets the project up (Makefile, `.editorconfig`, the ESLint baseline, and in an npm package `.npmrc`, `.gitattributes` and `LICENSE`). What it does, what triggers it and how it keeps the files that a project already has are on the page [Install and setup](https://js-dev-tools-3fa149.gitlab.io/project/install/).

## Documentation

The [documentation site][docs] is generated from the files of the package, for every released version (selector at the top right, `next` is `main`):

- [Install and setup](https://js-dev-tools-3fa149.gitlab.io/project/install/): how the package installs itself, what triggers it, how it keeps the files that a project already has (`config/dev-tools/`, the thin files at the root, the backups), and the documentation site that it publishes;
- [Makefile targets](https://js-dev-tools-3fa149.gitlab.io/project/make/), [Git hooks](https://js-dev-tools-3fa149.gitlab.io/project/hooks/) and [GitLab CI](https://js-dev-tools-3fa149.gitlab.io/project/ci/): what each one does;
- one page for each tool (ESLint, Prettier, Stylelint, Vitest, TypeScript, markdownlint): every setting of the configuration that a project gets, with its value and what it does.

Build it with `cd docs && npm ci && npm run dev`. It is published with GitLab Pages from `main`: see [CONTRIBUTING.md](CONTRIBUTING.md#documentation-site).

## Install

```bash
npm install --save-dev @zairakai/js-dev-tools
```

For Laravel full-stack projects, pair with `zairakai/laravel-dev-tools`:

```bash
composer require --dev zairakai/laravel-dev-tools
npm install --save-dev @zairakai/js-dev-tools
php artisan dev-tools:publish --fullstack
```

## Project types

The type is detected from the files of the project, and it decides what is published and which targets exist.

| Type | Detected by | Difference |
| :--- | :--- | :--- |
| `npm-package` | default | pipeline, documentation site and the three governance files |
| `laravel-app` | `artisan` and `resources/js` | delegates to `laravel-dev-tools` for the full-stack pipeline |
| `extension` | `browsers.json` and `manifests/base.json` | adds `make dev`, `package`, `e2e`, `browsers`, `browser-add` and `browser-remove`, which run in the Node image like the other tools (`make e2e` runs on the host: the browser needs a screen); ESLint checks and fixes the whole project, not only `src/` (the tools, the tests and the config of the build are code too); publishes no pipeline, no documentation site, and only the code of conduct (the guide and the policy come with the extension template) |

## Usage

```bash
make help          # every target, as the site lists them
make quality       # eslint + prettier + stylelint + knip + markdownlint + shellcheck
make quality-fix   # auto-fix all fixable issues
make test          # vitest
make ci            # full pipeline simulation
```

All the targets are on the page [Makefile targets](https://js-dev-tools-3fa149.gitlab.io/project/make/). The same checks are npm scripts, for the projects that prefer them: `npm run quality`, `npm run quality:fix`, and one per tool (`eslint`, `prettier`, `stylelint`, `markdownlint`, `knip`, each with `:fix` when the tool can fix). They run the same scripts as `make`.

## Configuration

Extend the shared configs in your project files:

<details>
<summary>Configuration examples for each tool</summary>

```js
// eslint.config.js
export { default } from '@zairakai/js-dev-tools/eslint'

// prettier.config.js
export { default } from '@zairakai/js-dev-tools/prettier'

// stylelint.config.js
export { default } from '@zairakai/js-dev-tools/stylelint'

// vitest.config.js
import baseConfig from '@zairakai/js-dev-tools/vitest'
import { defineConfig } from 'vitest/config'
export default defineConfig({ ...baseConfig, test: { ...baseConfig.test } })
```

```json
// tsconfig.json
{ "extends": "@zairakai/js-dev-tools/tsconfig" }
```

```js
// stylelint.config.js: to add, remove or move a property of the order
import { createStylelintConfig } from '@zairakai/js-dev-tools/stylelint'

export default createStylelintConfig({
  properties: (list) => list.filter((property) => property !== 'float'),
})
```

</details>

## Tests and coverage

`make test-coverage` and the job `js:test` of the pipeline run Vitest with coverage. The reports are in `coverage/`: the HTML report, `lcov.info`, `cobertura-coverage.xml` (the coverage of the merge request) and `junit.xml` (the test report of the merge request). The coverage counts **every file of `src/`**, tested or not: a file that no test imports lowers it. The base requires 75 % of the lines, functions, branches and statements, and shows 90 % as the good level.

<details>
<summary>Lowering a threshold in a project</summary>

A project that is below lowers the threshold in its own file, and raises it again as it adds tests:

```js
// vitest.config.js
import baseConfig from '@zairakai/js-dev-tools/vitest'
import { defineConfig, mergeConfig } from 'vitest/config'

export default mergeConfig(baseConfig, defineConfig({ test: { coverage: { thresholds: { lines: 60 } } } }))
```

</details>

The tests do not use globals: `describe`, `it` and `expect` are imported from `vitest`. `coverage/` is ignored by Git and by the tools.

## Publishing the configs

`bash node_modules/@zairakai/js-dev-tools/scripts/setup-project.sh --publish` writes the configurations in `config/dev-tools/` and the documentation site in `docs/`, never overwriting a file that the project changed (unless `--force`, after a copy in `.dev-tools-backup/`). One group or one file can be published (`--publish=style`, `--publish=docs`, `--publish=tsconfig`...), and `make setup-check`, `make setup-update` and `make uninstall` keep the project up to date.

The files that are published, the rule for each kind of file, the thin files of the root and the full-stack case are on the page [Install and setup](https://js-dev-tools-3fa149.gitlab.io/project/install/).

## Skipped tools

A script ends well, with a "skipping" message, when the project has nothing for its tool: `typecheck` needs no
`tsconfig.json` in a project without TypeScript. To leave a tool out on purpose, list it in `DEV_TOOLS_SKIP`
(`eslint`, `stylelint`, `typecheck`, `test`), in the `Makefile` of the project or in the variables of its pipeline:

```make
export DEV_TOOLS_SKIP := stylelint
```

## GitLab CI pipeline templates

The published `.gitlab-ci.yml` of a package holds the installed version as its `ref`. It is written again by a publication:
the jobs of the project go in `.gitlab/ci/project.yml`, which it includes when the file exists and never overwrites.

Include in your consumer project's `.gitlab-ci.yml`:

```yaml
# npm package pipeline
include:
  - project: 'zairakai/npm-packages/js-dev-tools'
    ref: 1.0.0          # pin to a release tag for reproducible builds
    file: '.gitlab/ci/pipeline-js-package.yml'

variables:
  CACHE_KEY: "my-package-v2"
  NPM_PACKAGE_NAME: "@myorg/my-package"
```

Available templates:

- `.gitlab/ci/pipeline-js-package.yml`: security → install → validate → quality → test → build → publish → release
- `.gitlab/ci/pipeline-js-app.yml`: JS quality + test jobs for Laravel full-stack apps

Both files are entry points: the jobs are in `.gitlab/ci/parts/`, one file per role, and the application includes the parts it needs and none of what only a package does.

<details>
<summary>The parts of the pipelines</summary>

| Part | Jobs | Package | Application |
| :--- | :--- | :---: | :---: |
| `base.yml` | workflow, runner, variables, hidden jobs | yes | yes |
| `security.yml` | secret detection, check of the tag | yes | yes |
| `quality.yml` | install, validate, quality (including `js:quality:security`, the npm audit that fails on an advisory), test | yes | yes |
| `updates.yml` | `deps:update`, `deps:audit`, `deps:release`, `deps:tag` | yes | yes |
| `publish.yml` | build, publish, release, documentation, `deps:cascade` | yes | no |

</details>

## Automatic updates

The pipeline template updates the dependencies of a project by itself, and this package starts the update of the projects that use it. The rules are in the handbook (`policies/dependency-management.md` and `policies/versioning.md`).

<details>
<summary>The rules of the automatic updates</summary>

- A weekly schedule with the variable `UPDATE_DEPENDENCIES=true`, or a pipeline started by the cascade, runs `deps:update`: it takes the **minor and patch** updates after a cooling period, opens a merge request into `develop` and merges it **when its pipeline succeeds**. Major versions are never applied.
- `deps:release` brings `develop` into `main` after such an update, and `deps:tag` tags `main` when a published range (`dependencies`, `peerDependencies`) changed. A project that changed only its development dependencies is not tagged: its published archive is the same.
- After the publication of a tag, `deps:cascade` waits for the version to be on the registry, then starts the update of the projects that have a `.dependency-update.json`.
- `make security-audit` runs `npm audit` and fails when it cannot run, or finds an advisory that is **high or critical** (the report is `build/reports/npm-audit.json`; the others are listed and do not block, and an unknown severity counts as a medium one). It is the level at which the daily `deps:audit` fixes an advisory at once with `AUTO_FIX=true`, and the rule is in one place, `audit-check` of `update-dependencies.mjs`. The job `js:quality:security` runs it on every pipeline for information: it shows the advisory and does not block the pipeline (`allow_failure`), the daily audit takes care of it. In a full-stack project, the Composer audit runs first, with the same level, then this one.
- The packages of the [dependency policy](https://gitlab.com/zairakai/dependency-policy) (`node.json`) are never updated. `node node_modules/@zairakai/js-dev-tools/scripts/update-dependencies.mjs policy-check <ref>` fails when the change since `<ref>` updates one of them in `package.json` or `package-lock.json`; it only reads, so it runs on GitHub as well.
- `dependabot-sync` rewrites the ignore rules of `.github/dependabot.yml`, between `# BEGIN dependency-policy (npm)` and `# END dependency-policy (npm)`, with one rule per package of the policy: the policy is the only place where a package is held back.

The same script serves the PHP projects (`composer.json`): a job in the PHP image runs `composer update`, then this script commits, signs and opens the merge request, and `deps:tag` looks at `require` only. The jobs that sign (`deps:update`, `deps:tag`) run on an exact version of the node image (`NODE_UPDATE_IMAGE`, published on Docker Hub), because they need `gpg` and the image of the runner is not updated by itself.

The exceptions of a project live in `.dependency-update.json` at its root (everything is optional):

```json
{
  "reject": ["typescript", "vue-tsc"],
  "cooldown": "3d",
  "tag": { "when": "runtime", "level": "patch" },
  "cascade": { "groups": ["zairakai/npm-packages"] }
}
```

`tag.when` is `runtime` (default), `always` or `never`, and `tag.level` is `patch` (default) or `minor`. Only the projects that others depend on need a `cascade`. The group variable `GITLAB_TOKEN` is used to open the merge requests and to tag.

</details>

## Development

```bash
make quality          # full quality check
make test-all         # vitest + bats
make bats             # shell script tests only
make doctor           # environment diagnostics
```

See [CONTRIBUTING.md](CONTRIBUTING.md). Security reports: [SECURITY.md](SECURITY.md).

## Getting help

[![License][license-badge]][license]
[![Security Policy][security-badge]][security]
[![Issues][issues-badge]][issues]

Made by [Zairakai][ecosystem].

## Statistics

<details>
<summary>Show the statistics</summary>

<p style="display: grid; grid-template-columns: repeat(auto-fit, minmax(340px, 1fr)); gap: 8px; max-width: 888px; margin: 0 auto;">
  <img src="https://gitlab.com/zairakai/gitlab-profile/-/raw/main/assets/projects/js-dev-tools.svg" width="440" style="width: 100%; max-width: 440px; justify-self: center;" alt="Statistics of js-dev-tools" />
  <img src="https://gitlab.com/zairakai/gitlab-profile/-/raw/main/assets/charts/projects/js-dev-tools/activity.svg" width="440" style="width: 100%; max-width: 440px; justify-self: center;" alt="Activity of js-dev-tools" />
  <img src="https://gitlab.com/zairakai/gitlab-profile/-/raw/main/assets/charts/projects/js-dev-tools/punch-card.svg" width="440" style="width: 100%; max-width: 440px; justify-self: center;" alt="Punch card of js-dev-tools" />
  <img src="https://gitlab.com/zairakai/gitlab-profile/-/raw/main/assets/charts/projects/js-dev-tools/releases.svg" width="440" style="width: 100%; max-width: 440px; justify-self: center;" alt="Releases of js-dev-tools" />
</p>

</details>

[pipeline-main-badge]: https://gitlab.com/zairakai/npm-packages/js-dev-tools/badges/main/pipeline.svg?ignore_skipped=true&key_text=Main
[pipeline-main-link]: https://gitlab.com/zairakai/npm-packages/js-dev-tools/-/commits/main
[pipeline-develop-badge]: https://gitlab.com/zairakai/npm-packages/js-dev-tools/badges/develop/pipeline.svg?ignore_skipped=true&key_text=Develop
[pipeline-develop-link]: https://gitlab.com/zairakai/npm-packages/js-dev-tools/-/commits/develop
[npm-badge]: https://img.shields.io/npm/v/@zairakai/js-dev-tools
[npm-link]: https://www.npmjs.com/package/@zairakai/js-dev-tools
[gitlab-release-badge]: https://img.shields.io/gitlab/v/release/zairakai/npm-packages/js-dev-tools?logo=gitlab
[gitlab-release]: https://gitlab.com/zairakai/npm-packages/js-dev-tools/-/releases
[license-badge]: https://img.shields.io/badge/license-MIT-blue.svg
[license]: ./LICENSE
[security-badge]: https://img.shields.io/badge/security-scanned-green.svg
[security]: ./SECURITY.md
[issues-badge]: https://img.shields.io/gitlab/issues/open-raw/zairakai%2Fnpm-packages%2Fjs-dev-tools?logo=gitlab&label=Issues
[issues]: https://gitlab.com/zairakai/npm-packages/js-dev-tools/-/issues
[node-badge]: https://img.shields.io/badge/node.js-%3E%3D24-green.svg?logo=node.js
[node]: https://nodejs.org
[eslint-badge]: https://img.shields.io/badge/code%20style-eslint-4B32C3.svg?logo=eslint
[eslint]: https://eslint.org
[prettier-badge]: https://img.shields.io/badge/formatter-prettier-F7B93E.svg?logo=prettier
[prettier]: https://prettier.io
[stylelint-badge]: https://img.shields.io/badge/css-stylelint-263238.svg?logo=stylelint
[stylelint]: https://stylelint.io
[ecosystem]: https://gitlab.com/zairakai
[docs]: https://js-dev-tools-3fa149.gitlab.io
[docs-badge]: https://img.shields.io/badge/docs-online-blue
[coverage-badge]: https://gitlab.com/zairakai/npm-packages/js-dev-tools/badges/main/coverage.svg?job=js:test&key_text=Coverage
[base-badge]: https://img.shields.io/npm/dependency-version/@zairakai/js-dev-tools/@stanislas-poisson/js-dev-tools?label=base
[base]: https://github.com/Stanislas-Poisson/js-dev-tools
[vitest-badge]: https://img.shields.io/badge/test-vitest-6E9F18.svg?logo=vitest
[vitest]: https://vitest.dev
[knip-badge]: https://img.shields.io/badge/dead%20code-knip-EC4899.svg
[knip]: https://knip.dev
