// Takes the variables the theme QuartzHub Basis says out of an unpacked qc-basic.qtpl, in place.
//   node scripts/template-theme-variables.mjs <unpacked qtpl>
// Follows template-own-theme.mjs: since content.scss and callouts.scss are the site's part, nothing read 14 of the
// template's 75 variables (the callout colours, --tpl-text-2xl, --tpl-leading-tight; found 2026-12-03, after 1.3.0).
// - cssVariables: those overrides go, the manifest counts what is left.
// - foundation.scss: the catalogue names Obsidian's variables instead (Resources/theme-basis/website/variables.json, the
//   same rows „Auf eigenes Theme umstellen“ writes, ThemeMigration.catalogue).
// - manifest: createdAt now. Zip again as template-own-theme.mjs says.
// ThemeMigrationTests.theBasisTemplateHasNoVariableWithoutEffect holds the result to it.
import fs from "node:fs"
import path from "node:path"

const [dir] = process.argv.slice(2)
if (!dir) throw new Error("usage: template-theme-variables.mjs <unpacked qtpl>")
const repo = path.resolve(path.dirname(new URL(import.meta.url).pathname), "..")
const read = (f) => fs.readFileSync(path.join(dir, f), "utf8")
const write = (f, v) => fs.writeFileSync(path.join(dir, f), JSON.stringify(v, null, 2))

const { rows } = JSON.parse(fs.readFileSync(path.join(repo, "Packages/QuartzHubCore/Sources/QuartzHubCore/Resources/theme-basis/website/variables.json"), "utf8"))
let foundation = read("files/styles/custom/foundation.scss")
for (const { from, to } of rows) {
  if (!foundation.includes(from)) throw new Error(`foundation.scss: row not found: ${from}`)
  foundation = foundation.replace(from, () => to.join(",\n    "))
}
fs.writeFileSync(path.join(dir, "files/styles/custom/foundation.scss"), foundation)

// A variable whose row went went with it.
const name = (row) => JSON.parse(row).name
const gone = new Set(rows.filter(({ from, to }) => !to.some((row) => name(row) === name(from))).map(({ from }) => name(from)))
const part = JSON.parse(read("parts/cssVariables.json"))
const before = part.overrides.length
part.overrides = part.overrides.filter(({ key }) => !gone.has(key))
if (before - part.overrides.length !== gone.size) throw new Error("cssVariables: not every variable was set")
write("parts/cssVariables.json", part)

const manifest = JSON.parse(read("manifest.json"))
manifest.parts.find((p) => p.id === "cssVariables").stats.variables = part.overrides.length
manifest.createdAt = new Date().toISOString()
write("manifest.json", manifest)
console.log(`${before} → ${part.overrides.length} variables`)
