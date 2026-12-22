import Foundation

/// The template's corrected code colours, on a site whose Quartz writes the colours differently.
///
/// qc-basic corrects the five colours of github-light/github-dark that miss 4.5:1 on its code
/// surface, by the inline style Quartz puts on every token: `pre span[style*="--shiki-light:#D73A49"]`.
/// `@quartz-community/syntax-highlighting` 3 (with Quartz 5.6) highlights with Fire Opal instead of
/// Shiki: the same colours, but `#d73a49`. An attribute selector compares case, so the rules match
/// nothing any more, and 970 of 7775 pieces of code text on gui-test fell below 4.5:1 in light mode
/// (decisions/phase-5-gleichstand.md, „Quartz 5.6“). `[… i]` matches both. On request, after a
/// snapshot, and only the selector: a colour the user changed in the rule stays (Nutzer, 2026-12-22).
public enum CodeBlockColors {
  public enum Finding: Equatable, Sendable {
    /// Nothing to offer: the correction acts, or there is none, or a theme colours the code.
    case none
    /// A loaded stylesheet has a correction that matches nothing any more.
    case outdated
    /// The installed plugin or a stylesheet could not be read: no statement either way.
    case unreadable
  }

  /// A selector on a token's colour, written with a capital digit and compared by case.
  private static let byCase = #"(\[style\*=(["'])--shiki-(?:light|dark):[ \t]*#(?=[0-9a-f]*[A-F])[0-9A-Fa-f]{3,8};?\2)\]"#
  private static let anyCase = #"(\[style\*=(["'])--shiki-(?:light|dark):[ \t]*#(?=[0-9a-f]*[A-F])[0-9A-Fa-f]{3,8};?\2) i\]"#

  static func repaired(_ css: String) -> String { JSText.replaceAll(css, byCase, template: "$1 i]") }

  /// The stylesheet as it was before `repaired`: `ThemeMigration` knows the template's files by hash.
  static func unrepaired(_ css: String) -> String { JSText.replaceAll(css, anyCase, template: "$1]") }

  /// Whether this project's plugin highlights with Fire Opal, asked of the installed package's
  /// manifest, not of a version. nil: the package could not be read.
  static func usesFireOpal(project: String, entry: PluginEntry) -> Bool? {
    guard let source = PluginSource(entry.source), let dir = PluginSchemaReader.packageDirectory(project: project, source: source),
          case .ok(let package) = JSONStore.peek(NodePath.join(dir, "package.json")) else { return nil }
    return package["dependencies"]?["fire-opal"] != nil
  }

  /// Whether the corrected colours are on the site at all: github-light or github-dark, which are
  /// also the plugin's defaults. One name stands for both modes.
  static func usesGitHubColors(_ entry: PluginEntry) -> Bool {
    guard let theme = entry.object["options"]?["theme"] else { return true }
    if let name = theme.stringValue { return name == "github-light" || name == "github-dark" }
    return (theme["light"]?.stringValue ?? "github-light") == "github-light" || (theme["dark"]?.stringValue ?? "github-dark") == "github-dark"
  }

  public static func find(project: String, config: QuartzConfig) -> Finding {
    guard let entry = config.plugins.first(where: { FontDelivery.enabled($0) && BuiltinProcessing.officialPluginName($0.source) == "syntax-highlighting" }),
          usesGitHubColors(entry), !FontDelivery.hasTheme(config) else { return .none }
    guard let fireOpal = usesFireOpal(project: project, entry: entry) else { return .unreadable }
    guard fireOpal else { return .none }
    do {
      let sheets = try StyleSheets.loadedStylesheetsLastFirst(project: project).map(StyleSheets.readText)
      return sheets.contains { JSText.test($0, byCase) } ? .outdated : .none
    } catch {
      return .unreadable
    }
  }

  /// Snapshot, then the selectors in every loaded stylesheet. Looks again first: false when there is
  /// nothing to repair any more. A snapshot that fails stops it before anything is written.
  @discardableResult
  public static func repair(project: String, runtime: RuntimeLocation = .current, snapshot: SnapshotStore.Take) async throws -> Bool {
    let config = try await ConfigFile.read(project: project, runtime: runtime)
    guard find(project: project, config: config) == .outdated else { return false }
    _ = try await snapshot(project, "styleChange", L10n.t("codeColors.snapshotLabel"))
    // Read and written under one lock: a save of the CSS tab in between is not lost.
    try await ProjectLock.styles.run(project) {
      for path in try StyleSheets.loadedStylesheetsLastFirst(project: project) {
        let css = try StyleSheets.readText(path)
        let next = repaired(css)
        if next != css { try StyleSheets.writeText(next, to: path) }
      }
    }
    return true
  }
}
