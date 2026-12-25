---
title: Install and setup
sidebar:
  label: Install and setup
  order: 0
tableOfContents:
  minHeadingLevel: 2
  maxHeadingLevel: 2
description: How the package installs itself in a project, what triggers it, and how it keeps the files that the project already has.
---

The package sets a project up when it is installed, then on demand. Nothing is merged: a file is written, kept, or replaced after a copy.

## Install

```bash
npm install --save-dev @zairakai/js-dev-tools
```

The `postinstall` script runs `setup-project.sh --silent`. Its failure never stops the installation.

## What the setup does

The project type is read first: a project with `artisan` and `resources/js` is a Laravel application, any other is an npm package.

- **Laravel application with `laravel-dev-tools`**: the setup hands over to `setup-package.sh --fullstack` of that package, which owns the Makefile and the `.editorconfig`.
- **Any other project**:
  1. `config/dev-tools/` is created.
  2. The `Makefile` is created when the project has none, or the includes of the package are added to the one it has (see below).
  3. `.editorconfig` is copied when the project has none.
  4. In an npm package, `.npmrc` and `.gitattributes` are copied when the project has none, and `LICENSE` too when the package is in the `@zairakai` scope. An existing file is kept, in CI too, and replaced only with `--force`, after a copy. `make uninstall` never removes `LICENSE`.
  5. The ESLint baseline is written in `config/dev-tools/eslint.config.js` when it is not there.
- **On every install and update**: if the `.gitlab-ci.yml` of the project includes the pipeline of this package, its `ref:` is set to the installed version.

## What triggers it

| Trigger                                      | What runs                                                                                                                 |
| :------------------------------------------- | :------------------------------------------------------------------------------------------------------------------------ |
| `npm install`, `npm update`                  | `setup-project.sh --silent` (the setup above, and the `ref:` of the CI file)                                              |
| `setup-project.sh --publish`                 | Publishes everything in the table below, the documentation site included. Not the governance files, nor the CI file       |
| `setup-project.sh --publish=<group or file>` | Publishes one group (`quality`, `style`, `testing`, `typescript`, `hooks`, `docs`, `governance`, `gitlab-ci`) or one file |
| `setup-project.sh --with-makefile`           | Creates the Makefile, or adds the includes to the one of the project                                                      |
| `make setup-check`                           | Tells which files are missing or different. Writes nothing                                                                |
| `make setup-update`                          | Publishes again the files that `setup-check` reports                                                                      |
| `make uninstall`                             | Removes the files that are still what the package publishes                                                               |

## The files that are published

Read from the registry of `setup-project.sh`:

<!-- published-files -->

The files of `config/dev-tools/` and of `docs/` are the project's: it edits them. The root of the project gets thin files for the editors (see below). The documentation site is published by its own handler, from `stubs/docs/` (see below).

## How the files that already exist are kept

Each kind of file has its own rule. `--force` is always an explicit choice.

| File                                                                      | When it does not exist                                           | When it exists                                                                                                                                                  |
| :------------------------------------------------------------------------ | :--------------------------------------------------------------- | :-------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Setup files (`.editorconfig`, the baseline of ESLint, the Makefile)       | Created                                                          | Kept, also when it is a symbolic link. With `--force` (or in CI), replaced: with `--force` a copy is made first, in CI none                                     |
| Published configurations (`--publish`)                                    | Copied                                                           | **Compared by SHA-256 with the file of the package.** The same: refreshed. Different: kept, reported as skipped, and replaced only with `--force`, after a copy |
| Governance files (`SECURITY.md`, `CONTRIBUTING.md`, `CODE_OF_CONDUCT.md`) | Written, with the address of the issues of the package filled in | Same rule as the published configurations. Only with `--publish=governance`, never in the default publication                                                   |
| `.gitlab/pipeline-js-app.yml`                                             | Copied, placeholders filled in                                   | Kept. With `--force`, replaced after a copy                                                                                                                     |
| `.gitlab-ci.yml`                                                          | Created, with the include                                        | The include is **added at the end**, once (a marker prevents a second time). With `--force`, a copy is made first                                               |
| Makefile of the project                                                   | Created                                                          | The includes of the package are **added at the end**, once, with a marker                                                                                       |
| Git hooks                                                                 | Linked                                                           | A hook of the project is renamed `<hook>.backup-<date>`, then the link is made                                                                                  |

A copy is made in `.dev-tools-backup/<date and time in UTC>/`, under the same path as the file. Nothing is merged: the project puts its own settings back from the copy.

## The thin files at the root of the project

The extensions of an editor look for the configuration at the root of the project, never in `config/dev-tools/`. A **thin file** is a file of the root that holds no rule: it points at the published configuration, or it is a copy of it. When a configuration is published, the root gets:

- **A bridge** (`eslint.config.mjs`, `prettier.config.mjs`, `stylelint.config.mjs`, `vitest.config.mjs`): for ESLint, Prettier, Stylelint and Vitest, a one-line file that re-exports the published file. It is created only when the project has no configuration of that tool yet. A `vite.config.*` counts for Vitest, which would read it.
- **A copy of the ignore files** (`.prettierignore`, `.stylelintignore`, `.markdownlintignore`): an ignore file cannot extend another one. It is created when the project has none, and `--force` refreshes it.
- **`.markdownlint.json`**, that extends `config/dev-tools/.markdownlint.json`, when the project has none.

The commands of the project (`make`, the npm scripts) read the configuration in this order: the root of the project, then `config/dev-tools/`, then `config/`, then the file of the package. `bash scripts/check-config-copies.sh` checks that the root and `config/dev-tools/` agree, and `SYNC=true` writes the copies of the root again.

## The documentation site

`setup-project.sh --publish=docs` (and `--publish`, which includes it) publishes the generic part of a documentation site in `docs/`: the Starlight configuration, the components, the generator (`scripts/generate.mjs`) and the publication script (`scripts/publish.sh`). They come from `stubs/docs/` of the package. The rule of the published configurations applies to each file: a file that the project changed is kept.

What only the project can write stays out of what is published:

- `docs/scripts/pages.mjs`: the pages that only this package can write (optional). Its default export receives the root of the package, the data and the site, and returns `{ pages }`.
- `docs/astro.extend.mjs`: what the package adds to the Starlight configuration (optional): plugins, groups of the menu, style sheets, Astro integrations and Vite options. A library adds its API reference here, and a library of components adds Vue for its live examples.
- `docs/data/index.md`: the home page, when the package writes it itself.
- `docs/scripts/pages.mjs` may return `skipMenu`, the folders of pages whose group of the menu the package writes itself.
- `docs/data/guides/*.md`: the guides, with their own front matter.
- `docs/data/site.json`: what the site says that `package.json` does not.

The generator reads `package.json` and the assets for the name, the repository, the author and the banner, writes a home page unless `pages.mjs` wrote one, and builds a menu with one group for each folder of pages. The job `pages` of the pipeline template runs `docs/scripts/publish.sh` after the publication of a release: each version is built from its own tag, and `main` as `next`.

**A full-stack project** (a Laravel application with `laravel-dev-tools`) has one site, made of the pages of the PHP tools and of the JS tools together. As for the CI file, the setup hands over to `laravel-dev-tools` (`setup-package.sh --publish=docs`), so that the full-stack stub has one single source. A version of `laravel-dev-tools` that does not publish it yet leaves the JS part, which is published here.

## Keeping the project up to date

- **`make setup-check`** compares what the package publishes now with the files of the project, generated in a temporary folder: nothing is written. It exits with 1 when a file is missing or different, and says what differs (the keys of a JSON file, or the number of lines). A different file can be a choice of the project or a file late on the package: the check cannot tell, it shows the difference. The default publication covers the groups `quality`, `style`, `testing` and `docs`; the hooks, the CI file, the governance files and `tsconfig.json` are the project's own once published.
- **`make setup-update`** publishes again the files that `setup-check` reports, and only those. A symbolic link is kept. A file that is replaced is copied in `.dev-tools-backup/` first. `DRY_RUN=true` lists the files and writes nothing.
- **`make uninstall`** removes the files that are still what the package publishes, and the Git hooks that the setup installed. A file that the project changed stays, unless `--force`. `--dry-run` lists the files. A copy is kept in `.dev-tools-backup/`.
