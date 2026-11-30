// Reads the real configuration of the package and describes it: one row per setting (tool, name, value, what it does,
// why, link, file), then one Markdown page per tool and the home page. Nothing here is written by hand: the values come
// from the configuration files, what a setting does comes from the tool itself, and the reasons come from
// docs/data/reasons.json. A reason without a setting is reported, so the documentation cannot drift from the code.
import { existsSync, readFileSync } from 'node:fs'
import { join } from 'node:path'
import { pathToFileURL } from 'node:url'
import { readSite } from './site.mjs'

// A value longer than this is folded in its row.
const LONG = 60

const TITLES = {
  eslint: 'ESLint',
  prettier: 'Prettier',
  stylelint: 'Stylelint',
  vitest: 'Vitest',
  tsconfig: 'TypeScript',
  markdownlint: 'markdownlint',
}

// What the package publishes for each tool: the thin files to copy, and the package of the tool.
const STUBS = {
  eslint: ['quality/eslint.config.js.stub'],
  prettier: ['style/prettier.config.js.stub'],
  stylelint: ['style/stylelint.config.js.stub'],
  vitest: ['testing/vitest.config.js.stub'],
  tsconfig: ['typescript/tsconfig.json.stub'],
  markdownlint: [],
}
const TOOL_PACKAGE = {
  eslint: 'eslint',
  prettier: 'prettier',
  stylelint: 'stylelint',
  vitest: 'vitest',
  tsconfig: 'typescript',
  markdownlint: 'markdownlint-cli2',
}

const readJson = (path) => JSON.parse(readFileSync(path, 'utf8'))
const escapeHtml = (text) =>
  String(text)
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')

// The plain block that a test or a build without Shiki uses.
export const plainHighlight = async (code) =>
  `<pre class="long-value"><code>${escapeHtml(code)}</code></pre>`

// The first sentences of a description that do not name a flag of the command line.
const withoutFlags = (text) =>
  text
    ? String(text)
        .split(/(?<=\.)\s+/)
        .filter((sentence) => !sentence.includes('--'))
        .join(' ') || null
    : null

// The first line of text of a README, for the rules of the plugins that have one.
const firstLine = (text) =>
  text
    .split('\n')
    .find(
      (line) => line.trim() && !line.startsWith('#') && !line.startsWith('```'),
    )
    ?.trim() ?? null

/**
 * Describes the package at `root`.
 *
 * @param {string} root the root of the package (the folder of its package.json)
 * @param {{ dataDir: string, highlight?: (code: string) => Promise<string>, latest?: string, siteRoot?: string, version?: string }} options
 * @returns {Promise<{ site: object, rows: object[], orphans: string[], pages: Map<string, string> }>}
 */
export async function extract(
  root,
  {
    dataDir,
    highlight = plainHighlight,
    latest = '',
    siteRoot = '/',
    version: given,
  },
) {
  const {
    manifest,
    version,
    display,
    repositoryUrl,
    host,
    issuesUrl,
    releasesUrl,
    banner,
  } = readSite(root, { dataDir, latest, siteRoot, version: given })
  const reasons = readJson(join(dataDir, 'reasons.json'))
  const intros = readJson(join(dataDir, 'intros.json'))
  const annotations = readJson(join(dataDir, 'annotations.json'))
  // The rules come from the base that this package requires: its version says which ones.
  const baseVersion = existsSync(
    join(root, 'node_modules/@stanislas-poisson/js-dev-tools/package.json'),
  )
    ? readJson(
        join(root, 'node_modules/@stanislas-poisson/js-dev-tools/package.json'),
      ).version
    : ''

  const modules = (name) =>
    import(pathToFileURL(join(root, 'node_modules', name)).href)
  const load = async (file) =>
    (await import(pathToFileURL(join(root, file)).href)).default
  const origin = (file) => `${manifest.name}@${version} ${file}`

  // A path of the machine never goes in a page: a plugin is shown by its package name, a file by its path in the package.
  const packageName = (path) =>
    /node_modules\/((?:@[^/]+\/)?[^/]+)\//.exec(String(path))?.[1] ??
    String(path)
  const shown = (key, value) => {
    if (typeof value !== 'string') return value
    if (value.includes('node_modules/')) return packageName(value)
    return value.startsWith(`${root}/`) ? value.slice(root.length + 1) : value
  }
  const show = (value, space) => JSON.stringify(value, shown, space)

  // What the tools say about themselves.
  const { builtinRules } = await modules('eslint/lib/unsupported-api.js')
  const prettier = await modules('prettier/index.mjs')
  const prettierOptions = Object.fromEntries(
    (await prettier.getSupportInfo()).options.map((option) => [
      option.name,
      option.description,
    ]),
  )
  const prettierConfig = await load('config/prettier.config.js')
  for (const path of prettierConfig.plugins ?? []) {
    const plugin = await import(pathToFileURL(String(path)).href).catch(
      () => null,
    )
    for (const [option, spec] of Object.entries(
      plugin?.options ?? plugin?.default?.options ?? {},
    )) {
      prettierOptions[option] ??= spec.description
    }
  }
  const ts = (await modules('typescript/lib/typescript.js')).default
  const tsOptions = Object.fromEntries(
    ts.optionDeclarations.map((option) => [
      option.name,
      option.description?.message,
    ]),
  )
  const markdownlintRules = (await modules('markdownlint/lib/rules.mjs'))
    .default
  const stylelint = (await modules('stylelint/lib/index.mjs')).default
  const prettierCompat = new Set(
    Object.keys(
      (await modules('eslint-config-prettier/index.js')).default.rules,
    ),
  )

  const rows = []
  const add = (row) =>
    rows.push({
      ...row,
      key: `${row.tool}.${row.path}`,
      origin: origin(row.file),
      reason: null,
    })
  const flatten = (tool, value, path, file, describe) => {
    if (value !== null && typeof value === 'object' && !Array.isArray(value)) {
      for (const [key, inner] of Object.entries(value))
        flatten(tool, inner, [...path, key], file, describe)
      return
    }
    add({ tool, path: path.join('.'), value, file, ...describe(path) })
  }

  // Prettier: the options, then each override with the files it targets.
  const { overrides = [], ...prettierBase } = prettierConfig
  flatten(
    'prettier',
    prettierBase,
    [],
    'config/prettier.config.js',
    (path) => ({
      description: withoutFlags(prettierOptions[path.at(-1)]),
      url: 'https://prettier.io/docs/options',
    }),
  )
  for (const override of overrides) {
    const files = [override.files].flat().join(', ')
    for (const [option, value] of Object.entries(override.options ?? {})) {
      add({
        tool: 'prettier',
        path: `overrides (${files}).${option}`,
        value,
        file: 'config/prettier.config.js',
        description: withoutFlags(prettierOptions[option]),
        url: 'https://prettier.io/docs/options',
      })
    }
  }

  // Vitest: no metadata in the tool, so a link and the reason of the package.
  flatten(
    'vitest',
    await load('config/vitest.config.js'),
    [],
    'config/vitest.config.js',
    () => ({
      description: null,
      url: 'https://vitest.dev/config/',
    }),
  )

  // TypeScript: the description of the compiler option.
  flatten(
    'tsconfig',
    readJson(join(root, 'config/tsconfig.base.json')),
    [],
    'config/tsconfig.base.json',
    (path) => {
      const option = path[0] === 'compilerOptions'
      return {
        description: option ? (tsOptions[path.at(-1)] ?? null) : null,
        url: option
          ? `https://www.typescriptlang.org/tsconfig/#${path.at(-1)}`
          : 'https://www.typescriptlang.org/tsconfig/',
      }
    },
  )

  // markdownlint: the code of the rule, its name and what it checks.
  for (const [code, value] of Object.entries(
    readJson(join(root, 'config/.markdownlint.json')),
  )) {
    const rule = markdownlintRules.find((item) => item.names.includes(code))
    add({
      tool: 'markdownlint',
      path: code,
      label: rule
        ? `${rule.names[0]} (${rule.names[1] ?? ''})`.replace(' ()', '')
        : code,
      value,
      file: 'config/.markdownlint.json',
      description: rule
        ? `${rule.description}${rule.tags?.length ? ` (${rule.tags.join(', ')})` : ''}`
        : null,
      url: rule
        ? `https://github.com/DavidAnson/markdownlint/blob/main/doc/${rule.names[0].toLowerCase()}.md`
        : null,
    })
  }

  // ESLint: the layers. A rule can be set in a layer and its plugin declared in another one: look in all of them.
  const eslint = await load('config/eslint.config.js')
  const plugins = Object.assign(
    {},
    ...eslint.map((layer) => layer.plugins ?? {}),
  )
  eslint.forEach((layer, index) => {
    const files = (layer.files ?? ['*']).flat().join(', ')
    for (const [rule, setting] of Object.entries(layer.rules ?? {})) {
      const slash = rule.lastIndexOf('/')
      const meta =
        slash === -1
          ? builtinRules.get(rule)?.meta?.docs
          : plugins[rule.slice(0, slash)]?.rules?.[rule.slice(slash + 1)]?.meta
              ?.docs
      add({
        tool: 'eslint',
        path: rule,
        scope: files,
        layer: index + 1,
        value: setting,
        file: 'config/eslint.config.js',
        description: meta?.description ?? null,
        url: meta?.url ?? null,
        compat:
          prettierCompat.has(rule) && [0, 'off'].includes([setting].flat()[0]),
      })
    }
  })

  // Stylelint: a link to the rule, and the first line of the README when the plugin has one.
  const stylelintConfig = await load('config/stylelint.config.js')
  for (const [rule, setting] of Object.entries(stylelintConfig.rules ?? {})) {
    const meta = (await stylelint.rules[rule])?.meta
    const readme = rule.startsWith('order/')
      ? join(
          root,
          'node_modules/stylelint-order/rules',
          rule.slice(6),
          'README.md',
        )
      : null
    add({
      tool: 'stylelint',
      path: rule,
      value: setting,
      file: 'config/stylelint.config.js',
      description:
        readme && existsSync(readme)
          ? firstLine(
              readFileSync(readme, 'utf8').split('\n').slice(1).join('\n'),
            )
          : null,
      url:
        meta?.url ??
        (rule.startsWith('scss/')
          ? `https://github.com/stylelint-scss/stylelint-scss/tree/master/src/rules/${rule.slice(5)}`
          : `https://stylelint.io/user-guide/rules/${rule}`),
    })
  }

  // A reason goes on the row that wins: the last one that applies to every file (a rule is set by the presets of the
  // plugins, then by the package). A reason for a layer that targets some files is written "tool.rule [files]".
  const claimed = new Set()
  for (const [key, reason] of Object.entries(reasons)) {
    const scoped = /^(.*) \[(.*)\]$/.exec(key)
    const candidates = scoped
      ? rows.filter((row) => row.key === scoped[1] && row.scope === scoped[2])
      : rows.filter(
          (row) => row.key === key && (!row.scope || row.scope === '*'),
        )
    const target = candidates.at(-1)
    if (target) {
      target.reason = reason
      claimed.add(key)
    }
  }
  const orphans = Object.keys(reasons).filter((key) => !claimed.has(key))

  // A long value is shown as JSONC. When the package names the groups a list is made of (annotations.json), each group
  // gets a comment: the structure is in the code, it is not guessed from the text of the file.
  const jsonc = (value, flat, depth = 0) => {
    const pad = '  '.repeat(depth + 1)
    const close = '  '.repeat(depth)
    if (Array.isArray(value)) {
      if (value.length === 0) return '[]'
      if (
        flat &&
        JSON.stringify(value) ===
          JSON.stringify(flat.flatMap(([, items]) => items))
      ) {
        const lines = []
        for (const [name, items] of flat) {
          items.forEach((item, index) =>
            lines.push(
              `${index === 0 ? `${pad}// ${name} (${items.length})\n` : ''}${pad}${JSON.stringify(item)}`,
            ),
          )
        }
        return `[\n${lines.join(',\n')}\n${close}]`
      }
      return `[\n${value.map((item) => pad + jsonc(item, flat, depth + 1)).join(',\n')}\n${close}]`
    }
    if (value !== null && typeof value === 'object') {
      const entries = Object.entries(value)
      if (entries.length === 0) return '{}'
      return `{\n${entries.map(([key, item]) => `${pad}${JSON.stringify(key)}: ${jsonc(item, flat, depth + 1)}`).join(',\n')}\n${close}}`
    }
    return JSON.stringify(value)
  }
  for (const row of rows) {
    const text = show(row.value)
    if (text.length <= LONG) continue
    const note = annotations[row.key]
    const exported = note
      ? (await import(pathToFileURL(join(root, note.module)).href))[note.groups]
      : null
    // An older version without the export gets the list without the comments of the groups.
    const groups = exported ? Object.entries(exported) : null
    row.html = await highlight(jsonc(JSON.parse(text), groups))
  }

  const folded = (row) => {
    const name = escapeHtml(row.label ?? row.path)
    const value = row.value
    const hint = Array.isArray(value)
      ? `${value.length} items`
      : value !== null && typeof value === 'object'
        ? `${Object.keys(value).length} keys`
        : `${String(value).length} characters`
    return `<details><summary aria-label="Show the value of ${name}, ${hint}">${hint}</summary>${row.html}</details>`
  }
  // The table of the settings is raw HTML: Markdown would collapse the indentation of a value and turn its quotes into
  // typographic ones. No blank line inside, or the block ends.
  const html = (text) =>
    escapeHtml(text ?? '').replace(/`([^`]+)`/g, '<code>$1</code>')
  const inline = (text) => String(text).replace(/\s+/g, ' ')

  const bannerFor = () => banner

  const pages = new Map()
  // The section of the guide "Changing the base" that each tool has.
  const CHANGING = {}
  const toolNames = Object.keys(TITLES)
  for (const [tool, title] of Object.entries(TITLES)) {
    const all = rows.filter((row) => row.tool === tool)
    const own = all.filter((row) => !row.compat)
    const compat = all.filter((row) => row.compat)
    // The id of the heading of a setting: unique in the page (a rule can be set by several layers).
    const seen = new Map()
    const idOf = (row) => {
      const base = String(row.path)
        .toLowerCase()
        .replace(/[^a-z0-9]+/g, '-')
        .replace(/^-|-$/g, '')
      const count = (seen.get(base) ?? 0) + 1
      seen.set(base, count)
      return count === 1 ? base : `${base}-${count}`
    }
    const lines = own.map((row) => {
      const text = show(row.value)
      const value =
        text.length > LONG ? folded(row) : `<code>${html(text)}</code>`
      const name = html(row.label ?? row.path).replace(/<\/?code>/g, '')
      const heading = row.url
        ? `<a href="${row.url}" target="_blank" rel="noopener"><code>${name}</code><span class="sr-only" data-pagefind-ignore> (opens in a new tab)</span></a>`
        : `<code>${name}</code>`
      // The scope stays out of the heading: the search lists the heading as the title of the result.
      const scope =
        row.scope && row.scope !== '*'
          ? `<small>in ${html(row.scope)}</small>`
          : ''
      return `<tr><td><h3 id="${idOf(row)}" class="setting-name">${heading}</h3>${scope}</td><td>${html(row.description)}</td><td>${value}</td><td>${html(row.reason)}</td></tr>`
    })
    const described = own.filter((row) => row.description).length
    const reasoned = own.filter((row) => row.reason).length

    const dependency = readJson(
      join(root, 'node_modules', TOOL_PACKAGE[tool], 'package.json'),
    )
    const entry = `${manifest.name}/${tool}`
    const stubBlocks = STUBS[tool]
      .map((file) => {
        const path = join(root, 'stubs', file)
        if (!existsSync(path)) return ''
        const language = file.endsWith('.json')
          ? 'json'
          : file.endsWith('ignore')
            ? 'text'
            : 'js'
        return `**\`${file
          .split('/')
          .pop()
          .replace(
            /\.stub$/,
            '',
          )}\`**, published by the setup:\n\n\`\`\`${language}\n${readFileSync(path, 'utf8').trim()}\n\`\`\`\n`
      })
      .join('\n')
    let structure = ''
    if (tool === 'eslint') {
      structure = `## The layers\n\nThe layers apply in this order; a later layer wins over an earlier one.\n\n| # | Applies to | Rules | Plugins |\n| :--- | :--- | :--- | :--- |\n${eslint
        .map(
          (layer, index) =>
            `| ${index + 1} | ${inline(
              (layer.files ?? ['all files'])
                .flat()
                .map((file) => `\`${file}\``)
                .join(', '),
            )} | ${Object.keys(layer.rules ?? {}).length} | ${inline(Object.keys(layer.plugins ?? {}).join(', ') || '-')} |`,
        )
        .join('\n')}\n\n`
    } else if (tool === 'prettier') {
      structure = `## The plugins\n\n${(prettierConfig.plugins ?? []).map((path) => `- \`${packageName(path)}\``).join('\n')}\n\n`
    } else if (tool === 'stylelint') {
      structure = `## What it extends\n\n${[stylelintConfig.extends]
        .flat()
        .filter(Boolean)
        .map((name) => `- \`${packageName(name)}\``)
        .join(
          '\n',
        )}\n\nThe rules below are added to the ones of these configurations.\n\n`
    }
    const explained =
      described === 0
        ? 'The tool describes none of them: each line links to its documentation'
        : `${described} ${described === 1 ? 'is' : 'are'} explained by ${tool === 'stylelint' ? 'the tool or its plugins; the others link to their documentation' : 'the tool itself'}`
    const header = `${dependency.description ? `> ${dependency.name} ${dependency.version}: ${dependency.description}\n\n` : ''}${intros[tool]?.about ?? ''}

${CHANGING[tool] ? `:::tip[Changing a rule for one project]\nThe rules below are the base. To change one in a project, see [Changing the base](../../guides/changing-the-base/#${CHANGING[tool]}).\n:::\n\n` : ''}## Use it in a project

Import the configuration from \`${entry}\`. The setup (\`setup-project.sh --publish\`) publishes this file in the project, and the project extends it:

${stubBlocks}
${structure}## The settings

${own.length} settings${compat.length ? ` (and ${compat.length} rules that Prettier makes useless, at the end of the page)` : ''}. This is the configuration that a project gets: the rules of \`@stanislas-poisson/js-dev-tools\`${baseVersion ? ` ${baseVersion}` : ''}, which this package requires, and what this package adds to them. ${explained}. ${reasoned === 0 ? 'None carries a reason of the package yet.' : `${reasoned} ${reasoned === 1 ? 'carries' : 'carry'} the reason why the package chose it.`}

| Column | Meaning |
| :--- | :--- |
| Setting | The name in the configuration, linked to the documentation of the tool |
| What it does | The description given by the tool |
| Value | What this package sets. A long value is folded: open it to read it all |
| Why | The reason of the package, when it differs from the default of the tool |

`
    const rules = compat.length
      ? `\n## Rules switched off for Prettier\n\n${compat.length} rules of ESLint and of its plugins are turned off by \`eslint-config-prettier\`, because Prettier formats the code. They are not choices of this package.\n\n<details>\n<summary>The ${compat.length} rules</summary>\n\n${compat
          .map(
            (row) =>
              `- \`${row.path}\`${row.description ? `: ${inline(row.description)}` : ''}`,
          )
          .join('\n')}\n\n</details>\n`
      : ''
    pages.set(
      `tools/${tool}.md`,
      `---
title: ${title} settings
sidebar:
  label: ${title}
  order: ${toolNames.indexOf(tool) + 1}
tableOfContents:
  minHeadingLevel: 2
  maxHeadingLevel: 2
description: Every ${title} setting of ${manifest.name} ${version}, what it does, its value, the reason for it and the file that sets it.
${bannerFor()}---

${header}<div class="settings">
<table>
<caption class="sr-only">${title} settings of ${manifest.name}</caption>
<thead><tr><th>Setting</th><th>What it does</th><th>Value</th><th>Why</th></tr></thead>
<tbody>
${lines.join('\n')}
</tbody>
</table>
</div>
${rules}`,
    )
  }

  const toolRows = Object.entries(TITLES)
    .map(
      ([tool, title]) =>
        `| [${title}](tools/${tool}/) | \`${manifest.name}/${tool}\` | ${rows.filter((row) => row.tool === tool && !row.compat).length} |`,
    )
    .join('\n')
  pages.set(
    'index.md',
    `---
title: The settings of the quality tools
description: What ${manifest.name} gives to a project, from the configuration of its quality tools to the Makefile targets, the Git hooks and the GitLab CI templates.
${bannerFor()}---

![${display}](../../assets/banner.png)

${manifest.description}

## The idea

A project does not copy the rules of its tools. It has small files that **extend** the rules installed in \`node_modules/\`, so the rules are always the ones of the installed version, and the project only writes what is its own.

This site is the reference of what the package gives to a project. For each tool, it lists every setting of the configuration that a project gets with:

- its **value**, read from the real configuration file, so the page cannot drift from the code;
- **what it does**, as the tool itself describes it;
- **why** the package chose it, written next to the configuration in the package;
- the **file** that sets it, and a link to the documentation of the tool.

## What the package adds

| Page | What it lists |
| :--- | :--- |
| [Install and setup](project/install/) | How the package installs itself, what triggers it, and how it keeps the files that a project already has |
| [Makefile targets](project/make/) | The \`make\` targets of the project, grouped as \`make help\` shows them |
| [Git hooks](project/hooks/) | The hooks that the setup installs, and what each one checks |
| [GitLab CI](project/ci/) | The jobs of the pipeline templates, by stage |

## The tools

| Tool | Import | Settings |
| :--- | :--- | :--- |
${toolRows}

## Install

\`\`\`bash
npm install --save-dev ${manifest.name}
\`\`\`

Requires Node.js ${String(manifest.engines?.node ?? '').replace('>=', '')} or later. This is the documentation of version **${version}**.

## Links

- [Source code on ${host}](${repositoryUrl})
- [The package on npm](https://www.npmjs.com/package/${manifest.name})
- [Releases](${releasesUrl})
- [Report a problem](${issuesUrl})
`,
  )

  // The guard: a page with a path of the machine is a bug, not a result.
  for (const [name, text] of pages) {
    if (text.includes(`${root}/`) || text.includes('/home/')) {
      throw new Error(`a path of the machine is in ${name}`)
    }
  }

  return {
    rows,
    orphans,
    pages,
  }
}
