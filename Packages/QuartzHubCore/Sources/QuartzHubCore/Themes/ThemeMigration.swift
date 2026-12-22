import CryptoKit
import Foundation

/// „Auf eigenes Theme umstellen“ (plan-weniger-nachziehen.md, B6): a project built on qc-basic moves
/// to QuartzHub Basis in one step, after a snapshot (Nutzer, 2026-12-02). The theme is made from the
/// config (or a folder of that name is taken as it is), the variables in Obsidian's names go into it
/// (B4c), the template's own variables as `ThemeMigrationVariables` says, and qc-basic's `content.scss`
/// and `callouts.scss`, whose rules the theme now says, are cut to the site's part (B3), only where the
/// file is a version qc-basic shipped: a file the user changed stays and is named. The config is the caller's to write, through the page's own save, so
/// the entry, Google fonts and `extends` go the one way they always go.
///
/// `components-note.scss` stays: its rules are the site's (outline, backlinks, graph). That the
/// properties look like Obsidian's under a theme is Obsidian's rules for the classes Quartz renders,
/// not qc-basic's; undoing it would mean copying Quartz's own rules into the site (measured
/// 2026-12-02, decisions/eigenes-theme.md, B6b).
public enum ThemeMigration {
  /// qc-basic's stylesheets the theme takes over, under `quartz/styles/custom/`.
  static let stylesheets = ["content.scss", "callouts.scss"]

  /// SHA-256 of every version qc-basic shipped of them, QuartzControl 1.3.0 to the Quartz 5.2
  /// template (the history of `Resources/templates/qc-basic.qtpl`, 2026-12-02).
  static let shipped: [String: Set<String>] = [
    "content.scss": ["ab64583038d4d3914372fbab2bc2e17de8ec35f3c01567607ba3b89d46cc1868",
                     "3c74f3222b182360f10c70f8db5adab1c04f46f0755c2577213c7b5cdd029f90"],
    "callouts.scss": ["7127fdc2d6c50dec774a6c1966aa02b8f10118d89f366c6f45a9b50b0b73de44"],
  ]

  public enum Sheet: Equatable, Sendable {
    /// A version qc-basic shipped: cut to the site's part.
    case shortened(String)
    /// The user's own version: left as it is; its rules keep acting over the theme's.
    case changed(String)
    /// Already the site's part (a second run, or the new template).
    case current(String)
  }

  public struct Plan: Equatable, Sendable {
    public var theme: String
    /// A folder of the name is there and is used as it is.
    public var themeExists: Bool
    /// Overrides in Obsidian's names that move into the theme.
    public var variables: [String]
    /// Overrides in Quartz's color names: they stay, and act inside the note no more (B1).
    public var quartzNames: [String]
    /// The template's variables the user changed, under the names the theme has for them
    /// (`--tpl-callout-note` → `--callout-default`); they go into the theme.
    public var carried: [VariableOverride] = []
    /// The template's variables nothing reads after the move: their overrides go, the template's
    /// catalogue names Obsidian's instead.
    public var retired: [String] = []
    /// Those of them the project sets.
    public var dropped: [String] = []
    /// Changed variables of the template that act only around the note from now on.
    public var outside: [String] = []
    public var sheets: [Sheet]
    /// The theme of the list the site loads now, which the own theme replaces.
    public var replaces: String?
  }

  static func customFolder(_ project: String) -> String { NodePath.join(StyleSheets.stylesDirectory(project), "custom") }

  static func sha256(_ data: Data) -> String { SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined() }

  /// The site's part of a stylesheet, as the theme leaves it (`Resources/theme-basis/website/`).
  public static func websitePart(_ file: String) throws -> String { try ThemeAuthoring.basisResource("website/\(file)") }

  /// Whether the project looks like qc-basic: one of the two stylesheets is there. Without them there
  /// is nothing to move, and „Neues Theme…“ does the rest.
  public static func applies(project: String) -> Bool {
    stylesheets.contains { Posix.kind(NodePath.join(customFolder(project), $0)) == .file }
  }

  public static func plan(project: String, config: QuartzConfig) throws -> Plan {
    let name = ThemeAuthoring.basisName
    let overrides = try StyleSheets.variableOverrides(project: project)
    let themeCss = try (try? ThemeAuthoring.readCss(project: project, name: name)) ?? ThemeAuthoring.basisRules()
    let quartz = Set(ThemeAuthoring.colorTargets.map(\.quartz))
    var sheets: [Sheet] = []
    for file in stylesheets {
      let path = NodePath.join(customFolder(project), file)
      guard Posix.kind(path) == .file else { continue }
      let text = String(decoding: try Posix.read(path), as: UTF8.self)
      // `CodeBlockColors.repair` is no change of the user's: the file counts as the one it was.
      if shipped[file]?.contains(sha256(Data(CodeBlockColors.unrepaired(text).utf8))) == true { sheets.append(.shortened(file)) }
      else if CodeBlockColors.repaired(text) == (try websitePart(file)) { sheets.append(.current(file)) }
      else { sheets.append(.changed(file)) }
    }
    let entry = config.plugins.first { FontDelivery.enabled($0) && $0.source == .string(ThemeAuthoring.pluginSource) }
    let spec = entry?.object["options"]?["theme"]?.stringValue
    let move = try templateMove(project: project, overrides: overrides, sheets: sheets)
    return Plan(theme: name, themeExists: Posix.kind(ThemeAuthoring.folder(project: project, name: name)) != nil,
                variables: overrides.filter { ThemeAuthoring.takesVariable($0.key, themeCss: themeCss) }.map(\.key),
                quartzNames: overrides.filter { quartz.contains($0.key) }.map(\.key),
                carried: move.carried, retired: move.retired,
                dropped: overrides.map(\.key).filter(move.retired.contains), outside: move.outside,
                sheets: sheets, replaces: spec.flatMap { ThemeAuthoring.name(ofEntry: $0) == nil ? $0 : nil })
  }

  /// Snapshot, theme, variables, stylesheets, in that order; a snapshot that fails stops it before
  /// anything is written. Answers the plan it carried out; the caller then makes the theme the
  /// site's (`ThemeAuthoring.using`) and saves the config.
  @discardableResult
  public static func apply(project: String, config: QuartzConfig, snapshot: SnapshotStore.Take) async throws -> Plan {
    let plan = try plan(project: project, config: config)
    _ = try await snapshot(project, "styleChange", plan.theme)
    if !plan.themeExists {
      let blocks = ThemeAuthoring.blocks(from: config)
      try await ThemeAuthoring.create(project: project, name: plan.theme, colors: blocks.colors, fonts: blocks.fonts, start: .basis)
    }
    let overrides = try StyleSheets.variableOverrides(project: project)
    let moving = overrides.filter { plan.variables.contains($0.key) } + plan.carried
    if !moving.isEmpty {
      let css = try ThemeAuthoring.readCss(project: project, name: plan.theme)
      // What the theme's block has already stays, a value from the site's file wins.
      var merged = ThemeAuthoring.variableOverrides(css).filter { o in !moving.contains { $0.key == o.key } }
      merged += moving
      try await ThemeAuthoring.write(project: project, name: plan.theme, block: ThemeAuthoring.variablesBlock,
                                     ThemeAuthoring.variableDeclarations(merged))
    }
    let staying = overrides.filter { !plan.variables.contains($0.key) && !plan.dropped.contains($0.key) }
    if staying.count != overrides.count { try await StyleSheets.saveVariableOverrides(staying, project: project) }
    for case .shortened(let file) in plan.sheets {
      try await ProjectLock.styles.run(project) {
        try StyleSheets.writeText(try websitePart(file), to: NodePath.join(customFolder(project), file))
      }
    }
    if !plan.retired.isEmpty {
      let whole = stylesheets.allSatisfy { plan.sheets.contains(.shortened($0)) }
      try await ProjectLock.styles.run(project) {
        for path in try StyleSheets.loadedStylesheetsLastFirst(project: project) {
          if let text = try catalogue(try StyleSheets.readText(path), retired: plan.retired, whole: whole) { try StyleSheets.writeText(text, to: path) }
        }
      }
    }
    return plan
  }
}
