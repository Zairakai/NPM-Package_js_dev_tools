// The pages that @zairakai/js-dev-tools alone can write: the settings of the tools, read from its configuration, and what it
// adds to a project (the Makefile targets, the Git hooks, the jobs of the GitLab CI templates).
import { extract } from './extract.mjs'
import { projectPages } from './project.mjs'

export default async ({
  root,
  dataDir,
  site,
  banner,
  highlight,
  version,
  latest,
  siteRoot,
}) => {
  const { rows, orphans, pages } = await extract(root, {
    dataDir,
    highlight,
    version,
    latest,
    siteRoot,
  })

  if (orphans.length > 0) {
    throw new Error(
      `reasons without a setting in docs/data/reasons.json: ${orphans.join(', ')}`,
    )
  }

  for (const [name, text] of projectPages(root, {
    name: site.package,
    banner,
  })) {
    pages.set(name, text)
  }

  return { pages, note: `${rows.length} settings` }
}
