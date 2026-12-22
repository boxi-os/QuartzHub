// Brings the rules of QuartzHub Basis in an unpacked qc-basic.qtpl up to Resources/theme-basis/basis.css,
// and its content.scss and callouts.scss up to theme-basis/website/, in place.
//   node scripts/template-theme-rules.mjs <unpacked qtpl>
// After every change of one of them. The blocks QuartzHub manages (fonts, colours, variables) stay; everything from the
// theme's `@settings` on is basis.css, word for word, and manifest.createdAt is now. Zip again as template-own-theme.mjs
// says. TemplatePackageTests.theBasisTemplateBringsQuartzHubBasis holds the result to it.
import fs from "node:fs"
import path from "node:path"

const [dir] = process.argv.slice(2)
if (!dir) throw new Error("usage: template-theme-rules.mjs <unpacked qtpl>")
const repo = path.resolve(path.dirname(new URL(import.meta.url).pathname), "..")
const basis = path.join(repo, "Packages/QuartzHubCore/Sources/QuartzHubCore/Resources/theme-basis")
const rules = fs.readFileSync(path.join(basis, "basis.css"), "utf8")
const file = path.join(dir, "files/themes/QuartzHub Basis/theme.css")
const css = fs.readFileSync(file, "utf8")
// The first line of the rules marks where they start; it must be there once.
const start = css.split(rules.slice(0, rules.indexOf("\n", rules.indexOf("\n") + 1)))
if (start.length !== 2) throw new Error("theme.css: the start of the rules was not found")
fs.writeFileSync(file, start[0] + rules)
for (const f of ["content.scss", "callouts.scss"]) fs.copyFileSync(path.join(basis, "website", f), path.join(dir, "files/styles/custom", f))
const manifest = path.join(dir, "manifest.json")
fs.writeFileSync(manifest, JSON.stringify({ ...JSON.parse(fs.readFileSync(manifest, "utf8")), createdAt: new Date().toISOString() }, null, 2))
