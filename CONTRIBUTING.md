# Contributing

> This project follows the [Zairakai Global Contributing Guide][handbook-contributing].  
> Please read it before contributing. The sections below document project-specific workflow.

---

## Development Workflow

| Step | Command / Action | Description |
| :--- | :--- | :--- |
| **1. Install** | `npm install && bash scripts/install-hooks.sh` | Install dependencies and set up git hooks. |
| **2. Branch** | `git checkout -b feature/#TICKET-name` | Create a feature branch from `develop`. |
| **3. Code** | *(your IDE)* | Implement your changes following quality standards. |
| **4. Quality** | `make quality` | Run the full quality gate. |
| **5. Test** | `make test-all` | Ensure all tests (Vitest + BATS) are passing. |
| **6. Commit** | `git commit -m "type(scope): #TICKET subject"` | Use [Conventional Commits][git-rules] format. |
| **7. Push** | `git push origin feature/#TICKET-name` | Push and open a Merge Request to `develop`. |

---

## Types of Contributions

| Type | Guidelines |
| :--- | :--- |
| **Bug Reports** | Use the issue template. Include minimal reproduction steps, expected vs actual behavior, and environment details. |
| **Feature Requests** | Describe the use case and problem solved. Provide example usage and check for existing issues. |
| **Config Updates** | For ESLint/Prettier/Stylelint in `config/`. Maintain backward compatibility and follow community standards. |
| **Make Targets** | For `.mk` files in `tools/make/`. Follow naming patterns and include help comments. |
| **Shell Scripts** | For `scripts/`. Ensure 100% ShellCheck compliance and use `config.sh` for logging. |

---

## Quality Targets

| Command | Tool | Description |
| :--- | :--- | :--- |
| `make quality` | All | Full static analysis and formatting gate. |
| `make quality-fix` | All | Apply the fixes that the tools can make. |
| `make eslint` | ESLint | Run JS/TS static analysis. |
| `make prettier` | Prettier | Check code formatting. |
| `make stylelint` | Stylelint | Run SCSS/CSS static analysis. |
| `make typecheck` | TSC | Run TypeScript type checking. |
| `make markdownlint` | Markdownlint | Validate Markdown documentation. |
| `make test` | Vitest | Run the unit tests. |
| `make test-coverage` | Vitest | Run the unit tests with the coverage report (`coverage/`): 75 % at least, as the base requires. |
| `make bats` | BATS | Run shell script integration tests. |

---

## Documentation site

The site lists every setting of the configuration that a project gets with this package, and what the package adds to a project (the Makefile targets, the Git hooks, the jobs of the GitLab CI templates). It is **generated** from the files of the package, so nothing is copied by hand and a page cannot drift from the code.

The site is the one that every package of the group gets: its generic part is in `stubs/docs/`, which `setup-project.sh --publish=docs` (and `--publish`) publishes in `docs/` of a project. **`stubs/docs/` is the source** (its files end with `.stub`, like the other stubs): the files of `docs/` that it publishes (the generator, the publication script, the components, the configuration) are copies, and a test keeps them identical. Change `stubs/docs/` first, then copy.

| Where | What |
| :--- | :--- |
| `stubs/docs/` | The generic part of the site, published in every project. |
| `docs/astro.extend.mjs` | What a package adds to the Starlight configuration, all of it optional: `plugins` (a library adds the reference of its API), `sidebar` (groups of the menu), `customCss`, `integrations` (a library of components adds Vue for its live examples) and `vite` (aliases, plugins), merged with the ones of the site. Not published. |
| `docs/data/index.md` | The home page, when the package writes it itself (else it is made from `package.json`). Not published. |
| `docs/scripts/pages.mjs` | The pages that this package alone writes: it calls `extract.mjs` and `project.mjs`. Not published. |
| `docs/scripts/extract.mjs` | Reads the configuration files and the tools themselves, and writes the page of each tool. |
| `docs/scripts/project.mjs` | Reads `tools/make/`, `stubs/githooks/` and `.gitlab/ci/parts/`, and writes the pages Makefile targets, Git hooks, GitLab CI, and Install and setup. |
| `docs/data/project/install.md` | The text of the page Install and setup. The table of the files that the setup publishes is read from `setup-project.sh`. |
| `docs/data/reasons.json` | The reason why the package chose a setting (`tool.setting`). A reason for a setting that does not exist makes the build fail. |
| `docs/data/intros.json` | The paragraph that opens the page of each tool. |
| `docs/data/site.json` | What the site says that `package.json` does not: the page the name of the author links to. |

- The rules of the tools come from `@stanislas-poisson/js-dev-tools`, which this package requires: the pages show the configuration that a project gets, with that version. They do not say which layer set a rule.
- A job of the pipeline, a hook or a target says what its own comment says: write that comment where the file is written.
- Try the site: in the Node image, `cd docs && npm ci && npm run build`, then serve `docs/dist`.
- `docs/scripts/publish.sh` builds the site of every released version from its own tag, and of `main` as `next`; the latest is the root of the site. The job `pages` of the pipeline runs it after the publication of a release. The versions before this site (VitePress) are built with their own sources.
- Only the latest version is indexed, at the root of the site: the address of that version is the same page, so its canonical link points to the root, and the older versions and `next` are `noindex` (`docs/src/route-middleware.ts`).
- The pages, the assets and `docs/node_modules` are not committed, and `docs/` is not published to npm.

---

[handbook-contributing]: https://gitlab.com/zairakai/handbook/-/blob/main/CONTRIBUTING.md
[git-rules]: https://gitlab.com/zairakai/handbook/-/blob/main/policies/git-rules.md
