import Foundation
import Testing
@testable import QuartzHubCore

/// The helper `quartz-call` against a stand-in Quartz written per test: `quartz/cli/*.js` as plain
/// ESM and `quartz/plugins/builtins/fonts.ts` with an import without extension, as Quartz writes them,
/// bundled with an esbuild linked into the project (the Helpers' own). Against Quartz 5.4.2 and 5.3.1
/// it was run by hand (decisions/quartz-fragen.md).
@Suite(.enabled(if: HelperRuntime.available, "Runtime/ oder Helpers/dist fehlt: scripts/fetch-runtime.sh, scripts/build-helpers.sh"))
struct QuartzCallTests {
  let scratch: HostPathTests.Scratch
  var project: String { scratch.path }

  init() throws {
    scratch = try HostPathTests.Scratch(umlaut: true)
    try Posix.write("\(project)/package.json", Data(#"{"name":"@jackyzha0/quartz","version":"5.4.2","dependencies":{"@quartz-community/explorer":"^1"}}"#.utf8))
  }

  var realProject: String {
    guard let resolved = realpath(project, nil) else { return project }
    defer { free(resolved) }
    return String(cString: resolved)
  }

  func write(_ relative: String, _ text: String) throws {
    try Posix.mkdirs(NodePath.dirname("\(project)/\(relative)"))
    try Posix.write("\(project)/\(relative)", Data(text.utf8))
  }

  /// Quartz 5.4's rule in miniature: npm sources in package.json under node_modules, other npm
  /// sources under .quartz/plugins/@scope/name, the rest under .quartz/plugins/<last segment>.
  func standInPluginData() throws {
    try write("quartz/cli/plugin-data.js", """
    import fs from "node:fs"
    import path from "node:path"
    const host = Object.keys(JSON.parse(fs.readFileSync(path.join(process.cwd(), "package.json"), "utf-8")).dependencies ?? {})
    export function resolvePluginDir(source) {
      const url = typeof source === "string" ? source : source.repo
      if (url.startsWith("@")) return host.includes(url) ? path.join(process.cwd(), "node_modules", url) : path.join(process.cwd(), ".quartz", "plugins", url)
      return path.join(process.cwd(), ".quartz", "plugins", typeof source === "object" && source.name ? source.name : url.split("/").pop())
    }
    export function getLockfilePath() { return path.join(process.cwd(), "quartz.lock.json") }
    export function readLockfile() { return JSON.parse(fs.readFileSync(getLockfilePath(), "utf-8")) }
    """)
  }

  @Test func pluginDirsAreQuartzsAnswerInTheProjectFolder() async throws {
    try standInPluginData()
    let sources: [JSONValue] = [.string("@quartz-community/explorer"), .string("@someone/extra"), .string("github:boxi-os/quartz-forms"),
                                .object(JSONObject([("repo", .string("github:x/y")), ("name", .string("z"))]))]
    let reply = await QuartzCall.pluginDirs(project: project, sources: sources, runtime: HelperRuntime.runtime)
    #expect(reply == .answered(["\(realProject)/node_modules/@quartz-community/explorer", "\(realProject)/.quartz/plugins/@someone/extra",
                                "\(realProject)/.quartz/plugins/quartz-forms", "\(realProject)/.quartz/plugins/z"]))
  }

  /// `extends` through Quartz's own merge: a stand-in that merges `plugins` by last path segment;
  /// `ConfigFile.read` hands the merged list out, a write puts only the change into the file, and a
  /// base that cannot be loaded is Quartz's sentence.
  @Test func extendsIsMergedByQuartzAndWrittenAsChanges() async throws {
    try write("quartz/cli/plugin-data.js", """
    export function configExtends(d) { return d != null && d.extends != null }
    export async function loadConfigExtendsModule() {
      const key = (s) => String(s).split("/").pop()
      const base = { configuration: { pageTitle: "Base" }, plugins: [
        { source: "@q/graph", enabled: true }, { source: "@q/explorer", enabled: true }] }
      return {
        pluginMatchKey: key,
        fetchRemoteConfig: async () => { throw new Error("no web") },
        localExtendsFiles: async () => [process.cwd() + "/quartz.config.default.yaml"],
        resolveExtends: async (d) => {
          if (d.extends === "broken") throw new Error("broken not found")
          const plugins = base.plugins.map((p) => ({ ...p, ...((d.plugins ?? []).find((o) => key(o.source) === key(p.source)) ?? {}) }))
          return { configuration: { ...base.configuration, ...(d.configuration ?? {}) }, plugins }
        },
      }
    }
    """)
    try write("quartz.config.yaml", "extends: default\nplugins:\n  - source: \"@q/graph\"\n    enabled: false\n")
    var config = try await ConfigFile.read(project: project, runtime: HelperRuntime.runtime)
    #expect(config.plugins.map(\.name) == ["graph", "explorer"])
    #expect(config.configuration["pageTitle"] == .string("Base"))
    #expect(config.layers?.baseNames(project: project) == [L10n.t("config.extends.default")])
    config.configuration["pageTitle"] = .string("Mine")
    try await ConfigFile.write(config, project: project, runtime: HelperRuntime.runtime)
    let text = String(decoding: try Posix.read("\(project)/quartz.config.yaml"), as: UTF8.self)
    #expect(text == "extends: default\nplugins:\n  - source: \"@q/graph\"\n    enabled: false\nconfiguration:\n  pageTitle: Mine\n", "\(text)")

    try write("quartz.config.yaml", "extends: broken\n")
    await #expect(throws: ConfigFile.Failure.extendsUnreadable(reason: "broken not found")) {
      try await ConfigFile.read(project: project, runtime: HelperRuntime.runtime)
    }
  }

  /// A second instance of a plugin in a config with `extends`: kept where Quartz keeps it (5.6),
  /// refused with the file untouched where it would merge the two into one.
  @Test(arguments: [true, false]) func aSecondInstanceIsSavedOnlyWhereQuartzKeepsIt(keeps: Bool) async throws {
    try write("quartz/cli/plugin-data.js", """
    export function configExtends(d) { return d != null && d.extends != null }
    export async function loadConfigExtendsModule() {
      const key = (s) => String(s).split("/").pop()
      return {
        pluginMatchKey: key,
        fetchRemoteConfig: async () => { throw new Error("no web") },
        localExtendsFiles: async () => [],
        resolveExtends: async (d) => {
          const plugins = [{ source: "@q/graph", enabled: true }], listed = new Set()
          for (const o of d.plugins ?? []) {
            const k = key(o.source)
            const i = \(keeps) && listed.has(k) ? -1 : plugins.findIndex((p) => key(p.source) === k)
            listed.add(k)
            if (i < 0) plugins.push({ ...o }); else plugins[i] = { ...plugins[i], ...o }
          }
          return { configuration: {}, plugins }
        },
      }
    }
    """)
    let text = "extends: default\nplugins:\n  - source: \"@q/nav\"\n    enabled: true\n    order: 1\n"
    try write("quartz.config.yaml", text)
    var config = try await ConfigFile.read(project: project, runtime: HelperRuntime.runtime)
    config.plugins.append(PluginEntry(object: JSONObject([("source", .string("@q/nav")), ("enabled", .bool(true)), ("order", .number(2)), ("name", .string("nav"))])))
    if keeps {
      try await ConfigFile.write(config, project: project, runtime: HelperRuntime.runtime)
      let read = try await ConfigFile.read(project: project, runtime: HelperRuntime.runtime)
      #expect(read.plugins.map { $0.object["order"] } == [nil, .number(1), .number(2)])
    } else {
      await #expect(throws: ConfigFile.Failure.extendsOneInstance(name: "nav")) {
        try await ConfigFile.write(config, project: project, runtime: HelperRuntime.runtime)
      }
      #expect(String(decoding: try Posix.read("\(project)/quartz.config.yaml"), as: UTF8.self) == text)
    }
  }

  @Test func withoutTheFunctionItIsMissingAndAThrowIsFailed() async throws {
    #expect(await QuartzCall.pluginDirs(project: project, sources: [.string("a")], runtime: HelperRuntime.runtime) == .missing)
    try write("quartz/cli/plugin-data.js", "export const other = 1\n")
    #expect(await QuartzCall.pluginDirs(project: project, sources: [.string("a")], runtime: HelperRuntime.runtime) == .missing)
    try write("quartz/cli/plugin-data.js", "import \"yaml\"\nexport function resolvePluginDir() {}\n")
    guard case .failed(let error) = await QuartzCall.pluginDirs(project: project, sources: [.string("a")], runtime: HelperRuntime.runtime) else {
      Issue.record("not failed"); return
    }
    #expect(error.contains("yaml"), "\(error)")
  }

  @Test func lockEntriesAreQuartzsKinds() async throws {
    try standInPluginData()
    try write("quartz/cli/npm-plugins.js", "export function isNpmLockEntry(e) { return !!e && e.commit === undefined && typeof e.version === \"string\" }\n")
    try write("quartz.lock.json", #"{"version":"1.0.0","plugins":{"@x/pinned":{"source":"@x/pinned","version":"1.2.0","resolved":"https://registry.npmjs.org/@x/pinned/-/pinned-1.2.0.tgz"},"forms":{"source":"github:a/forms","resolved":"https://github.com/a/forms.git","commit":"abc"}}}"#)
    let reply = await QuartzCall.lockEntries(project: project, runtime: HelperRuntime.runtime)
    #expect(reply == .answered(.init(lockfile: "\(realProject)/quartz.lock.json", kinds: ["@x/pinned": "npm", "forms": "git"])))
  }

  @Test func npmLatestIsMissingBefore54() async throws {
    try standInPluginData()
    let environment = await ToolEnvironment.resolve(runtime: HelperRuntime.runtime, nodeMode: .embedded)
    #expect(await QuartzCall.npmLatest(project: project, names: ["@x/y"], environment: environment) == .missing)
  }

  @Test func npmLatestAsksQuartzsFunction() async throws {
    try write("quartz/cli/npm-plugins.js", "export async function latestNpmVersionAsync(name) { if (name === \"@x/gone\") throw new Error(\"404\"); return name + \"@9.9.9\" }\n")
    let environment = await ToolEnvironment.resolve(runtime: HelperRuntime.runtime, nodeMode: .embedded)
    #expect(await QuartzCall.npmLatest(project: project, names: ["@x/y", "@x/gone"], environment: environment) == .answered(["@x/y@9.9.9", nil]))
  }

  /// A TypeScript module with an import without extension, as Quartz writes them: bundled with the
  /// project's esbuild in memory, nothing written into the project.
  @Test func fontOriginsComeFromTheBundledTypeScript() async throws {
    try write("quartz/cfg.ts", "export const LOCAL: string = \"local\"\n")
    try write("quartz/plugins/builtins/fonts.ts", """
    import { LOCAL } from "../../cfg"
    type Theme = { fontOrigin?: string; cdnCaching?: boolean } | undefined
    export function fontOriginOf(options: { fontOrigin?: string }, theme: Theme): string {
      if (options.fontOrigin) return options.fontOrigin
      if (theme?.fontOrigin === "local") return LOCAL
      if (theme?.cdnCaching === false) return "selfHosted"
      return "googleFonts"
    }
    """)
    try Posix.mkdirs("\(project)/node_modules")
    try Posix.symlink(HelperRuntime.helpersNodeModules + "/esbuild", "\(project)/node_modules/esbuild")
    let before = try TestFolder.listing(project)
    let reply = await QuartzCall.fontOrigins(project: project, cases: [
      (JSONObject(), JSONObject([("fontOrigin", .string("googleFonts")), ("cdnCaching", .bool(false))])),
      (JSONObject(), JSONObject([("fontOrigin", .string("local"))])),
      (JSONObject([("fontOrigin", .string("selfHosted"))]), JSONObject([("fontOrigin", .string("local"))])),
    ], runtime: HelperRuntime.runtime)
    #expect(reply == .answered(["selfHosted", "local", "selfHosted"]))
    #expect(try TestFolder.listing(project) == before, "nothing written into the project")
  }

  /// Slugs: Quartz's `slugifyFilePath` and, where the project has it, `collectPermalinks`; options
  /// go through `setSlugOptions` first. The stand-in strips "ü" only when asked.
  @Test func slugsAreQuartzsWithPermalinks() async throws {
    try write("quartz/util/path.ts", """
    let strip = false
    export function setSlugOptions(o: { stripDiacritics?: boolean }) { strip = !!o.stripDiacritics }
    export function slugifyFilePath(fp: string): string {
      const s = fp.normalize("NFC").replace(/\\.md$/, "").replace(/ /g, "-").toLowerCase()
      return strip ? s.replace(/ü/g, "u") : s
    }
    """)
    try write("quartz/util/permalinks.ts", """
    import { slugifyFilePath } from "./path"
    export function collectPermalinks(o: { files: string[]; permalinkOf: (f: string) => unknown }) {
      const out: Record<string, string> = {}
      for (const f of o.files) { const p = o.permalinkOf(f); if (p) out[f] = slugifyFilePath(String(p) + ".md") }
      return out
    }
    export function slugForFile(file: string, p: Record<string, string>) { return p[file] ?? slugifyFilePath(file) }
    """)
    try Posix.mkdirs("\(project)/node_modules")
    try Posix.symlink(HelperRuntime.helpersNodeModules + "/esbuild", "\(project)/node_modules/esbuild")
    let files = ["U\u{308}ber Uns.md", "perma.md"]
    let plain = await QuartzCall.slugs(project: project, files: files, permalinks: [nil, .string("x/Front")], slugOptions: nil,
                                       runtime: HelperRuntime.runtime)
    #expect(plain == .answered(["\u{FC}ber-uns", "x/front"]))
    let stripped = await QuartzCall.slugs(project: project, files: files, permalinks: [nil, nil],
                                          slugOptions: .object(JSONObject([("stripDiacritics", .bool(true))])), runtime: HelperRuntime.runtime)
    #expect(stripped == .answered(["uber-uns", "perma"]))
  }

  /// The role defaults read off Quartz's own Google address; a title without its own weights gets
  /// the header's 700 in the stand-in, as in Quartz 5.4.2.
  @Test func fontRolesComeFromQuartzsGoogleAddress() async throws {
    try write("quartz/plugins/builtins/fonts.ts", """
    const W: Record<string, number[]> = { title: [400, 700], header: [400, 700], body: [400, 600], code: [400, 600], interface: [400, 600] }
    const I: Record<string, boolean> = { title: false, header: false, body: true, code: false, interface: false }
    export function resolveFontSpecs(o: any, t: any) {
      return { title: o.title, header: t.header, body: t.body, code: t.code, interface: o.interface, headings: o.h1 ? [o.h1] : [] }
    }
    export function googleFontHref(f: any): string {
      const fam = (role: string, name: string) => I[role]
        ? `${name}:ital,wght@${[...W[role].map((w) => `0,${w}`), ...W[role].map((w) => `1,${w}`)].join(";")}`
        : `${name}:wght@${W[role].join(";")}`
      const list = [fam("header", f.header), fam("body", f.body), fam("code", f.code), fam("title", f.title), fam("interface", f.interface),
                    ...f.headings.map((h: string) => fam("header", h))]
      return "https://fonts.googleapis.com/css2?" + list.map((x) => "family=" + encodeURIComponent(x)).join("&") + "&display=swap"
    }
    """)
    try Posix.mkdirs("\(project)/node_modules")
    try Posix.symlink(HelperRuntime.helpersNodeModules + "/esbuild", "\(project)/node_modules/esbuild")
    let table = try #require(await GoogleFontRequest.quartzDefaults(project: project, runtime: HelperRuntime.runtime))
    #expect(table["title"] == .init(weights: [400, 700], italic: false))
    #expect(table["body"] == .init(weights: [400, 600], italic: true))
    #expect(table["h3"] == .init(weights: [400, 700], italic: false))
    // Counter-check: QuartzHub's own table, from theme.ts, asks the title with 600.
    #expect(GoogleFontRequest.request("title", .string("X"))?.weights == [400, 600])
    #expect(GoogleFontRequest.request("title", .string("X"), defaults: table)?.weights == [400, 700])
  }

  @Test func fontOriginIsMissingWithoutTheFunction() async throws {
    try write("quartz/plugins/builtins/fonts.ts", "export const fontsDefaults = {}\n")
    #expect(await QuartzCall.fontOrigins(project: project, cases: [(JSONObject(), JSONObject())], runtime: HelperRuntime.runtime) == .missing)
  }

  /// Updates: an npm pin (Quartz 5.4) is its version against npm's `latest`, as Quartz answers both;
  /// a local entry stays local. Before, `git ls-remote` ran on the pin's package address.
  @Test func npmPinsAreComparedByVersion() async throws {
    try standInPluginData()
    try write("quartz/cli/npm-plugins.js", """
    export function isNpmLockEntry(e) { return !!e && e.commit === undefined && typeof e.version === "string" }
    export async function latestNpmVersionAsync(name) { return { "@x/old": "1.3.0", "@x/new": "1.0.0" }[name] ?? null }
    """)
    try write("quartz.lock.json", """
    {"version":"1.0.0","plugins":{
      "@x/old":{"source":"@x/old","version":"1.2.0","resolved":"https://registry.npmjs.org/@x/old/-/old-1.2.0.tgz"},
      "@x/new":{"source":"@x/new","version":"1.0.0","resolved":"https://registry.npmjs.org/@x/new/-/new-1.0.0.tgz"},
      "@x/gone":{"source":"@x/gone","version":"2.0.0","resolved":"https://registry.npmjs.org/@x/gone/-/gone-2.0.0.tgz"},
      "frame":{"source":"/somewhere/frame","resolved":"/somewhere/frame","commit":"local"}}}
    """)
    let environment = await ToolEnvironment.resolve(runtime: HelperRuntime.runtime, nodeMode: .embedded)
    let core = CoreUpdate(environment: environment, snapshot: { _, _, _ in nil })
    let statuses = await PluginUpdates.status(project: project, core: core)
    #expect(statuses == [
      .init(name: "@x/old", installedCommit: .string("1.2.0"), latestCommit: "1.3.0", state: .behind, npm: true),
      .init(name: "@x/new", installedCommit: .string("1.0.0"), latestCommit: "1.0.0", state: .upToDate, npm: true),
      .init(name: "@x/gone", installedCommit: .string("2.0.0"), latestCommit: nil, state: .unknown, npm: true),
      .init(name: "frame", installedCommit: nil, latestCommit: nil, state: .local),
    ])
  }

  /// Templates: a pinned npm plugin (Quartz 5.4) counts as installed, with its version, where Quartz
  /// puts it; before, the template installed it again with npm into package.json.
  @Test func aTemplateSeesAPinnedNpmPlugin() async throws {
    try standInPluginData()
    try write(".quartz/plugins/@someone/extra/package.json", #"{"name":"@someone/extra","version":"1.4.0"}"#)
    let directories = await PluginDirectories.ask(project: project, sources: [.string("@someone/extra")], runtime: HelperRuntime.runtime)
    #expect(TemplatePackage.hasNodeModule(project, "@someone/extra", directories))
    #expect(TemplatePackage.installedVersion(project, "@someone/extra", directories) == .string("1.4.0"))
    // Counter-check: the old rule looks under node_modules.
    #expect(!TemplatePackage.hasNodeModule(project, "@someone/extra"))
    #expect(TemplatePackage.installedVersion(project, "@someone/extra") == nil)
  }

  @Test func pluginDirectoriesAreKeptUntilPackageJsonChanges() async throws {
    try standInPluginData()
    let extra = PluginSource(.string("@someone/extra"))!
    let first = await PluginDirectories.ask(project: project, sources: [extra], runtime: HelperRuntime.runtime)
    #expect(first.directory(for: extra) == "\(project)/.quartz/plugins/@someone/extra", "in the project's path as QuartzHub has it")
    #expect(PluginSchemaReader.packageDirectory(project: project, source: extra, directories: first) == "\(project)/.quartz/plugins/@someone/extra")
    // Counter-check: without Quartz's answer, QuartzHub's own rule (5.1 to 5.3) says node_modules.
    #expect(PluginSchemaReader.packageDirectory(project: project, source: extra) == "\(project)/node_modules/@someone/extra")
    try Posix.write("\(project)/package.json", Data(#"{"name":"@jackyzha0/quartz","version":"5.4.2","dependencies":{"@someone/extra":"^1"}}"#.utf8))
    let second = await PluginDirectories.ask(project: project, sources: [extra], runtime: HelperRuntime.runtime)
    #expect(second.directory(for: extra) == "\(project)/node_modules/@someone/extra", "asked again after package.json changed")
  }
}
