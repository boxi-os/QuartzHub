import Foundation
import Synchronization
import Testing
@testable import QuartzHubCore

/// `CodeBlockColors`: offered only where Fire Opal writes the colours and a correction still compares
/// them by case (decisions/phase-5-gleichstand.md, „Quartz 5.6“).
struct CodeBlockColorsTests {
  let scratch: HostPathTests.Scratch
  init() throws { scratch = try HostPathTests.Scratch(umlaut: true) }

  static let fireOpal = #"{"version": "3.0.0", "dependencies": {"fire-opal": "^2.0.0", "@quartz-community/types": "^1.8.0"}}"#
  static let shiki = #"{"version": "1.0.5", "dependencies": {"shiki": "^3.0.0"}}"#
  static let correction = "pre span[style*=\"--shiki-light:#D73A49\"] { --shiki-light: #CA2938 !important; }\n"
  static let repaired = "pre span[style*=\"--shiki-light:#D73A49\" i] { --shiki-light: #CA2938 !important; }\n"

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

  func project(manifest: String? = Self.fireOpal, scss: String = Self.correction, config: String = Self.config) throws -> String {
    let project = "\(scratch.path)/Projekt-\u{DC}ber"
    let package = "\(project)/node_modules/@quartz-community/syntax-highlighting"
    try Posix.mkdirs(package)
    try Posix.mkdirs("\(StyleSheets.stylesDirectory(project))/custom")
    try Posix.write(ConfigFile.path(project: project), Data(config.utf8))
    if let manifest { try Posix.write("\(package)/package.json", Data(manifest.utf8)) }
    try Posix.write(StyleSheets.customScss(project), Data(scss.utf8))
    return project
  }

  static func entry(enabled: Bool = true, theme: JSONValue? = .object(JSONObject([("light", .string("github-light")), ("dark", .string("github-dark"))]))) -> PluginEntry {
    var options = JSONObject()
    if let theme { options["theme"] = theme }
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

  @Test func offeredWhereTheCorrectionComparesByCase() throws {
    let project = try project()
    #expect(CodeBlockColors.find(project: project, config: Self.with(Self.entry(), Self.theme(enabled: false))) == .outdated)
    // Without the option the plugin takes the GitHub themes, and so does one mode of two.
    #expect(CodeBlockColors.find(project: project, config: Self.with(Self.entry(theme: nil))) == .outdated)
    #expect(CodeBlockColors.find(project: project, config: Self.with(Self.entry(theme: .object(JSONObject([("dark", .string("nord"))]))))) == .outdated)
  }

  /// Each condition broken once, the others as above.
  @Test func everyConditionCounts() throws {
    let project = try project()
    #expect(CodeBlockColors.find(project: project, config: Self.with(Self.entry(enabled: false))) == .none)
    #expect(CodeBlockColors.find(project: project, config: Self.with(Self.entry(), Self.theme(enabled: true))) == .none)
    #expect(CodeBlockColors.find(project: project, config: Self.with(Self.entry(theme: .string("nord")))) == .none)
    #expect(CodeBlockColors.find(project: project, config: Self.with()) == .none)
    #expect(CodeBlockColors.find(project: try self.project(manifest: Self.shiki), config: Self.with(Self.entry())) == .none)
    #expect(CodeBlockColors.find(project: try self.project(scss: ".note { color: red; }\n"), config: Self.with(Self.entry())) == .none)
    #expect(CodeBlockColors.find(project: try self.project(scss: Self.repaired), config: Self.with(Self.entry())) == .none)
  }

  @Test func anUnreadablePackageIsNoAllClear() throws {
    #expect(CodeBlockColors.find(project: try project(manifest: nil), config: Self.with(Self.entry())) == .unreadable)
  }

  @Test func onlySelectorsThatCompareByCaseChange() {
    #expect(CodeBlockColors.repaired(Self.correction) == Self.repaired)
    #expect(CodeBlockColors.repaired(Self.repaired) == Self.repaired)
    #expect(CodeBlockColors.unrepaired(Self.repaired) == Self.correction)
    // A colour without capital letters matches either way, and other attributes are none of its business.
    for other in ["[style*=\"--shiki-light:#032f62\"] {}", "[style*=\"--shiki-dark:#116329\"] {}", "[style*=\"color:#D73A49\"] {}", "a[href*=\"D73A49\"] {}"] {
      #expect(CodeBlockColors.repaired(other) == other)
    }
    #expect(CodeBlockColors.repaired("[style*='--shiki-dark: #6A737D'] {}") == "[style*='--shiki-dark: #6A737D' i] {}")
  }

  /// What QuartzHub ships carries the repaired form already.
  @Test func basisIsRepaired() throws {
    let css = try ThemeMigration.websitePart("content.scss")
    #expect(css.contains("[style*=\"--shiki-light:#D73A49\" i]"))
    #expect(CodeBlockColors.repaired(css) == css)
  }

  @Test(.enabled(if: HelperRuntime.available, "Runtime/ oder Helpers/dist fehlt"))
  func repairsLoadedStylesheetsOnceAfterOneSnapshot() async throws {
    let project = try project(scss: "// --- QuartzControl:managed:imports:start ---\n// --- QuartzControl:managed:imports:end ---\n")
    // The user's own value in the rule stays; a file the site does not load is left alone.
    let own = Self.correction.replacingOccurrences(of: "#CA2938", with: "#AA0000")
    let custom = "\(StyleSheets.stylesDirectory(project))/custom"
    try Posix.write("\(custom)/content.scss", Data(own.utf8))
    try Posix.write("\(custom)/unloaded.scss", Data(own.utf8))
    try await StyleSheets.setImportOrder(["custom/content.scss"], project: project)
    let main = try StyleSheets.readText(StyleSheets.customScss(project))
    let calls = Mutex<[String]>([])
    let snapshot: SnapshotStore.Take = { _, kind, label in calls.withLock { $0.append("\(kind) \(label)") }; return "id" }
    #expect(try await CodeBlockColors.repair(project: project, runtime: HelperRuntime.runtime, snapshot: snapshot))
    #expect(try StyleSheets.readText("\(custom)/content.scss") == Self.repaired.replacingOccurrences(of: "#CA2938", with: "#AA0000"))
    #expect(try StyleSheets.readText("\(custom)/unloaded.scss") == own)
    #expect(try StyleSheets.readText(StyleSheets.customScss(project)) == main)
    #expect(try await !CodeBlockColors.repair(project: project, runtime: HelperRuntime.runtime, snapshot: snapshot))
    #expect(calls.withLock { $0 } == ["styleChange \(L10n.t("codeColors.snapshotLabel"))"])
  }

  @Test(.enabled(if: HelperRuntime.available, "Runtime/ oder Helpers/dist fehlt"))
  func aFailedSnapshotWritesNothing() async throws {
    struct Full: Error {}
    let project = try project()
    await #expect(throws: Full.self) {
      try await CodeBlockColors.repair(project: project, runtime: HelperRuntime.runtime, snapshot: { _, _, _ in throw Full() })
    }
    #expect(try StyleSheets.readText(StyleSheets.customScss(project)) == Self.correction)
  }
}
