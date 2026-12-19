import Foundation
import Synchronization
import Testing
@testable import QuartzHubCore

/// `CodeBlockColors`: offered only where Opal colours the code and the template's correction for
/// Shiki is all the site has (decisions/phase-5-gleichstand.md, „Quartz 5.6: Code-Farben mit Opal“).
struct CodeBlockColorsTests {
  let scratch: HostPathTests.Scratch
  init() throws { scratch = try HostPathTests.Scratch(umlaut: true) }

  static let opal = #"{"version": "2.1.2", "quartz": {"defaultOptions": {"engine": "opal", "theme": {"light": "github-light"}}}}"#
  static let shikiOnly = #"{"version": "1.0.5", "quartz": {"defaultOptions": {"theme": {"light": "github-light"}}}}"#
  static let correction = "pre span[style*=\"--shiki-light:#D73A49\"] { --shiki-light: #CA2938 !important; }\n"

  static let config = """
    configuration:
      pageTitle: Test
    plugins:
      - source: "@quartz-community/syntax-highlighting"
        enabled: true
        options:
          theme:
            light: github-light
            dark: github-dark
        order: 20
      - source: "@quartz-themes/core"
        enabled: false
        options:
          theme: minimal

    """

  func project(manifest: String? = Self.opal, scss: String = Self.correction, config: String = Self.config) throws -> String {
    let project = "\(scratch.path)/Projekt-\u{DC}ber"
    let package = "\(project)/node_modules/@quartz-community/syntax-highlighting"
    try Posix.mkdirs(package)
    try Posix.mkdirs(StyleSheets.stylesDirectory(project))
    try Posix.write(ConfigFile.path(project: project), Data(config.utf8))
    if let manifest { try Posix.write("\(package)/package.json", Data(manifest.utf8)) }
    try Posix.write(StyleSheets.customScss(project), Data(scss.utf8))
    return project
  }

  static func entry(enabled: Bool = true, engine: String? = nil) -> PluginEntry {
    var options = JSONObject([("theme", .object(JSONObject([("light", .string("github-light"))])))])
    if let engine { options["engine"] = .string(engine) }
    return PluginEntry(object: JSONObject([("source", .string("@quartz-community/syntax-highlighting")), ("enabled", .bool(enabled)),
                                           ("options", .object(options))]))
  }

  static func theme(enabled: Bool) -> PluginEntry {
    PluginEntry(object: JSONObject([("source", .string("@quartz-themes/core")), ("enabled", .bool(enabled)),
                                    ("options", .object(JSONObject([("theme", .string("./themes/QuartzHub Basis"))])))]))
  }

  static func with(_ plugins: PluginEntry...) -> QuartzConfig {
    var config = QuartzConfig()
    config.plugins = plugins
    return config
  }

  @Test func offeredWhereOnlyTheShikiCorrectionIsThere() throws {
    let project = try project()
    #expect(CodeBlockColors.find(project: project, config: Self.with(Self.entry(), Self.theme(enabled: false))) == .missing)
    #expect(CodeBlockColors.find(project: project, config: Self.with(Self.entry(engine: "opal"))) == .missing)
  }

  /// Each condition broken once, the others as above.
  @Test func everyConditionCounts() throws {
    let project = try project()
    #expect(CodeBlockColors.find(project: project, config: Self.with(Self.entry(engine: "shiki"))) == .none)
    #expect(CodeBlockColors.find(project: project, config: Self.with(Self.entry(enabled: false))) == .none)
    #expect(CodeBlockColors.find(project: project, config: Self.with(Self.entry(), Self.theme(enabled: true))) == .none)
    #expect(CodeBlockColors.find(project: project, config: Self.with()) == .none)
  }

  @Test func thePackageDecidesNotTheOption() throws {
    let old = try project(manifest: Self.shikiOnly)
    #expect(CodeBlockColors.find(project: old, config: Self.with(Self.entry())) == .none)
    // 1.x passes the option over.
    #expect(CodeBlockColors.find(project: old, config: Self.with(Self.entry(engine: "opal"))) == .none)
  }

  @Test func anUnreadablePackageIsNoAllClear() throws {
    #expect(CodeBlockColors.find(project: try project(manifest: nil), config: Self.with(Self.entry())) == .unreadable)
  }

  @Test func theSitesOwnColorsStay() throws {
    let plain = try project(scss: ".note { color: red; }\n")
    #expect(CodeBlockColors.find(project: plain, config: Self.with(Self.entry())) == .none)
    let own = try project(scss: Self.correction + ":root { --code-keyword: teal; }\n")
    #expect(CodeBlockColors.find(project: own, config: Self.with(Self.entry())) == .none)
    // Reading a colour is not setting it, and the code surface is none of the ten.
    let reads = try project(scss: Self.correction + ".x { color: var(--code-keyword); --code-background: white; }\n")
    #expect(CodeBlockColors.find(project: reads, config: Self.with(Self.entry())) == .missing)
  }

  @Test func theColorsAreBasisOwn() throws {
    let colors = try CodeBlockColors.colors()
    #expect(colors.map(\.key) == CodeBlockColors.names)
    #expect(colors.first { $0.key == "code-keyword" } == VariableOverride(key: "code-keyword", light: "#CA2938", dark: "#F97583"))
    #expect(colors.first { $0.key == "code-punctuation" } == VariableOverride(key: "code-punctuation", light: "var(--text-normal)", dark: "var(--text-normal)"))
  }

  @Test(.enabled(if: HelperRuntime.available, "Runtime/ oder Helpers/dist fehlt"))
  func addsOnceAfterOneSnapshotAndKeepsTheRest() async throws {
    let project = try project()
    try await StyleSheets.saveVariableOverrides([VariableOverride(key: "secondary", light: "#aa0000", dark: nil)], project: project)
    let calls = Mutex<[String]>([])
    let snapshot: SnapshotStore.Take = { _, kind, label in calls.withLock { $0.append("\(kind) \(label)") }; return "id" }
    #expect(try await CodeBlockColors.add(project: project, runtime: HelperRuntime.runtime, snapshot: snapshot))
    let overrides = try StyleSheets.variableOverrides(project: project)
    #expect(overrides.first == VariableOverride(key: "secondary", light: "#aa0000", dark: nil))
    #expect(Array(overrides.dropFirst()) == (try CodeBlockColors.colors()))
    // The correction stays: it acts again with `engine: shiki`.
    #expect(try StyleSheets.readText(StyleSheets.customScss(project)).contains(Self.correction))
    let after = try StyleSheets.readSources(project: project)
    #expect(try await !CodeBlockColors.add(project: project, runtime: HelperRuntime.runtime, snapshot: snapshot))
    #expect(try StyleSheets.readSources(project: project) == after)
    #expect(calls.withLock { $0 } == ["styleChange \(L10n.t("codeColors.snapshotLabel"))"])
  }

  @Test(.enabled(if: HelperRuntime.available, "Runtime/ oder Helpers/dist fehlt"))
  func aFailedSnapshotWritesNothing() async throws {
    struct Full: Error {}
    let project = try project()
    let before = try StyleSheets.readSources(project: project)
    await #expect(throws: Full.self) {
      try await CodeBlockColors.add(project: project, runtime: HelperRuntime.runtime, snapshot: { _, _, _ in throw Full() })
    }
    #expect(try StyleSheets.readSources(project: project) == before)
  }

  /// „Auf eigenes Theme umstellen“ takes them along, as every variable in Obsidian's names.
  @Test func theThemeMigrationCarriesThem() async throws {
    let project = try project()
    try await StyleSheets.saveVariableOverrides(try CodeBlockColors.colors(), project: project)
    let plan = try ThemeMigration.plan(project: project, config: Self.with(Self.entry()))
    #expect(plan.variables == CodeBlockColors.names)
  }
}
