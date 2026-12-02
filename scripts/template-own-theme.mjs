// Gives an unpacked qc-basic.qtpl the own theme QuartzHub Basis (plan-weniger-nachziehen.md, B6d), in place.
//   node scripts/template-own-theme.mjs <unpacked qtpl> <theme folder>
// <theme folder> is `themes/QuartzHub Basis/` made from the package's own `parts/appearance.json`
// (ThemeAuthoring.create with ThemeAuthoring.colors/fonts of it, start .basis). Ran once on 2026-12-02 for
// Resources/templates/qc-basic.qtpl (unzip, run, zip again with the old entry order and the new files
// after it: `{ unzip -Z1 <old>; echo "files/themes/QuartzHub Basis/…"; } | zip -X -D -9 <new> -@`).
// - theme: the entry loads ./themes/QuartzHub Basis with Quartz's fonts, on; the part carries the folder
//   (TemplatePackage `own`, B6a) and the manifest says so (3 files, core 3 required).
// - styles: content.scss and callouts.scss become the site's part (Resources/theme-basis/website/, B3):
//   what the theme says is out of them.
// - manifest: createdAt now (the newer package wins over a cache), the description names the theme.
import fs from "node:fs"
import path from "node:path"

const [dir, themeFolder] = process.argv.slice(2)
if (!dir || !themeFolder) throw new Error("usage: template-own-theme.mjs <unpacked qtpl> <theme folder>")
const name = "QuartzHub Basis"
const files = ["theme.css", "manifest.json", "LICENSE"]
const read = (f) => JSON.parse(fs.readFileSync(path.join(dir, f), "utf8"))
const write = (f, v) => fs.writeFileSync(path.join(dir, f), JSON.stringify(v, null, 2))
const repo = path.resolve(path.dirname(new URL(import.meta.url).pathname), "..")

const theme = read("parts/theme.json")
const options = { ...theme.entry.options, theme: `./themes/${name}`, themeFonts: false }
delete options.version
delete options.variation
theme.entry = { ...theme.entry, enabled: true, options }
theme.themeId = `./themes/${name}`
theme.own = { name, files }
write("parts/theme.json", theme)
fs.mkdirSync(path.join(dir, "files", "themes", name), { recursive: true })
for (const f of files) fs.copyFileSync(path.join(themeFolder, f), path.join(dir, "files", "themes", name, f))

const website = path.join(repo, "Packages/QuartzHubCore/Sources/QuartzHubCore/Resources/theme-basis/website")
for (const f of ["content.scss", "callouts.scss"]) fs.copyFileSync(path.join(website, f), path.join(dir, "files/styles/custom", f))

const manifest = read("manifest.json")
const part = manifest.parts.find((p) => p.id === "theme")
part.stats = { styleSettings: 0, files: files.length }
part.requires = [{ name: "@quartz-themes/core", version: "3.2.1" }]
manifest.createdAt = new Date().toISOString()
manifest.description = manifest.description.replace(
  "13 Stylesheets — ",
  "13 Stylesheets und das Theme „QuartzHub Basis“, das dieselbe Gestaltung auch in Obsidian zeigt — ",
)
if (!manifest.description.includes(name)) throw new Error("description: the sentence to extend was not found")
write("manifest.json", manifest)
