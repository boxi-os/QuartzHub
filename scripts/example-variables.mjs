// Writes into the pages of the Example vault which CSS variables the component they describe reads, and which the
// theme sets for it. Generated, so the table cannot disagree with the stylesheets. Successor of QuartzControl's
// scripts/variable-docs.mjs (until 2026-11 read from that repository's copy of the template); this one reads the Example
// project itself, so run it after the project has the design it should document.
//   Runtime/node/bin/node scripts/example-variables.mjs <project> [--check]     (--check writes nothing, exit 1 if it would)
// Pages are written through <project>/content. The block sits between two HTML comments Quartz strips (the old name in
// them stays: it is a mark in existing files); everything outside is left alone.
import fs from "node:fs"
import path from "node:path"
import { createRequire } from "node:module"

const project = process.argv[2]
const check = process.argv.includes("--check")
if (!project || project.startsWith("--")) throw new Error("usage: example-variables.mjs <project> [--check]")
const repo = path.resolve(import.meta.dirname, "..")
const YAML = createRequire(path.join(repo, "Helpers/package.json"))("yaml")
const read = (f) => fs.readFileSync(path.join(project, f), "utf8")
const START = "<!-- QuartzControl:variables:start -->"
const END = "<!-- QuartzControl:variables:end -->"

// Which sections of the stylesheets (`// ===… name`) a page describes; `theme`: which of the theme's variables.
// `content-head` is what stands in content.scss before its first section.
const PAGES = [
  { de: "5-gestaltung/01-navigation/explorer", en: "en/5-design/01-navigation/explorer", sections: ["nav-explorer"] },
  { de: "5-gestaltung/01-navigation/navigation", en: "en/5-design/01-navigation/navigation", sections: ["nav-navigations"] },
  { de: "5-gestaltung/01-navigation/suche", en: "en/5-design/01-navigation/search", sections: ["nav-search"] },
  { de: "5-gestaltung/01-navigation/farbschema", en: "en/5-design/01-navigation/colour-scheme", sections: ["nav-darkmode"] },
  { de: "5-gestaltung/01-navigation/lesemodus", en: "en/5-design/01-navigation/reader-mode", sections: ["nav-reader-mode"] },
  { de: "5-gestaltung/01-navigation/kopfbereich", en: "en/5-design/01-navigation/header", sections: ["nav-header"] },
  { de: "5-gestaltung/01-navigation/fusszeile", en: "en/5-design/01-navigation/footer", sections: ["site-footer"] },
  { de: "5-gestaltung/04-neben-dem-inhalt/inhaltsverzeichnis", en: "en/5-design/04-beside-the-content/table-of-contents", sections: ["aside-toc"] },
  { de: "5-gestaltung/04-neben-dem-inhalt/rueckverweise", en: "en/5-design/04-beside-the-content/backlinks", sections: ["aside-backlinks"] },
  { de: "5-gestaltung/04-neben-dem-inhalt/graph", en: "en/5-design/04-beside-the-content/graph", sections: ["aside-graph"] },
  { de: "5-gestaltung/04-neben-dem-inhalt/zuletzt-geaendert", en: "en/5-design/04-beside-the-content/recent-notes", sections: ["aside-recent-notes"] },
  { de: "5-gestaltung/02-ueber-dem-inhalt/brotkrumen", en: "en/5-design/02-above-the-content/breadcrumbs", sections: ["meta-breadcrumbs"] },
  { de: "5-gestaltung/02-ueber-dem-inhalt/titel-und-datum", en: "en/5-design/02-above-the-content/title-and-date", sections: ["content-head"], theme: /^inline-title-/ },
  { de: "5-gestaltung/02-ueber-dem-inhalt/eigenschaften", en: "en/5-design/02-above-the-content/properties", sections: ["meta-note-properties"] },
  { de: "5-gestaltung/02-ueber-dem-inhalt/tags", en: "en/5-design/02-above-the-content/tags", sections: ["meta-tag-list"] },
  { de: "5-gestaltung/03-im-inhalt/fliesstext", en: "en/5-design/03-in-the-content/body-text", sections: ["body-content"], theme: /^(h[1-6]-|heading-|p-spacing|line-height-|file-line-width|bold-|link-|list-|checklist-|blockquote-|hr-|footnote-)/ },
  { de: "5-gestaltung/03-im-inhalt/callouts", en: "en/5-design/03-in-the-content/callouts", sections: ["body-callouts"], theme: /^(qh-)?callout-/ },
  { de: "5-gestaltung/03-im-inhalt/code", en: "en/5-design/03-in-the-content/code", sections: ["body-code"], theme: /^code-/ },
  { de: "5-gestaltung/03-im-inhalt/tabellen-und-medien", en: "en/5-design/03-in-the-content/tables-and-media", sections: ["body-media"], theme: /^(table|embed)-/ },
  { de: "5-gestaltung/06-erzeugte-seiten/ordner-und-tags", en: "en/5-design/06-generated-pages/folders-and-tags", sections: ["page-listing"] },
  { de: "5-gestaltung/06-erzeugte-seiten/vorschau", en: "en/5-design/06-generated-pages/link-preview", sections: ["page-popover"] },
  { de: "5-gestaltung/06-erzeugte-seiten/suchergebnisse", en: "en/5-design/06-generated-pages/search-results", sections: ["page-search-results"] },
  { de: "5-gestaltung/06-erzeugte-seiten/fehlerseite", en: "en/5-design/06-generated-pages/error-page", sections: ["page-404"] },
  { de: "6-anpassen/06-barrierefreiheit", en: "en/6-adapting/06-accessibility", sections: ["a11y"] },
  { de: "6-anpassen/04-variablen", en: "en/6-adapting/04-variables", sections: ["base"] },
  { de: "5-gestaltung/05-layout-boxen/die-instanzen", en: "en/5-design/05-layout-boxes/the-instances", sections: ["plugin-layout-box"] },
  { de: "5-gestaltung/01-navigation/sprachumschalter", en: "en/5-design/01-navigation/language-switcher", sections: ["nav-language-switcher"] },
  { de: "3-obsidian-formate/01-bases/index", en: "en/3-obsidian-formats/01-bases/index", sections: ["page-bases"] },
  { de: "3-obsidian-formate/02-canvas/index", en: "en/3-obsidian-formats/02-canvas/index", sections: ["page-canvas"] },
  { de: "2-formatierung/09-diagramme/index", en: "en/2-formatting/09-diagrams/index", sections: ["body-mermaid"] },
  { de: "2-formatierung/08-mathematik/index", en: "en/2-formatting/08-math/index", sections: ["body-math"] }
]


const TEXT = {
  de: {
    heading: "## Welche Variablen hier greifen",
    intro: (n, where) => `${n === 1 ? "Diese Variable liest" : `Diese ${n} Variablen liest`} ${where}. Ändern ${n === 1 ? "lässt" : "lassen"} sie sich in QuartzHub unter *Stile → Variablen* — ohne eine Zeile CSS.`,
    theme: (n, name) => `${n === 1 ? "Diese Variable setzt" : `Diese ${n} Variablen setzt`} das Theme „${name}“, in Obsidians Namen. Auch sie stehen unter *Stile → Variablen*; ein neuer Wert kommt ins Theme und gilt damit auch in Obsidian.`,
    cols: ["Variable", "Wert", "gilt außerdem für"],
    alone: "nur hier", many: (n) => `${n} weitere Komponenten`, dark: "dunkel",
    local: (f) => `im Stylesheet gesetzt (\`${f}\`)`, inTheme: "vom Theme gesetzt",
    and: " und ", head: (f) => `der Anfang von ${f}`,
    section: (n, names, files) => `${n === 1 ? "der Abschnitt" : "die Abschnitte"} ${names} in ${files}`,
    generated: "Diese Tabelle ist erzeugt: Sie wird aus den Stylesheets gelesen, nicht von Hand gepflegt.",
    generatedBoth: "Diese Tabellen sind erzeugt: Sie werden aus den Stylesheets und dem Theme gelesen, nicht von Hand gepflegt.",
  },
  en: {
    heading: "## Which variables apply here",
    intro: (n, where) => `${n === 1 ? "This variable is read" : `These ${n} variables are read`} by ${where}. ${n === 1 ? "It" : "They"} can be changed in QuartzHub under *Styles → Variables* — without a line of CSS.`,
    theme: (n, name) => `${n === 1 ? "This variable is set" : `These ${n} variables are set`} by the theme “${name}”, in Obsidian's names. They too are under *Styles → Variables*; a new value goes into the theme and so applies in Obsidian as well.`,
    cols: ["Variable", "Value", "also applies to"],
    alone: "only here", many: (n) => `${n} other components`, dark: "dark",
    local: (f) => `set in the stylesheet (\`${f}\`)`, inTheme: "set by the theme",
    and: " and ", head: (f) => `the beginning of ${f}`,
    section: (n, names, files) => `the ${n === 1 ? "section" : "sections"} ${names} in ${files}`,
    generated: "This table is generated: it is read out of the stylesheets rather than kept by hand.",
    generatedBoth: "These tables are generated: they are read out of the stylesheets and the theme rather than kept by hand.",
  },
}

// ---------------------------------------------------------------------------------------------- the project

const STYLES = "quartz/styles/custom"
const managed = read("quartz/styles/_quartzcontrol.scss")
const block = (name) => managed.split(`managed:${name}:start`)[1]?.split(`managed:${name}:end`)[0] ?? ""
const ORDER = [...block("imports").matchAll(/custom\/([\w-]+)/g)].map((m) => m[1])
const plain = (text) => text.replace(/\/\*[\s\S]*?\*\//g, "").replace(/(^|\s)\/\/.*$/gm, "$1")
const files = fs.readdirSync(path.join(project, STYLES)).filter((f) => f.endsWith(".scss"))
  .sort((a, b) => ORDER.indexOf(a.slice(0, -5)) - ORDER.indexOf(b.slice(0, -5)))

const sections = files.flatMap((file) => {
  const parts = read(`${STYLES}/${file}`).split(/^\/\/ =+ ([a-z0-9-]+)$/m)
  const base = file.slice(0, -5)
  if (parts.length === 1) return [{ name: base, file, text: plain(parts[0]) }]
  const out = /var\(/.test(plain(parts[0])) ? [{ name: `${base}-head`, file, text: plain(parts[0]) }] : []
  for (let i = 1; i < parts.length; i += 2) out.push({ name: parts[i], file, text: plain(parts[i + 1]) })
  return out
})
// quartz-navigations declares its variables on its own element: a value from the Variables tab never gets there.
const readIn = (text) => [...text.matchAll(/var\(\s*--([\w-]+)/g)].map((m) => m[1]).filter((n) => !n.startsWith("quartz-nav-"))
const readers = new Map()
for (const { name, text } of sections) for (const v of readIn(text)) readers.set(v, (readers.get(v) ?? new Set()).add(name))
const local = new Map()
for (const { file, text } of sections) for (const m of text.matchAll(/^\s*--([\w-]+)\s*:/gm)) if (!local.has(m[1])) local.set(m[1], file)

// name -> { light, dark }, from rules whose selector says the mode
function declared(css, isDark) {
  const out = new Map()
  for (const [, selector, body] of plain(css).matchAll(/([^{}]+)\{([^{}]*)\}/g)) {
    if (selector.includes("qh-full-width")) continue
    for (const [, name, value] of body.matchAll(/--([\w-]+)\s*:\s*([^;]+);/g)) {
      const entry = out.get(name) ?? {}
      if (isDark(selector)) entry.dark = value.trim()
      else entry.light = value.trim()
      out.set(name, entry)
    }
  }
  return out
}
const config = YAML.parse(read("quartz.config.yaml"))
const values = declared(block("css-vars"), (s) => /dark/.test(s))
const { colors, typography } = config.configuration.theme
for (const [name, value] of Object.entries(colors.lightMode)) if (!values.has(name)) values.set(name, { light: value, dark: colors.darkMode[name] })
// Quartz writes the font variables from `typography`; the stacks behind the family are its own.
const family = (f) => (typeof f === "string" ? f : f.name)
const stack = (f, mono) => `"${family(f)}", ${mono ? "ui-monospace, SFMono-Regular, SF Mono, Menlo, monospace" : 'system-ui, "Segoe UI", Roboto, Helvetica, Arial, sans-serif'}`
for (const [name, f, mono] of [["headerFont", typography.header], ["titleFont", typography.title ?? typography.header], ["bodyFont", typography.body], ["codeFont", typography.code, true]])
  if (!values.has(name)) values.set(name, { light: stack(f, mono) })
if (!values.has("font-interface")) values.set("font-interface", { light: "var(--bodyFont)" })

const entry = config.plugins.find((p) => p.enabled && typeof p.options?.theme === "string" && p.options.theme.startsWith("./themes/"))
const themeName = entry ? path.basename(entry.options.theme) : null
// What a media query says (the smaller title on phones) is not the value.
const themeCss = themeName ? read(`themes/${themeName}/theme.css`).replace(/@media[^{]*\{(?:[^{}]*\{[^{}]*\})*\s*\}/g, "") : ""
const theme = declared(themeCss, (s) => /theme-dark/.test(s))
// Listed is what a new value changes: set for the whole page (not inside one rule), not written from Styles ▸ Basics, and
// with an effect on the built site. The theme draws a callout's edge itself, so those two have none (measured 2026-12-03,
// docs/decisions/eigenes-theme-harness/effect.mjs).
const IDLE = ["callout-border-width", "callout-border-opacity"]
const settable = new Set([...plain(themeCss.replace(/managed:(colors|fonts):start[\s\S]*?managed:\1:end/g, "")).matchAll(/([^{}]+)\{([^{}]*)\}/g)]
  .filter(([, selector]) => /^\s*(body|\.theme-(light|dark))\s*$/.test(selector))
  .flatMap(([, , body]) => [...body.matchAll(/--([\w-]+)\s*:/g)].map((m) => m[1])).filter((n) => !IDLE.includes(n)))

// ------------------------------------------------------------------------------------------------- the tables

// Shortened inside the backticks; both halves in backticks, because Quartz reads a bare #5f5d57 as a tag.
const short = (s) => (s.length > 44 ? `${s.slice(0, 41)}…` : s)
const cell = (s) => `\`${short(s).replace(/\|/g, "\\|")}\``
// One level of var() is resolved: `var(--gray)` alone says nothing about the value.
function side(value, mode, from) {
  const target = from.get(/^var\(\s*--([\w-]+)\s*\)$/.exec(value)?.[1])
  return target && mode === "light" && !/^var\(/.test(target.light) ? `${cell(value)} = ${cell(target.light)}` : cell(value)
}
function shown(v, from, lang) {
  const light = v.light ?? v.dark
  return !v.dark || v.dark === light ? side(light, "light", from) : `${side(light, "light", from)} · ${TEXT[lang].dark} ${side(v.dark, "dark", from)}`
}
function value(name, lang) {
  const t = TEXT[lang]
  if (values.has(name)) return shown(values.get(name), values, lang)
  if (local.has(name)) return t.local(local.get(name))
  return theme.has(name) ? t.inTheme : "—"
}

const titles = new Map()
function titleOf(page) {
  if (!titles.has(page)) titles.set(page, /^title:\s*(.+)$/m.exec(read(`content/${page}.md`).split("---")[1])[1].trim().replace(/^["']|["']$/g, ""))
  return titles.get(page)
}
function component(section, lang) {
  const page = PAGES.find((p) => p.sections.includes(section))
  return page ? titleOf(page[lang]) : section
}
function where(page, lang) {
  const t = TEXT[lang]
  const list = (xs) => {
    const q = xs.map((x) => `\`${x}\``)
    return q.length < 2 ? q.join("") : `${q.slice(0, -1).join(", ")}${t.and}${q.at(-1)}`
  }
  const own = sections.filter((s) => page.sections.includes(s.name))
  const in_ = [...new Set(own.map((s) => s.file))]
  if (page.sections.every((s) => s.endsWith("-head"))) return t.head(list(in_))
  if (own.every((s) => s.file === `${s.name}.scss`)) return list(in_)
  return t.section(page.sections.length, list(page.sections), list(in_))
}

function tables(page, lang) {
  const t = TEXT[lang]
  for (const s of page.sections) if (!sections.some((x) => x.name === s)) throw new Error(`no section ${s} (${page.de})`)
  const names = [...new Set(sections.filter((s) => page.sections.includes(s.name)).flatMap((s) => readIn(s.text)))].sort()
  const out = []
  if (names.length) {
    out.push(t.intro(names.length, where(page, lang)), "", `| ${t.cols.join(" | ")} |`, "| --- | --- | --- |")
    for (const name of names) {
      const others = [...readers.get(name)].filter((s) => !page.sections.includes(s))
      out.push(`| \`--${name}\` | ${value(name, lang)} | ${others.length === 0 ? t.alone : others.length <= 2 ? others.map((s) => component(s, lang)).join(", ") : t.many(others.length)} |`)
    }
    out.push("")
  }
  const own = page.theme ? [...settable].filter((n) => page.theme.test(n)).sort() : []
  if (page.theme && !own.length) throw new Error(`the theme sets nothing for ${page.de}`)
  if (own.length) {
    out.push(t.theme(own.length, themeName), "", `| ${t.cols.slice(0, 2).join(" | ")} |`, "| --- | --- |")
    for (const name of own) out.push(`| \`--${name}\` | ${shown(theme.get(name), theme, lang)} |`)
    out.push("")
  }
  if (!out.length) return null
  return [t.heading, "", ...out, `*${names.length && own.length ? t.generatedBoth : t.generated}*`].join("\n")
}

let changed = 0
for (const page of PAGES) {
  for (const lang of ["de", "en"]) {
    const body = tables(page, lang)
    if (!body) continue
    const file = `content/${page[lang]}.md`
    const old = read(file)
    const a = old.indexOf(START)
    const b = old.indexOf(END)
    if (a < 0 || b < a) throw new Error(`${file}: no marks`)
    const next = `${old.slice(0, a)}${START}\n${body}\n${old.slice(b)}`
    if (next === old) continue
    changed++
    console.log(page[lang])
    if (!check) fs.writeFileSync(path.join(project, file), next)
  }
}
const covered = new Set(PAGES.flatMap((p) => p.sections))
console.log(`${changed} pages ${check ? "would change" : "written"}; ${values.size} values, theme ${themeName ?? "none"}`)
console.log(`sections without a page: ${[...new Set(sections.map((s) => s.name))].filter((n) => !covered.has(n)).join(", ") || "none"}`)
if (check && changed) process.exit(1)
