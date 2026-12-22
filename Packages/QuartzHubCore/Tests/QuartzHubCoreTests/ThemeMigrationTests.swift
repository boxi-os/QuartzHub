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

  /// `CodeBlockColors.repair` changes five selectors in content.scss: the file is still the template's
  /// (or the theme's site part of 1.3), not one the user changed.
  @Test func aRepairedStylesheetIsNoChangeOfTheUsers() throws {
    let scratch = try HostPathTests.Scratch(umlaut: true)
    let project = try Self.project(scratch)
    let file = NodePath.join(ThemeMigration.customFolder(project), "content.scss")
    let shipped = try StyleSheets.readText(file)
    let repaired = CodeBlockColors.repaired(shipped)
    #expect(repaired != shipped)
    try StyleSheets.writeText(repaired, to: file)
    #expect(try ThemeMigration.plan(project: project, config: Self.config()).sheets.first == .shortened("content.scss"))
    let before = CodeBlockColors.unrepaired(try ThemeMigration.websitePart("content.scss"))
    try StyleSheets.writeText(before, to: file)
    #expect(try ThemeMigration.plan(project: project, config: Self.config()).sheets.first == .current("content.scss"))
    try StyleSheets.writeText(before + "\n.x { gap: 0; }\n", to: file)
    #expect(try ThemeMigration.plan(project: project, config: Self.config()).sheets.first == .changed("content.scss"))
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

  /// qc-basic with its variables, its form errors' stylesheet and the template's catalogue, as 1.1.0
  /// to 1.2.1 set a project up.
  static func withVariables(_ scratch: HostPathTests.Scratch, _ overrides: [VariableOverride], more: String = "") async throws -> String {
    let project = NodePath.join(scratch.path, "Gärten-Ü")
    let custom = ThemeMigration.customFolder(project)
    try Posix.mkdirs(custom)
    let files = try ZipArchive.read(contentsOf: basic)
    for file in ThemeMigration.stylesheets { try Posix.write(NodePath.join(custom, file), try #require(files["files/styles/custom/\(file)"])) }
    try Posix.write(NodePath.join(custom, "foundation.scss"), Data("""
      /* quartz-variables
      { "groups": [{"id": "callouts", "label": "Callouts"}],
        "variables": [
          {"name": "tpl-callout-note", "group": "callouts", "kind": "color", "description": "Colour of note callouts."},
          {"name": "tpl-callout-danger", "group": "callouts", "kind": "color", "description": "Colour of danger callouts and of form errors.", "description_de": "Farbe der Callouts „danger“ und der Fehler in Formularen."},
          {"name": "tpl-space-md", "group": "callouts", "kind": "length"}
        ] }
      */
      .search { color: red; }\(more)

      """.utf8))
    try Posix.write(NodePath.join(custom, "plugin-forms.scss"), Data("form { --quartz-forms-error: var(--tpl-callout-danger); }\n".utf8))
    try await StyleSheets.setImportOrder(["foundation", "plugin-forms", "content", "callouts"].map { "custom/\($0).scss" }, project: project)
    try await StyleSheets.saveVariableOverrides(overrides, project: project)
    return project
  }

  static let shippedNote = VariableOverride(key: "tpl-callout-note", light: "#1D4ED8", dark: "#93B8FF")

  /// The callout colors the user set go into the theme under Obsidian's names; what nothing reads any
  /// more goes, also from the template's catalogue. 1.3.0 left all of it, and the color was lost.
  @Test func theTemplatesVariablesMoveWithTheirRules() async throws {
    let scratch = try HostPathTests.Scratch(umlaut: true)
    let project = try await Self.withVariables(scratch, [
      Self.shippedNote,
      VariableOverride(key: "tpl-callout-tip", light: "#AA0000", dark: "var(--tertiary)"),
      VariableOverride(key: "tpl-callout-danger", light: "#990000", dark: "#ff8888"),
      VariableOverride(key: "tpl-callout-quote", light: "var(--secondary)"),
      VariableOverride(key: "tpl-text-2xl", light: "2rem"),
      VariableOverride(key: "tpl-space-md", light: "1.25rem"),
      VariableOverride(key: "tpl-space-xs", light: "0.5rem"),
    ])
    let plan = try ThemeMigration.plan(project: project, config: Self.config())
    #expect(plan.carried == [VariableOverride(key: "callout-tip", light: "#AA0000", dark: "var(--text-accent-hover)"),
                             VariableOverride(key: "callout-error", light: "#990000", dark: "#ff8888"),
                             VariableOverride(key: "h2-size", light: "2rem")])
    #expect(plan.retired.contains("tpl-callout-note") && plan.retired.contains("tpl-text-2xl") && !plan.retired.contains("tpl-callout-danger"))
    #expect(plan.outside == ["tpl-space-md"])
    #expect(plan.dropped == ["tpl-callout-note", "tpl-callout-tip", "tpl-callout-quote", "tpl-text-2xl"])

    try await ThemeMigration.apply(project: project, config: Self.config()) { _, _, _ in "id" }
    let css = try ThemeAuthoring.readCss(project: project, name: "QuartzHub Basis")
    #expect(ThemeAuthoring.variableOverrides(css) == plan.carried)
    // The block stands after the theme's own colors, so it wins over them.
    let own = try #require(css.range(of: "--callout-tip: #0F766E;")), users = try #require(css.range(of: "--callout-tip: #AA0000;"))
    #expect(own.lowerBound < users.lowerBound)
    #expect(try StyleSheets.variableOverrides(project: project).map(\.key) == ["tpl-callout-danger", "tpl-space-md", "tpl-space-xs"])
    let catalog = try #require(TemplateVariables.read(project: project))
    #expect(catalog.variables.map(\.name) == ["callout-default", "callout-error", "tpl-callout-danger", "tpl-space-md"])
    #expect(try StyleSheets.readText(NodePath.join(ThemeMigration.customFolder(project), "foundation.scss")).contains(".search { color: red; }"))
  }

  /// A variable the project's own rules read stays with its row, and a changed `callouts.scss`
  /// keeps all of its colors: its rules go on over the theme's.
  @Test func aVariableStillReadStays() async throws {
    let scratch = try HostPathTests.Scratch(umlaut: true)
    let project = try await Self.withVariables(scratch, [Self.shippedNote], more: "\n.box { color: var(--tpl-callout-note); }")
    #expect(!(try ThemeMigration.plan(project: project, config: Self.config())).retired.contains("tpl-callout-note"))
    let callouts = NodePath.join(ThemeMigration.customFolder(project), "callouts.scss")
    try Posix.write(callouts, try Posix.read(callouts) + Data("\n.callout { gap: 0; }\n".utf8))
    try await StyleSheets.saveVariableOverrides([VariableOverride(key: "tpl-callout-tip", light: "#AA0000", dark: "#BB0000")], project: project)
    let plan = try ThemeMigration.plan(project: project, config: Self.config())
    #expect(plan.carried.isEmpty && !plan.retired.contains { $0.hasPrefix("tpl-callout") })
  }

  /// Every variable the basic template sets or describes does something: a rule of its stylesheets or
  /// its theme reads it, or it is one the theme takes. 1.3.0's template had 14 without (2026-12-03).
  @Test func theBasisTemplateHasNoVariableWithoutEffect() throws {
    let files = try ZipArchive.read(contentsOf: try #require(BuiltinTemplate.developmentCopy))
    func text(_ name: String) throws -> String { String(decoding: try #require(files[name]), as: UTF8.self) }
    let part = try #require(JSJSON.parse(Data(try text("parts/cssVariables.json").utf8)).objectValue?["overrides"]?.arrayValue)
    let set = part.compactMap { $0.objectValue?["key"]?.stringValue }
    let values = part.compactMap { $0.objectValue }.flatMap { [$0["light"]?.stringValue ?? "", $0["dark"]?.stringValue ?? ""] }
    let sheets = try files.names.filter { $0.hasPrefix("files/styles/") || $0.hasPrefix("files/themes/") }.map(text)
    let read = (sheets + values).joined(separator: "\n")
    let themeCss = try text("files/themes/QuartzHub Basis/theme.css")
    let described = sheets.flatMap { TemplateVariables.catalogs(in: $0) }.flatMap { $0.variables }.map { $0.name }
    #expect(set.count > 50 && described.count > 50)
    let idle = Set(set + described).filter {
      !ThemeAuthoring.takesVariable($0, themeCss: themeCss) && !VariableResolve.referencedVariables(read).contains($0)
    }
    #expect(idle.sorted() == [])
  }

  /// The template's `foundation.scss` as it was until 2026-12-02 becomes, through the move, the one of
  /// the template now: `scripts/template-theme-variables.mjs` and the move write the same rows.
  @Test func theMoveWritesTheTemplatesRows() throws {
    let files = try ZipArchive.read(contentsOf: try #require(BuiltinTemplate.developmentCopy))
    let now = String(decoding: try #require(files["files/styles/custom/foundation.scss"]), as: UTF8.self)
    let rows = try #require(JSJSON.parse(Data(ThemeAuthoring.basisResource("website/variables.json").utf8)).objectValue?["rows"]?.arrayValue)
    var before = now
    for row in rows {
      let from = try #require(row.objectValue?["from"]?.stringValue), to = try #require(row.objectValue?["to"]?.arrayValue)
      before = before.replacingOccurrences(of: to.compactMap(\.stringValue).joined(separator: ",\n    "), with: from, options: .literal)
    }
    #expect(before.contains("\"tpl-callout-note\"") && !before.contains("\"callout-default\""))
    let retired = ThemeMigration.taken.filter(\.vanishes).map(\.key)
    #expect(retired.count == 14)
    #expect(try ThemeMigration.catalogue(before, retired: retired, whole: true) == now)
    #expect(try ThemeMigration.catalogue(now, retired: retired, whole: true) == nil)
  }
}
