import Foundation

/// An own theme out as an Obsidian theme (plan-weniger-nachziehen.md, B5): its folder is already in
/// the form of Obsidian's theme folder, so export is a copy of `theme.css`, `manifest.json` and a
/// `LICENSE`, into a folder, a ZIP or a vault's `.obsidian/themes/<Name>/`, optionally made the
/// vault's theme (`cssTheme` in `appearance.json`). What only the website has is said, not exported
/// (`websiteOnly`); Style Settings chosen in QuartzHub are named, never written into a plugin's data
/// (Nutzer, 2026-12-02).
public enum ThemeExport {
  public enum Failure: Error, Equatable {
    /// `theme.css` or `manifest.json` is not in the theme's folder.
    case missing(String)
    /// The target folder or file exists; nothing was written.
    case exists(String)
    /// The target is a link or not a folder: never written through.
    case notAFolder(String)
    /// The chosen folder has no `.obsidian/`.
    case notAVault(String)
    /// `appearance.json` is there but is no JSON object: left as it is.
    case appearanceUnreadable(String)
  }

  /// The files of a theme folder that go out, in this order; `LICENSE` only when there is one.
  static let files = [ThemeAuthoring.cssFile, ThemeAuthoring.manifestFile, ThemeAuthoring.licenseFile]

  /// Each file's name in the folder and its bytes.
  public static func entries(project: String, name: String) throws -> [(name: String, data: Data)] {
    let folder = ThemeAuthoring.folder(project: project, name: name)
    var out: [(name: String, data: Data)] = []
    for file in files {
      let path = NodePath.join(folder, file)
      guard Posix.kind(path) == .file else {
        if file == ThemeAuthoring.licenseFile { continue }
        throw Failure.missing(path)
      }
      out.append((file, try Posix.read(path)))
    }
    return out
  }

  /// `<parent>/<name>/` with the theme's files. An existing folder is written into only with
  /// `replace`, and then only the theme's files change: a `LICENSE` the theme no longer has goes,
  /// nothing else in the folder is touched.
  @discardableResult
  public static func toFolder(project: String, name: String, parent: String, replace: Bool = false) throws -> String {
    let target = NodePath.join(parent, name)
    try write(try entries(project: project, name: name), to: target, replace: replace)
    return target
  }

  /// A theme's files into `target`, the rule of `toFolder`; also a template's theme folder (B6).
  static func write(_ entries: [(name: String, data: Data)], to target: String, replace: Bool) throws {
    switch Posix.kind(target) {
    case nil: break
    case .directory?: if !replace { throw Failure.exists(target) }
    default: throw Failure.notAFolder(target)
    }
    try Posix.mkdirs(target)
    for file in files {
      let path = NodePath.join(target, file)
      if let kind = Posix.kind(path), kind != .file { throw Failure.notAFolder(path) }
    }
    for entry in entries { try JSONStore.writeAtomic(entry.data, to: NodePath.join(target, entry.name)) }
    let license = NodePath.join(target, ThemeAuthoring.licenseFile)
    if !entries.contains(where: { $0.name == ThemeAuthoring.licenseFile }), Posix.kind(license) == .file { try Posix.unlink(license) }
  }

  /// Whether `<parent>/<name>` is there (the sheet asks before replacing).
  public static func folderExists(parent: String, name: String) -> Bool { Posix.kind(NodePath.join(parent, name)) != nil }

  /// A ZIP with the folder `<name>/` at its root, as Obsidian's theme folder unpacks.
  public static func zip(project: String, name: String, to file: String) throws {
    let entries = try entries(project: project, name: name).map { ZipArchive.Entry(name: "\(name)/\($0.name)", data: $0.data) }
    try ZipArchive.write(entries, to: file)
  }

  /// A folder is a vault when it has `.obsidian/` (a folder, not a link).
  public static func isVault(_ path: String) -> Bool { Posix.kind(NodePath.join(path, ".obsidian")) == .directory }

  public static func themesFolder(vault: String) -> String { NodePath.join(vault, ".obsidian", "themes") }

  /// Whether the vault already has a theme folder of this name (the sheet asks before replacing).
  public static func vaultHas(_ vault: String, name: String) -> Bool { Posix.kind(NodePath.join(themesFolder(vault: vault), name)) != nil }

  /// Into the vault's `.obsidian/themes/<name>/`; with `use`, made the vault's theme.
  @discardableResult
  public static func toVault(project: String, name: String, vault: String, replace: Bool = false, use: Bool = false) throws -> String {
    guard isVault(vault) else { throw Failure.notAVault(vault) }
    let themes = themesFolder(vault: vault)
    if let kind = Posix.kind(themes), kind != .directory { throw Failure.notAFolder(themes) }
    if use { _ = try appearance(vault: vault) } // unreadable: fail before anything is written
    let target = try toFolder(project: project, name: name, parent: themes, replace: replace)
    if use { try setTheme(vault: vault, name: name) }
    return target
  }

  static func appearancePath(vault: String) -> String { NodePath.join(vault, ".obsidian", "appearance.json") }

  /// The vault's `appearance.json`, empty when there is none.
  static func appearance(vault: String) throws -> JSONObject {
    let path = appearancePath(vault: vault)
    guard let kind = Posix.kind(path) else { return JSONObject() }
    guard kind == .file, let object = (try? JSJSON.parse(Posix.read(path)))?.objectValue else { throw Failure.appearanceUnreadable(path) }
    return object
  }

  /// `cssTheme` set to the theme's folder name, every other key kept in its place.
  static func setTheme(vault: String, name: String) throws {
    var object = try appearance(vault: vault)
    object["cssTheme"] = .string(name)
    try JSONStore.write(.object(object), to: appearancePath(vault: vault))
  }

  // MARK: what stays on the website

  public enum WebsiteOnly: Equatable, Sendable {
    /// Overrides in `_quartzcontrol.scss`: Quartz's names, template and plugin variables.
    case variables(count: Int)
    /// Rules of one's own in `custom.scss`.
    case customCss
    /// Stylesheets from `custom/` and `imported/` the site loads.
    case stylesheets(count: Int)
    /// Style Settings values of the entry; the vault has its own in the plugin Style Settings.
    case styleSettings(count: Int)
    /// Snippets of the entry, as the config names them.
    case snippets([String])
    /// The families the theme's fonts block names: Obsidian shows them only when installed, the
    /// project's font files do not go out.
    case fonts([String])
  }

  /// What the site has on top of the theme. Layout, frames and plugins are the website's always and
  /// are not listed.
  public static func websiteOnly(project: String, config: QuartzConfig, name: String) -> [WebsiteOnly] {
    var out: [WebsiteOnly] = []
    let overrides = (try? StyleSheets.variableOverrides(project: project)) ?? []
    if !overrides.isEmpty { out.append(.variables(count: overrides.count)) }
    if let custom = try? StyleSheets.readCustom(project: project), hasRules(ownPart(custom.content)) { out.append(.customCss) }
    let order = (try? StyleSheets.currentOrder(project: project)) ?? []
    if !order.isEmpty { out.append(.stylesheets(count: order.count)) }
    let options = config.plugins.first { $0.source == .string(ThemeAuthoring.pluginSource) }?.object["options"]?.objectValue
    if let settings = options?["styleSettings"]?.objectValue, !settings.keys.isEmpty { out.append(.styleSettings(count: settings.keys.count)) }
    let snippets = options?["snippets"]?.arrayValue?.compactMap(\.stringValue) ?? []
    if !snippets.isEmpty { out.append(.snippets(snippets)) }
    if let css = try? ThemeAuthoring.readCss(project: project, name: name) {
      let families = fontFamilies(ThemeAuthoring.declarations(css, block: "fonts"))
      if !families.isEmpty { out.append(.fonts(families)) }
    }
    return out
  }

  /// custom.scss without what QuartzHub keeps there (the blocks of an older project, the line that
  /// loads `_quartzcontrol.scss`).
  static func ownPart(_ custom: String) -> String {
    ManagedBlocks.movedMarkers.reduce(ManagedBlocks.stripManagedUse(custom)) { ManagedBlocks.strip($0, $1) }
  }

  /// Anything but comments, white space and `@use` lines (Quartz's own `custom.scss` starts with one).
  static func hasRules(_ scss: String) -> Bool {
    var stripped = JSText.replaceAll(scss, #"/\*[\s\S]*?\*/"#, with: "")
    stripped = JSText.replaceAll(stripped, #"(?m)^[ \t]*//.*$"#, with: "")
    stripped = JSText.replaceAll(stripped, #"(?m)^[ \t]*@use\b[^;]*;"#, with: "")
    return !JS.trim(stripped).isEmpty
  }

  /// The first family of each font value, unquoted, once each.
  static func fontFamilies(_ declarations: ThemeAuthoring.Declarations) -> [String] {
    var seen: [String] = []
    for scope in [declarations.body, declarations.light, declarations.dark] {
      for key in scope.keys {
        guard let value = scope[key]?.stringValue, let first = value.split(separator: ",").first else { continue }
        let family = JS.trim(String(first)).trimmingCharacters(in: CharacterSet(charactersIn: "\"'"))
        if !family.isEmpty, !family.hasPrefix("var("), !seen.contains(family) { seen.append(family) }
      }
    }
    return seen
  }
}
