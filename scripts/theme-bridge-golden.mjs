#!/usr/bin/env node
// Golden file for ThemeAuthoring: what @quartz-themes/core does with an own theme's variables, read
// from the core of a project (only reading). Two tables of core's bundle:
//
// - `BRIDGE`: which Obsidian variable each of Quartz's colors and fonts follows on a site with a
//   theme (`:where(body, #quartz-root, .center) { --secondary: var(--text-accent); … }`). An own
//   theme says Quartz's colors in Obsidian's names, so each one has to land where the bridge reads.
// - `FONT_FAMILY_DECL`: the declarations core takes out of a theme with `themeFonts: false`. The
//   theme's font block is for Obsidian only; on the site Quartz's fonts apply.
// - `OBSIDIAN_APP`: Obsidian's app.css, which core lays under every theme. The custom properties it
//   declares are Obsidian's names; QuartzHub Basis may set only those and its own `--qh-` ones.
//
// None of them is exported, so they are cut out of dist/index.js; the script fails when the
// shape changed.
//
//   Runtime/node/bin/node scripts/theme-bridge-golden.mjs [project, default ~/Documents/QuartzProjekte/gui-test]
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { homedir } from 'node:os'
import { dirname, join, resolve } from 'node:path'
import { fileURLToPath } from 'node:url'

const here = dirname(fileURLToPath(import.meta.url))
const project = resolve(process.argv[2] ?? join(homedir(), 'Documents', 'QuartzProjekte', 'gui-test'))
const core = join(project, 'node_modules', '@quartz-themes', 'core')
const out = join(here, '..', 'Packages', 'QuartzHubCore', 'Tests', 'QuartzHubCoreTests', 'Fixtures', 'theme-bridge')

const version = JSON.parse(readFileSync(join(core, 'package.json'), 'utf8')).version
const bundle = readFileSync(join(core, 'dist', 'index.js'), 'utf8')

const bridgeText = bundle.match(/\nvar BRIDGE = (\{[^}]*\});/)?.[1]
if (!bridgeText) throw new Error('BRIDGE not found in dist/index.js')
const bridge = {}
for (const [, key, value] of bridgeText.matchAll(/"(--[\w-]+)":\s*"([^"]*)"/g)) bridge[key] = value
if (Object.keys(bridge).length < 9) throw new Error(`BRIDGE has ${Object.keys(bridge).length} entries`)

const fontText = bundle.match(/\nvar FONT_FAMILY_DECL = \/(.*)\/(\w*);/)
if (!fontText) throw new Error('FONT_FAMILY_DECL not found in dist/index.js')
const fontDecl = new RegExp(fontText[1], fontText[2])
// Every name ThemeAuthoring writes (the font block must be taken out, the colors must stay), each
// with core's answer; ThemeAuthoringTests fails on a name missing here.
const levels = [1, 2, 3, 4, 5, 6]
const probe = ['--font-text-theme', '--font-interface-theme', '--font-monospace-theme',
  ...levels.map((n) => `--h${n}-font`), '--inline-title-font',
  '--background-primary', '--background-secondary', '--background-modifier-border', '--text-faint', '--text-muted',
  '--text-normal', ...levels.map((n) => `--h${n}-color`), '--text-accent', '--text-accent-hover',
  '--background-modifier-hover', '--text-highlight-bg', '--accent-h', '--accent-s', '--accent-l']
const stripped = Object.fromEntries(probe.map((name) => [name, fontDecl.test(name)]))

// app.css is a template literal (`css: \`…\``); read up to the first unescaped backtick.
const appStart = bundle.match(/\nvar OBSIDIAN_APP = \{ "sha": "([0-9a-f]+)", "css": `/)
if (!appStart) throw new Error('OBSIDIAN_APP not found in dist/index.js')
let end = appStart.index + appStart[0].length
while (end < bundle.length && bundle[end] !== '`') end += bundle[end] === '\\' ? 2 : 1
const appCss = bundle.slice(appStart.index + appStart[0].length, end)
const variables = [...new Set([...appCss.matchAll(/(?<![\w-])(--[A-Za-z][\w-]*)\s*:/g)].map((m) => m[1]))].sort()
if (variables.length < 500) throw new Error(`app.css declares only ${variables.length} variables`)

mkdirSync(out, { recursive: true })
writeFileSync(join(out, 'core.json'), JSON.stringify({ core: version, bridge, stripped }, null, 2) + '\n')
// Read at runtime too (ThemeAuthoring.obsidianVariables: which variables an own theme takes, B4c).
writeFileSync(join(here, '..', 'Packages', 'QuartzHubCore', 'Sources', 'QuartzHubCore', 'Resources', 'obsidian-variables.json'), JSON.stringify({ core: version, appSha: appStart[1], variables }, null, 1) + '\n')
console.log(`core ${version}: ${Object.keys(bridge).length} bridge entries, ${probe.length} font probes, ${variables.length} Obsidian variables → ${out}`)
