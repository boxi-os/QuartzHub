// quartz-call: asks the project's own Quartz, by running its code, the questions QuartzHub used to
// answer with copies of Quartz's rules (docs/decisions/quartz-fragen.md; plan "Weniger nachziehen", A).
// Unlike quartz-facts, which reads Quartz's source without running it, this loads it: `quartz/cli/*.js`
// is plain ESM and is imported as it is; a `.ts` file is bundled in memory with the project's own
// esbuild (Quartz depends on it since 5.1) and imported from a data: address, so nothing is written
// into the project. QuartzHub runs the project's code with `npx quartz build` anyway.
//
// Request on stdin: { "project": "<path>", "offline": bool, "ask": { <question>: <input>, … } }
// Answer on stdout: { "ok": true, "answers": { <question>: Answer, … } }, one per question asked:
//   { "state": "answered", … }  Quartz answered
//   { "state": "missing" }      this Quartz has no such function (an older release): QuartzHub's own
//                               rule, which was right for it, applies
//   { "state": "failed", "error": "…" }  it has one, and it did not answer (no node_modules, a throw)
//
// Questions, a fixed set (never a function name from the request):
//   pluginDirs   { sources: [source, …] }          → dirs: [path | null, …]       plugin-data.js resolvePluginDir (5.1)
//   lockEntries  {}                                → lockfile: path, entries: { name: "npm" | "git" }
//                                                    npm-plugins.js isNpmLockEntry, plugin-data.js getLockfilePath (5.4)
//   npmLatest    { names: [name, …] }              → versions: [version | null, …] npm-plugins.js latestNpmVersionAsync (5.4)
//   fontOrigin   { cases: [{ options, theme }, …] } → origins: [origin, …]          builtins/fonts.ts fontOriginOf (5.4.2)
//   slugs        { files: [path, …], permalinks: [value | null, …], slugOptions: object | null }
//                                                  → slugs: [slug, …]   util/path.ts slugifyFilePath, setSlugOptions,
//                                                    util/permalinks.ts collectPermalinks, slugForFile (where there)
//   fontRoles    {}                                → roles: { title|header|body|code|interface|heading: { weights, italic } }
//                                                    builtins/fonts.ts resolveFontSpecs, googleFontHref (5.2.1)
//   yamlHeader   {}                                → header: "…" ("" for none)     cli/plugin-data.js stringifyConfigYaml
//   extendsConfig { data: <the file's value>, sources: [source, …] }
//                                                  → extending: false, or extending: true, effective, base,
//                                                    keys: [matchKey | null, …], localFiles: [path, …], remoteFiles: [url, …]
//                                                    cli/plugin-data.js configExtends, loadConfigExtendsModule;
//                                                    loader/config-extends.ts resolveExtends, pluginMatchKey (5.3)
//   sources      { sources: [source, …] }          → read: [{ name, npm, local } | { error }, …]
//                                                    plugin-data.js extractPluginName, parseGitSource (5.1)
import { existsSync, readFileSync } from 'node:fs'
import { createRequire } from 'node:module'
import { join } from 'node:path'
import { pathToFileURL } from 'node:url'
import { runHelper } from './protocol'

type Answer = Record<string, unknown>
type Module = Record<string, unknown>

const missing: Answer = { state: 'missing' }
const failed = (error: unknown): Answer => ({ state: 'failed', error: error instanceof Error ? error.message : String(error) })

/** A plain-JS module of the project's Quartz, or undefined when the file is not there. */
async function cliModule(project: string, file: string): Promise<Module | undefined> {
  const path = join(project, 'quartz', 'cli', file)
  if (!existsSync(path)) return undefined
  return (await import(pathToFileURL(path).href)) as Module
}

/** A TypeScript module of the project's Quartz, bundled with its own esbuild into memory; `contents`
 *  is an entry of its own, resolved from the project's folder. */
async function tsModule(project: string, relative: string, contents?: string): Promise<Module> {
  const esbuild = createRequire(join(project, 'package.json'))('esbuild') as {
    build(options: Record<string, unknown>): Promise<{ outputFiles: { text: string }[] }>
  }
  const out = await esbuild.build({
    ...(contents === undefined ? { entryPoints: [join(project, relative)] } : { stdin: { contents, resolveDir: project, loader: 'ts' } }),
    bundle: true,
    platform: 'node',
    format: 'esm',
    write: false,
    absWorkingDir: project,
    logLevel: 'silent',
    jsx: 'automatic',
    jsxImportSource: 'preact',
  })
  return (await import('data:text/javascript;base64,' + Buffer.from(out.outputFiles[0].text).toString('base64'))) as Module
}

const declares = (project: string, relative: string, text: string): boolean => {
  const path = join(project, relative)
  return existsSync(path) && readFileSync(path, 'utf-8').includes(text)
}

async function pluginDirs(project: string, input: { sources?: unknown }): Promise<Answer> {
  const data = await cliModule(project, 'plugin-data.js')
  if (typeof data?.resolvePluginDir !== 'function') return missing
  const resolve = data.resolvePluginDir as (source: unknown) => string | null
  const sources = Array.isArray(input.sources) ? input.sources : []
  return { state: 'answered', dirs: sources.map((s) => { try { return resolve(s) ?? null } catch { return null } }) }
}

/** What Quartz's CLI puts before a config that lacks it: its writer, given a one-line file. */
async function yamlHeader(project: string): Promise<Answer> {
  const data = await cliModule(project, 'plugin-data.js')
  if (typeof data?.stringifyConfigYaml !== 'function') return missing
  const body = 'qh: 1\n'
  const out = (data.stringifyConfigYaml as (d: unknown, raw: string) => string)({ qh: 1 }, body)
  if (!out.endsWith(body)) return { state: 'failed', error: `unexpected writer output: ${JSON.stringify(out.slice(0, 200))}` }
  return { state: 'answered', header: out.slice(0, out.length - body.length) }
}

/** A config with `extends` as the build merges it (`resolveExtends`, which `resolveEffectiveConfig`
 *  calls), what its bases give without the file's own changes (`{ extends }` alone, as Quartz's
 *  `plugin remove` asks), Quartz's match key for each source, and the files of the chain. A base
 *  that cannot be loaded is a `failed` with Quartz's own sentence. */
async function extendsConfig(project: string, input: { data?: unknown; sources?: unknown }, offline: boolean): Promise<Answer> {
  const cli = await cliModule(project, 'plugin-data.js')
  if (typeof cli?.configExtends !== 'function' || typeof cli.loadConfigExtendsModule !== 'function') return missing
  const data = input.data
  if (!(cli.configExtends as (d: unknown) => boolean)(data)) return { state: 'answered', extending: false }
  if (offline) process.env.QUARTZ_EXTENDS_OFFLINE = '1'
  const mod = (await (cli.loadConfigExtendsModule as () => Promise<Module>)()) as Module
  const configPath = join(project, 'quartz.config.yaml')
  const remoteFiles: string[] = []
  const fetchRemote = (url: string) => {
    if (!remoteFiles.includes(url)) remoteFiles.push(url)
    return (mod.fetchRemoteConfig as (u: string) => Promise<string>)(url)
  }
  const resolve = mod.resolveExtends as (d: unknown, f: string, o: unknown) => Promise<unknown>
  const own = data as Record<string, unknown>
  const effective = await resolve(own, configPath, { fetchRemote })
  const base = await resolve({ extends: own.extends }, configPath, { fetchRemote })
  const localFiles = await (mod.localExtendsFiles as (d: unknown, f: string, o: unknown) => Promise<string[]>)(own, configPath, { fetchRemote })
  const matchKey = mod.pluginMatchKey as (s: unknown) => string
  const sources = Array.isArray(input.sources) ? input.sources : []
  const keys = sources.map((s) => { try { return matchKey(s) } catch { return null } })
  return { state: 'answered', extending: true, effective, base, keys, localFiles, remoteFiles }
}

async function lockEntries(project: string): Promise<Answer> {
  const data = await cliModule(project, 'plugin-data.js')
  const npm = await cliModule(project, 'npm-plugins.js')
  if (typeof npm?.isNpmLockEntry !== 'function' || typeof data?.getLockfilePath !== 'function') return missing
  const lockfile = (data.getLockfilePath as () => string)()
  const read = data.readLockfile as () => { plugins?: Record<string, unknown> } | null
  const isNpm = npm.isNpmLockEntry as (entry: unknown) => boolean
  const entries: Record<string, string> = {}
  for (const [name, entry] of Object.entries(read()?.plugins ?? {})) entries[name] = isNpm(entry) ? 'npm' : 'git'
  return { state: 'answered', lockfile, entries }
}

async function npmLatest(project: string, input: { names?: unknown }, offline: boolean): Promise<Answer> {
  const npm = await cliModule(project, 'npm-plugins.js')
  if (typeof npm?.latestNpmVersionAsync !== 'function') return missing
  if (offline) return failed('offline')
  const latest = npm.latestNpmVersionAsync as (name: string) => Promise<string>
  const names = Array.isArray(input.names) ? input.names.filter((n): n is string => typeof n === 'string') : []
  const versions = await Promise.all(names.map((n) => latest(n).then((v) => v ?? null, () => null)))
  return { state: 'answered', versions }
}

async function fontOrigin(project: string, input: { cases?: unknown }): Promise<Answer> {
  const file = 'quartz/plugins/builtins/fonts.ts'
  if (!declares(project, file, 'export function fontOriginOf')) return missing
  const fonts = await tsModule(project, file)
  const of = fonts.fontOriginOf as (options: unknown, theme: unknown) => string
  const cases = Array.isArray(input.cases) ? input.cases : []
  return {
    state: 'answered',
    origins: cases.map((c) => {
      const { options, theme } = (c ?? {}) as { options?: unknown; theme?: unknown }
      return of(options ?? {}, theme)
    }),
  }
}

async function slugs(project: string, input: { files?: unknown; permalinks?: unknown; slugOptions?: unknown }): Promise<Answer> {
  const path = 'quartz/util/path.ts'
  if (!declares(project, path, 'slugifyFilePath')) return missing
  const lines = ['export { slugifyFilePath } from "./quartz/util/path"']
  const options = declares(project, path, 'setSlugOptions')
  if (options) lines.push('export { setSlugOptions } from "./quartz/util/path"')
  const permalinks = declares(project, 'quartz/util/permalinks.ts', 'export function collectPermalinks')
  if (permalinks) lines.push('export { collectPermalinks, slugForFile } from "./quartz/util/permalinks"')
  const quartz = await tsModule(project, path, lines.join('\n'))
  if (options && input.slugOptions && typeof input.slugOptions === 'object') {
    ;(quartz.setSlugOptions as (o: unknown) => void)(input.slugOptions)
  }
  const files = Array.isArray(input.files) ? input.files.filter((f): f is string => typeof f === 'string') : []
  const values = Array.isArray(input.permalinks) ? input.permalinks : []
  const slugify = quartz.slugifyFilePath as (fp: string) => string
  if (!permalinks) return { state: 'answered', slugs: files.map((f) => slugify(f)) }
  const byFile = new Map(files.map((f, i) => [f, values[i] ?? undefined]))
  const collected = (quartz.collectPermalinks as (o: unknown) => unknown)({ files, permalinkOf: (f: string) => byFile.get(f) })
  const slugFor = quartz.slugForFile as (f: string, p: unknown) => string
  return { state: 'answered', slugs: files.map((f) => slugFor(f, collected)) }
}

/** Each role's default weights and italic, read off the address Quartz's own built-in asks Google
 *  for (its table is not exported): one made-up family per role, so nothing merges. */
async function fontRoles(project: string): Promise<Answer> {
  const file = 'quartz/plugins/builtins/fonts.ts'
  if (!declares(project, file, 'export function resolveFontSpecs') || !declares(project, file, 'export function googleFontHref')) return missing
  const fonts = await tsModule(project, file)
  const names: Record<string, string> = { header: 'QHHeader', body: 'QHBody', code: 'QHCode', title: 'QHTitle', interface: 'QHInterface', heading: 'QHHeading' }
  const specs = (fonts.resolveFontSpecs as (o: unknown, t: unknown) => unknown)(
    { title: names.title, interface: names.interface, h1: names.heading },
    { header: names.header, body: names.body, code: names.code },
  )
  const href = (fonts.googleFontHref as (s: unknown) => string)(specs)
  const families = new URL(href).searchParams.getAll('family')
  const roles: Record<string, { weights: number[]; italic: boolean }> = {}
  for (const [role, name] of Object.entries(names)) {
    const family = families.find((f) => f === name || f.startsWith(name + ':'))
    if (family === undefined) continue
    const axes = family.slice(name.length + 1)
    if (axes === '') { roles[role] = { weights: [400], italic: false }; continue }
    const [tags, values] = axes.split('@')
    const italic = tags.split(',').includes('ital')
    const weights = tags.split(',').includes('wght')
      ? [...new Set(values.split(';').map((v) => Number(v.split(',').pop())))].sort((a, b) => a - b)
      : [400]
    roles[role] = { weights, italic }
  }
  return { state: 'answered', roles }
}

async function sources(project: string, input: { sources?: unknown }): Promise<Answer> {
  const data = await cliModule(project, 'plugin-data.js')
  if (typeof data?.extractPluginName !== 'function' || typeof data?.parseGitSource !== 'function') return missing
  const name = data.extractPluginName as (source: unknown) => string
  const parse = data.parseGitSource as (source: unknown) => { npmPackage?: boolean; local?: boolean }
  const list = Array.isArray(input.sources) ? input.sources : []
  return {
    state: 'answered',
    read: list.map((s) => {
      try {
        const parsed = parse(s)
        return { name: name(s), npm: parsed.npmPackage === true, local: parsed.local === true }
      } catch (error) {
        return { error: error instanceof Error ? error.message.split('\n')[0] : String(error) }
      }
    }),
  }
}

runHelper(async (request) => {
  const r = request as { project?: unknown; offline?: unknown; ask?: unknown }
  if (typeof r.project !== 'string') throw new Error('project missing')
  if (!r.ask || typeof r.ask !== 'object') throw new Error('ask missing')
  const project = r.project
  const offline = r.offline === true
  // plugin-data.js reads its paths from the working folder, as Quartz's CLI does.
  process.chdir(project)
  const ask = r.ask as Record<string, Record<string, unknown>>
  const answers: Record<string, Answer> = {}
  for (const [question, input] of Object.entries(ask)) {
    try {
      switch (question) {
        case 'pluginDirs': answers[question] = await pluginDirs(project, input ?? {}); break
        case 'lockEntries': answers[question] = await lockEntries(project); break
        case 'npmLatest': answers[question] = await npmLatest(project, input ?? {}, offline); break
        case 'fontOrigin': answers[question] = await fontOrigin(project, input ?? {}); break
        case 'sources': answers[question] = await sources(project, input ?? {}); break
        case 'slugs': answers[question] = await slugs(project, input ?? {}); break
        case 'fontRoles': answers[question] = await fontRoles(project); break
        case 'yamlHeader': answers[question] = await yamlHeader(project); break
        case 'extendsConfig': answers[question] = await extendsConfig(project, input ?? {}, offline); break
        default: answers[question] = failed(`unknown question ${question}`)
      }
    } catch (error) {
      answers[question] = failed(error)
    }
  }
  return { answers }
})
