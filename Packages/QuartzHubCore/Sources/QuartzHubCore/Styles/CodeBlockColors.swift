import Foundation

/// The colours of highlighted code on a site whose plugin moved from Shiki to Opal.
///
/// `@quartz-community/syntax-highlighting` 2 (with Quartz 5.6) colours code with Obsidian's
/// `--code-*` variables unless `engine: shiki` is set, also for a config that only names
/// `theme: github-light`. qc-basic corrected the Shiki colours that missed 4.5:1 on its code
/// surface (`--shiki-light:#…`); those rules match nothing any more, and 2302 of 7684 pieces of code
/// text fell below 4.5:1 on gui-test (decisions/phase-5-gleichstand.md, „Quartz 5.6: Code-Farben mit
/// Opal“). QuartzHub Basis has the same corrected colours in Obsidian's names; a project without a
/// theme gets them into its `css-vars` block, on request (Nutzer, 2026-12-19).
public enum CodeBlockColors {
  /// Obsidian's names; the values are QuartzHub Basis'. `--code-background` is not among them: the
  /// site's own stylesheet sets the code surface.
  public static let names = ["code-comment", "code-function", "code-important", "code-keyword", "code-operator",
                             "code-property", "code-punctuation", "code-string", "code-tag", "code-value"]

  public enum Finding: Equatable, Sendable {
    /// Nothing to offer: Shiki still colours the code, a theme does, or the site has colours of its own.
    case none
    /// The template's correction acts no more and nothing stands in for it.
    case missing
    /// The installed plugin or a stylesheet could not be read: no statement either way.
    case unreadable
  }

  /// Whether this project's plugin colours with Opal, asked of the installed package's manifest
  /// (`quartz.defaultOptions.engine`), not of a version: 1.x has no engines and passes the option
  /// over. nil: the package could not be read.
  static func usesOpal(project: String, entry: PluginEntry) -> Bool? {
    guard let source = PluginSource(entry.source), let dir = PluginSchemaReader.packageDirectory(project: project, source: source),
          case .ok(let package) = JSONStore.peek(NodePath.join(dir, "package.json")) else { return nil }
    guard let standard = package["quartz"]?["defaultOptions"]?["engine"]?.stringValue else { return false }
    // As the plugin reads it: anything but "shiki" is Opal.
    return (entry.object["options"]?["engine"]?.stringValue ?? standard) != "shiki"
  }

  public static func find(project: String, config: QuartzConfig) -> Finding {
    guard let entry = config.plugins.first(where: { FontDelivery.enabled($0) && BuiltinProcessing.officialPluginName($0.source) == "syntax-highlighting" }),
          !FontDelivery.hasTheme(config) else { return .none }
    guard let opal = usesOpal(project: project, entry: entry) else { return .unreadable }
    guard opal else { return .none }
    do {
      let css = try StyleSheets.loadedStylesheetsLastFirst(project: project).map(StyleSheets.readText).joined(separator: "\n")
      guard JSText.test(css, #"--shiki-(?:light|dark):[ \t]*#"#) else { return .none }
      let own = names.contains { JSText.test(css, "--\($0)[\(JSText.space)]*:") }
      return own ? .none : .missing
    } catch {
      return .unreadable
    }
  }

  /// The ten colours as QuartzHub Basis sets them, light and dark.
  static func colors() throws -> [VariableOverride] {
    let css = try ThemeAuthoring.basisRules()
    func block(_ selector: String) throws -> JSONObject {
      guard let match = JSText.matches(css, "\\n\\\(selector) \\{([^}]*)\\}").first, let body = match.groups[1] else { throw CocoaError(.fileReadCorruptFile) }
      return VariableOverrides.declarations(body)
    }
    let light = try block(".theme-light"), dark = try block(".theme-dark")
    return try names.map { name in
      guard let value = light[name]?.stringValue, let darkValue = dark[name]?.stringValue else { throw CocoaError(.fileReadCorruptFile) }
      return VariableOverride(key: name, light: value, dark: darkValue)
    }
  }

  /// Snapshot, then the colours behind the page's own variables. Looks again first: false when there
  /// is nothing to add any more. A snapshot that fails stops it before anything is written.
  @discardableResult
  public static func add(project: String, runtime: RuntimeLocation = .current, snapshot: SnapshotStore.Take) async throws -> Bool {
    let config = try await ConfigFile.read(project: project, runtime: runtime)
    guard find(project: project, config: config) == .missing else { return false }
    let colors = try colors()
    _ = try await snapshot(project, "styleChange", L10n.t("codeColors.snapshotLabel"))
    // Read and written under one lock: a save of the Variables tab in between is not lost.
    try await ProjectLock.styles.run(project) {
      let overrides = try StyleSheets.variableOverrides(project: project)
      let added = colors.filter { color in !overrides.contains { $0.key == color.key } }
      let changes: [String: String?] = ["css-vars": VariableOverrides.render(overrides + added)]
      try StyleSheets.writeManagedBlocksNow(changes, project: project)
    }
    return true
  }
}
