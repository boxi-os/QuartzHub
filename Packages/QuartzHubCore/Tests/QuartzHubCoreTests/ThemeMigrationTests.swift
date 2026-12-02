import Foundation
import Synchronization
import Testing
@testable import QuartzHubCore

/// „Auf eigenes Theme umstellen“ (B6b) on a project with qc-basic's stylesheets.
struct ThemeMigrationTests {
  /// QuartzControl 1.3.0's qc-basic, the oldest version the migration knows.
  static let basic = NodePath.normalize("\(NodePath.dirname(#filePath))/Fixtures/templates/qc-basic-1.3.0.qtpl")

  static func project(_ scratch: HostPathTests.Scratch) throws -> String {
    let project = NodePath.join(scratch.path, "Gärten-Ü")
    let custom = ThemeMigration.customFolder(project)
    try Posix.mkdirs(custom)
    let files = try ZipArchive.read(contentsOf: basic)
    try Posix.write(NodePath.join(custom, "content.scss"), try #require(files["files/styles/custom/content.scss"]))
    // The user's own callouts: not qc-basic's any more.
    let callouts = try #require(files["files/styles/custom/callouts.scss"])
    try Posix.write(NodePath.join(custom, "callouts.scss"), callouts + Data("\n.callout { gap: 0; }\n".utf8))
    return project
  }

  static func config() -> QuartzConfig {
    var config = QuartzConfig()
    config.theme["colors"] = .object(JSONObject([("lightMode", .object(JSONObject([("secondary", .string("#284b63"))]))),
                                                 ("darkMode", .object(JSONObject([("secondary", .string("#7b97aa"))])))]))
    config.plugins.append(PluginEntry(object: JSONObject([("source", .string("@quartz-themes/core")), ("enabled", .bool(true)),
                                                          ("options", .object(JSONObject([("theme", .string("minimal"))])))])))
    return config
  }

  @Test func aQcBasicProjectMovesInOneStep() async throws {
    let scratch = try HostPathTests.Scratch(umlaut: true)
    let project = try Self.project(scratch)
    #expect(ThemeMigration.applies(project: project))
    try Posix.mkdirs(StyleSheets.stylesDirectory(project))
    try await StyleSheets.saveVariableOverrides([
      VariableOverride(key: "text-normal", light: "#222222", dark: "#dddddd"),
      VariableOverride(key: "secondary", light: "#aa0000", dark: nil),
      VariableOverride(key: "tpl-space-md", light: "1rem", dark: nil),
    ], project: project)

    let plan = try ThemeMigration.plan(project: project, config: Self.config())
    #expect(plan.theme == "QuartzHub Basis" && !plan.themeExists && plan.replaces == "minimal")
    #expect(plan.variables == ["text-normal"] && plan.quartzNames == ["secondary"])
    #expect(plan.sheets == [.shortened("content.scss"), .changed("callouts.scss")])

    // A snapshot that fails stops it before anything is written.
    struct Refused: Error {}
    await #expect(throws: Refused.self) {
      try await ThemeMigration.apply(project: project, config: Self.config()) { _, _, _ in throw Refused() }
    }
    #expect(Posix.kind(ThemeAuthoring.folder(project: project, name: "QuartzHub Basis")) == nil)

    let taken = Mutex<[String]>([])
    try await ThemeMigration.apply(project: project, config: Self.config()) { _, kind, label in
      taken.withLock { $0.append("\(kind):\(label)") }
      return "id"
    }
    #expect(taken.withLock { $0 } == ["styleChange:QuartzHub Basis"])
    let css = try ThemeAuthoring.readCss(project: project, name: "QuartzHub Basis")
    #expect(ThemeAuthoring.declarations(css, block: "colors").light["--text-accent"] == .string("#284b63"))
    #expect(ThemeAuthoring.variableOverrides(css) == [VariableOverride(key: "text-normal", light: "#222222", dark: "#dddddd")])
    #expect(try StyleSheets.variableOverrides(project: project).map(\.key) == ["secondary", "tpl-space-md"])
    let custom = ThemeMigration.customFolder(project)
    #expect(try StyleSheets.readText(NodePath.join(custom, "content.scss")) == ThemeMigration.websitePart("content.scss"))
    #expect(try StyleSheets.readText(NodePath.join(custom, "callouts.scss")).hasSuffix(".callout { gap: 0; }\n"))

    // A second time: the folder is taken as it is, the stylesheet is already the site's part.
    let again = try ThemeMigration.plan(project: project, config: Self.config())
    #expect(again.themeExists && again.variables.isEmpty && again.sheets == [.current("content.scss"), .changed("callouts.scss")])
  }

  @Test func withoutQcBasicsStylesheetsThereIsNothingToMove() throws {
    let scratch = try HostPathTests.Scratch(umlaut: true)
    #expect(!ThemeMigration.applies(project: scratch.path))
  }

  /// The site's part of each stylesheet keeps nothing the theme says: no rule for the note's text,
  /// headings or callout colors (the counter-check: qc-basic's own file has them).
  @Test func theWebsitePartLeavesTheContentToTheTheme() throws {
    let files = try ZipArchive.read(contentsOf: Self.basic)
    let original = String(decoding: try #require(files["files/styles/custom/callouts.scss"]), as: UTF8.self)
    #expect(original.contains("[data-callout=\"note\"]"))
    #expect(!(try ThemeMigration.websitePart("callouts.scss")).contains("data-callout="))
  }
}
