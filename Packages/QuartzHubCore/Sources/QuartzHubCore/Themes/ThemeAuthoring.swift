import Foundation

/// A project's own theme (plan-weniger-nachziehen.md, B; decisions/eigenes-theme.md): a folder in the
/// form of Obsidian's theme folder, `themes/<Name>/` with `theme.css` and `manifest.json` (and the
/// `LICENSE` of a copy), loaded by the site with `theme: ./themes/<Name>` through
/// `@quartz-themes/core` and by Obsidian from `.obsidian/themes/<Name>/`, so an export is a copy.
///
/// The source is `theme.css` itself. QuartzHub writes only between its markers
/// (`/* --- QuartzHub:managed:<id>:start --- */`), everything else is the user's, as in custom.scss.
/// The marker name is QuartzHub's own: QuartzControl never reads the file, and the comment travels
/// into every vault the theme is copied to.
///
/// Everything is said in Obsidian's names. core points Quartz's colors at them on the site (its
/// `BRIDGE`, checked against core by `scripts/theme-bridge-golden.mjs`), and a value in Quartz's
/// names in custom.scss no longer reaches the page once a theme is on (B0.1). Fonts stay Quartz's
/// (`themeFonts: false`); the theme's font block names the same families for Obsidian, and core
/// takes it out on the site. A copied community theme (`ThemeCopy`) keeps its fonts (`themeFonts`).
public enum ThemeAuthoring {
  public static let directory = "themes"
  public static let cssFile = "theme.css"
  public static let manifestFile = "manifest.json"
  public static let licenseFile = "LICENSE"
  public static let marker = "QuartzHub"
  static let pluginSource = "@quartz-themes/core"
  /// The lowest Obsidian a new theme claims; the variables it writes are older than 1.0.
  static let minAppVersion = "1.0.0"

  // MARK: name and place

  public enum NameProblem: Error, Equatable, Sendable {
    case empty
    /// A `/`, `\` or `:`: the name is a folder in the project and in a vault.
    case separator
    /// A hidden folder; Obsidian lists none.
    case leadingDot
    /// Space before or after: Finder shows none, and Obsidian's list sorts by it.
    case surroundingSpace
    case control
    /// More than a file name may have (255 bytes).
    case tooLong
  }

  /// Whether `name` can be the theme's folder and its name in `manifest.json`: Obsidian installs a
  /// theme under its name and `appearance.json` names the folder, so both are the same text.
  public static func check(name: String) -> NameProblem? {
    let trimmed = JS.trim(name)
    if trimmed.isEmpty { return .empty }
    if trimmed != name { return .surroundingSpace }
    if name.contains(where: { "/\\:".contains($0) }) { return .separator }
    if name.hasPrefix(".") { return .leadingDot }
    if name.unicodeScalars.contains(where: { $0.properties.generalCategory == .control }) { return .control }
    if name.utf8.count > 255 { return .tooLong }
    return nil
  }

  public static func folder(project: String, name: String) -> String { NodePath.join(project, directory, name) }

  /// The `theme:` value that loads it: a path, which core reads as a folder with `theme.css`.
  public static func entry(name: String) -> String { "./\(directory)/\(name)" }

  /// The own theme a `theme:` value names: `./themes/<Name>`, with or without a trailing `/` or
  /// `/theme.css`; nil for anything else (a theme of the list, a file elsewhere).
  public static func name(ofEntry spec: String) -> String? {
    var rest = JS.trim(spec)
    guard rest.hasPrefix("./\(directory)/") else { return nil }
    rest = String(rest.dropFirst(directory.count + 3))
    if rest.hasSuffix("/" + cssFile) { rest = String(rest.dropLast(cssFile.count + 1)) }
    if rest.hasSuffix("/") { rest = String(rest.dropLast()) }
    return check(name: rest) == nil ? rest : nil
  }

  /// The folders under `themes/` that hold a `theme.css`, in byte order (the names are disk names).
  public static func names(project: String) -> [String] {
    let dir = NodePath.join(project, directory)
    let found = (Posix.entries(dir) ?? []).filter { entry in
      entry.kind == .directory && check(name: entry.name) == nil
        && Posix.kind(NodePath.join(dir, entry.name, cssFile)) == .file
    }.map(\.name)
    return found.sorted { Array($0.utf8).lexicographicallyPrecedes(Array($1.utf8)) }
  }

  // MARK: the config entry

  /// The name of the own theme the site loads, nil when it loads none (or another kind of theme).
  public static func active(_ config: QuartzConfig) -> String? {
    guard let plugin = config.plugins.first(where: { FontDelivery.enabled($0) && $0.source == .string(pluginSource) }),
          let spec = plugin.object["options"]?["theme"]?.stringValue else { return nil }
    return name(ofEntry: spec)
  }

  /// The entry's `themeFonts` when its theme changes from `previous` to `next` (decided 2026-12-02:
  /// a copy keeps its fonts). A theme QuartzHub writes the fonts into takes Quartz's: `false`. That
  /// `false` belongs to that theme and not to the user, so the next theme that brings fonts, a copy or
  /// one of the list, starts without it. Between those, what is written is the choice made under
  /// Basis and stays. `copies`: the own themes that are copies (`ThemeCopy.origin`).
  public static func themeFonts(_ current: JSONValue?, from previous: String?, to next: String, copies: Set<String>) -> JSONValue? {
    func takesQuartzFonts(_ spec: String) -> Bool { name(ofEntry: spec).map { !copies.contains($0) } ?? false }
    if takesQuartzFonts(next) { return .bool(false) }
    return previous.map(takesQuartzFonts) == true ? nil : current
  }

  /// `config` loading the own theme `name`, with Quartz's fonts unless it is one of `copies`. The
  /// entry of the theme plugin is reused (its mode and Style Settings stay; a release pin and a 2.x
  /// variation belonged to the theme before), or appended on in `both` modes, as the
  /// Community-Themes page does.
  public static func using(_ config: QuartzConfig, name: String, copies: Set<String>) -> QuartzConfig {
    var next = config
    let index = next.plugins.firstIndex { $0.source == .string(pluginSource) }
    var object = index.map { next.plugins[$0].object }
      ?? JSONObject([("source", .string(pluginSource)), ("enabled", .bool(true)),
                     ("options", .object(JSONObject([("mode", .string("both"))])))])
    var options = object["options"]?.objectValue ?? JSONObject()
    options["themeFonts"] = themeFonts(options["themeFonts"], from: options["theme"]?.stringValue, to: entry(name: name), copies: copies)
    options["theme"] = .string(entry(name: name))
    options["version"] = nil
    options["variation"] = nil
    object["options"] = .object(options)
    object["enabled"] = .bool(true)
    if let index { next.plugins[index] = PluginEntry(object: object) } else { next.plugins.append(PluginEntry(object: object)) }
    return next
  }

  // MARK: manifest.json

  /// Obsidian's fields in Obsidian's order; a field the file has beyond them stays.
  public static func manifest(name: String, author: String = "", authorUrl: String? = nil, version: String = "1.0.0") -> JSONObject {
    var object = JSONObject([("name", .string(name)), ("version", .string(version)),
                             ("minAppVersion", .string(minAppVersion)), ("author", .string(author))])
    if let authorUrl, !authorUrl.isEmpty { object["authorUrl"] = .string(authorUrl) }
    return object
  }

  /// The manifest of a theme folder; nil when it is missing or not an object.
  public static func readManifest(folder: String) -> JSONObject? {
    guard let data = try? Posix.read(NodePath.join(folder, manifestFile)) else { return nil }
    return (try? JSJSON.parse(data))?.objectValue
  }

  // MARK: theme.css

  /// The custom properties of a block per scope: on `body` for both modes (as Obsidian declares its
  /// table), on `.theme-light` and `.theme-dark` per mode. Keys are the full names (`--text-normal`).
  public struct Declarations: Equatable, Sendable {
    public var body = JSONObject()
    public var light = JSONObject()
    public var dark = JSONObject()

    public init(body: JSONObject = JSONObject(), light: JSONObject = JSONObject(), dark: JSONObject = JSONObject()) {
      self.body = body
      self.light = light
      self.dark = dark
    }

    public var isEmpty: Bool { body.keys.isEmpty && light.keys.isEmpty && dark.keys.isEmpty }
  }

  static var scopes: [(selector: String, path: WritableKeyPath<Declarations, JSONObject>)] {
    [("body", \.body), (".theme-light", \.light), (".theme-dark", \.dark)]
  }

  /// A block's declarations. A rule under another selector is not QuartzHub's and is not read; the
  /// next write of the block drops it, as a block is QuartzHub's alone.
  public static func declarations(_ css: String, block id: String) -> Declarations {
    var out = Declarations()
    guard let body = ManagedBlocks.body(css, id, marker: marker) else { return out }
    for match in JSText.matches(body, #"([^{}]+)\{([^{}]*)\}"#) {
      let selector = JSText.replaceAll(JS.trim(match.groups[1]!), "[\(JSText.space)]+", with: " ")
      guard let scope = scopes.first(where: { $0.selector == selector }) else { continue }
      for pair in JSText.matches(match.groups[2]!, "(--[A-Za-z0-9_-]+)[\(JSText.space)]*:[\(JSText.space)]*([^;]+);") {
        out[keyPath: scope.path][pair.groups[1]!] = .string(JS.trim(pair.groups[2]!))
      }
    }
    return out
  }

  /// The block's text: one rule per scope that has a value, in the order body, light, dark.
  static func ruleText(_ declarations: Declarations) -> String {
    scopes.compactMap { scope -> String? in
      let values = declarations[keyPath: scope.path]
      guard !values.keys.isEmpty else { return nil }
      let lines = values.keys.map { "  \($0): \(values[$0]?.stringValue ?? "");" }
      return "\(scope.selector) {\n\(lines.joined(separator: "\n"))\n}"
    }.joined(separator: "\n")
  }

  /// `css` with the block rewritten where it stands, appended when new, gone when empty.
  public static func with(_ css: String, block id: String, _ declarations: Declarations) -> String {
    ManagedBlocks.upsert(css, id, ruleText(declarations), marker: marker)
  }

  /// The head of a new `theme.css`. In English, as every comment QuartzHub writes into a project.
  static func header(name: String, start: Start = .empty) -> String {
    let basedOn = start == .basis
      ? "\n   Based on \(basisName) \(basisVersion), MIT License (LICENSE in this folder)."
      : ""
    return """
    /* \(name)
       An Obsidian theme, made with QuartzHub. The site loads it through @quartz-themes/core
       (theme: \(entry(name: name))); Obsidian loads the same folder from .obsidian/themes/.
       QuartzHub rewrites the blocks between its markers. Everything else is yours.\(basedOn) */

    """
  }

  // MARK: QuartzHub Basis

  /// What a new theme starts from (B3, B4).
  public enum Start: Sendable, Equatable {
    /// Obsidian's standard: the header and the two blocks, nothing else.
    case empty
    /// QuartzHub Basis: the typography of the basic template (qc-basic) in Obsidian's names, with
    /// Style Settings for line width, line height and spacing; its rules follow the blocks, its
    /// LICENSE (MIT, decided 2026-12-02) lies beside them.
    case basis
  }

  public static let basisName = "QuartzHub Basis"
  public static let basisVersion = "1.0.0"
  static let basisFolder = "theme-basis"

  /// The rules of QuartzHub Basis (`Resources/theme-basis/basis.css`): its `@settings` and everything
  /// after the blocks. The colors and fonts are the project's, written into the blocks.
  public static func basisRules() throws -> String { try basisResource("basis.css") }

  static let basisSettingsHead = "name: QuartzHub Basis\nid: quartzhub-basis\n"

  /// The rules for a theme of another name: its `@settings` block under that name and an id of its
  /// own. Chosen values are kept under the id, in the entry's `styleSettings` and in the Style
  /// Settings plugin's data in a vault, so two themes with one id shared them.
  static func basisRules(for name: String) throws -> String {
    let rules = try basisRules()
    if name == basisName { return rules }
    guard let head = rules.range(of: basisSettingsHead) else { throw CocoaError(.fileReadCorruptFile) }
    return rules.replacingCharacters(in: head, with: "name: \(JSJSON.compact(.string(name)))\nid: \(basisSettingsId(name))\n")
  }

  /// `quartzhub-basis-` and the name in lower case with `-` for spaces. A name with anything beyond
  /// ASCII letters, digits, space, `-` and `_` gets a piece of its hash, so „Gärten“ and „Görten“ differ.
  static func basisSettingsId(_ name: String) -> String {
    let name = name.precomposedStringWithCanonicalMapping
    let lower = name.lowercased().replacingOccurrences(of: " ", with: "-")
    let slug = JSText.replaceAll(lower, "[^a-z0-9_-]+", with: "-")
    let hash = slug == lower ? "" : "-" + ThemeMigration.sha256(Data(name.utf8)).prefix(6)
    return "quartzhub-basis-" + slug + hash
  }

  /// The MIT license text that goes with every copy of QuartzHub Basis.
  public static func basisLicense() throws -> String { try basisResource(licenseFile) }

  /// A file of the copied folder `Resources/theme-basis` (`url(forResource:…subdirectory:)` did not
  /// find it in SwiftPM's bundle, measured 2026-12-02).
  static func basisResource(_ file: String) throws -> String {
    guard let resources = Bundle.module.resourceURL else { throw CocoaError(.fileNoSuchFile) }
    return try StyleSheets.readText(NodePath.join(Posix.path(resources), basisFolder, file))
  }

  // MARK: Quartz's colors and fonts in Obsidian's names

  /// Where each of Quartz's colors goes: the variables core's bridge reads for it, and next to it
  /// what Obsidian shows with the same color (sidebars, muted text, its accent). `dark` has no
  /// variable of its own in the bridge (core points it at `--text-normal`, like `darkgray`), so it
  /// goes to Obsidian's heading colors, where Quartz used it; only when it differs from `darkgray`.
  public static let colorTargets: [(quartz: String, obsidian: [String])] = [
    ("light", ["--background-primary", "--background-secondary"]),
    ("lightgray", ["--background-modifier-border"]),
    ("gray", ["--text-faint", "--text-muted"]),
    ("darkgray", ["--text-normal"]),
    ("dark", (1...6).map { "--h\($0)-color" }),
    ("secondary", ["--text-accent"]),
    ("tertiary", ["--text-accent-hover"]),
    ("highlight", ["--background-modifier-hover"]),
    ("textHighlight", ["--text-highlight-bg"]),
  ]

  /// Quartz's palettes (`theme.colors.lightMode`/`darkMode`) as an own theme's `colors` block. The
  /// accent also as Obsidian's `--accent-h/s/l`, from which Obsidian derives tags, checkboxes and
  /// buttons (B0.3: without them they stayed Obsidian's purple), computed as Quartz computes them.
  public static func colors(lightMode: JSONObject, darkMode: JSONObject) -> Declarations {
    func mode(_ palette: JSONObject) -> JSONObject {
      var out = JSONObject()
      for target in colorTargets {
        guard let value = palette[target.quartz]?.stringValue, CssVariables.isWritable(value), !JS.trim(value).isEmpty else { continue }
        if target.quartz == "dark", value == palette["darkgray"]?.stringValue { continue }
        for name in target.obsidian { out[name] = .string(value) }
      }
      if let accent = palette["secondary"]?.stringValue, JSText.test(accent, #"\A#?[a-fA-F0-9]{6}\z"#) {
        let hsl = CssVariables.hexToHsl(accent)
        out["--accent-h"] = .string(JSJSON.numberToString(hsl.h))
        out["--accent-s"] = .string("\(JSJSON.numberToString(hsl.s))%")
        out["--accent-l"] = .string("\(JSJSON.numberToString(hsl.l))%")
      }
      return out
    }
    return Declarations(light: mode(lightMode), dark: mode(darkMode))
  }

  /// Quartz's typography as an own theme's `fonts` block, for Obsidian: Obsidian's theme font
  /// variables, the header font on the headings when it differs from the body's. A family with a
  /// quote or backslash is left out rather than escaped.
  public static func fonts(typography: JSONObject) -> Declarations {
    func quoted(_ key: String) -> String? {
      let family = JS.trim(FontDelivery.familyOf(typography[key]))
      guard !family.isEmpty, !family.contains(where: { "\"\\;{}".contains($0) }) else { return nil }
      return "\"\(family)\""
    }
    var body = JSONObject()
    if let text = quoted("body") {
      body["--font-text-theme"] = .string(text)
      body["--font-interface-theme"] = .string(text)
    }
    if let code = quoted("code") { body["--font-monospace-theme"] = .string(code) }
    if let header = quoted("header"), header != quoted("body") {
      for level in 1...6 { body["--h\(level)-font"] = .string(header) }
      body["--inline-title-font"] = .string(header)
    }
    return Declarations(body: body)
  }

  // MARK: on disk

  public enum CreateError: Error, Equatable, Sendable {
    case name(NameProblem)
    /// A folder of that name is already there.
    case exists
  }

  /// A new theme folder: `manifest.json`, and `theme.css` with the header, the fonts and the colors,
  /// from `start` on (QuartzHub Basis adds its rules after the blocks and its `LICENSE`). Fails when the
  /// folder exists; nothing is overwritten.
  public static func create(project: String, name: String, author: String = "", colors: Declarations = Declarations(),
                            fonts: Declarations = Declarations(), start: Start = .empty) async throws {
    if let problem = check(name: name) { throw CreateError.name(problem) }
    let rules = start == .basis ? try basisRules(for: name) : nil
    let license = start == .basis ? try basisLicense() : nil
    try await ProjectLock.styles.run(project) {
      let folder = folder(project: project, name: name)
      if Posix.kind(folder) != nil { throw CreateError.exists }
      try Posix.mkdirs(folder)
      var css = header(name: name, start: start)
      css = with(css, block: "fonts", fonts)
      css = with(css, block: "colors", colors)
      if let rules { css += "\n" + rules }
      try JSONStore.write(.object(manifest(name: name, author: author)), to: NodePath.join(folder, manifestFile))
      if let license { try StyleSheets.writeText(license, to: NodePath.join(folder, licenseFile)) }
      try StyleSheets.writeText(css, to: NodePath.join(folder, cssFile))
    }
  }

  /// The two blocks as the config says them: Quartz's palettes and typography (`theme.colors`,
  /// `theme.typography`), what a new theme starts with and what an active one follows (B4).
  public static func blocks(from config: QuartzConfig) -> (colors: Declarations, fonts: Declarations) {
    let palettes = config.theme["colors"]?.objectValue ?? JSONObject()
    let colors = colors(lightMode: palettes["lightMode"]?.objectValue ?? JSONObject(),
                        darkMode: palettes["darkMode"]?.objectValue ?? JSONObject())
    return (colors, fonts(typography: config.theme["typography"]?.objectValue ?? JSONObject()))
  }

  // MARK: Variables (B4c)

  /// The custom properties Obsidian's app.css declares (from core's `OBSIDIAN_APP`,
  /// `scripts/theme-bridge-golden.mjs`), with their `--`. Empty when the resource is missing.
  public static let obsidianVariables: Set<String> = {
    guard let resources = Bundle.module.resourceURL,
          let data = try? Posix.read(NodePath.join(Posix.path(resources), "obsidian-variables.json")),
          let list = (try? JSJSON.parse(data))?.objectValue?["variables"]?.arrayValue else { return [] }
    return Set(list.compactMap(\.stringValue))
  }()

  /// The block Stile ▸ Variablen writes into an own theme.
  public static let variablesBlock = "variables"

  /// Whether a variable the page sets belongs in the own theme rather than the site's layer: one of
  /// Obsidian's or one the theme declares itself (its Style Settings' `--qh-…`). Quartz's names
  /// (`--secondary`), plugin and template variables stay in `_quartzcontrol.scss`. `key` without `--`.
  public static func takesVariable(_ key: String, themeCss: String) -> Bool {
    let name = "--" + key
    if obsidianVariables.contains(name) { return true }
    let bare = JSText.replaceAll(themeCss, #"/\*[\s\S]*?\*/"#, template: " ")
    return JSText.test(bare, "(?<![\\w-])" + NSRegularExpression.escapedPattern(for: name) + "[" + JSText.space + "]*:")
  }

  /// Overrides as the theme says them. Always per mode, `.theme-light` and `.theme-dark` (core makes
  /// both a rule on `body` of class weight, so they beat Obsidian's own `body` and come after its
  /// `.theme-light`); a light-only value only in `.theme-light`.
  public static func variableDeclarations(_ overrides: [VariableOverride]) -> Declarations {
    var out = Declarations()
    for override in overrides {
      let light = JS.trim(override.light), dark = JS.trim(override.dark ?? "")
      let name = "--" + override.key
      if !light.isEmpty { out.light[name] = .string(light) }
      if override.lightOnly && dark.isEmpty { continue }
      let darkValue = dark.isEmpty ? light : dark
      if !darkValue.isEmpty { out.dark[name] = .string(darkValue) }
    }
    return out
  }

  /// The theme's variables block back as the page's overrides: the same value in both modes is one
  /// value, a light value alone is light only. A value on `body` counts for both modes.
  public static func variableOverrides(_ css: String) -> [VariableOverride] {
    let block = declarations(css, block: variablesBlock)
    var keys: [String] = []
    for key in block.body.keys + block.light.keys + block.dark.keys where !keys.contains(key) { keys.append(key) }
    return keys.compactMap { name in
      guard name.hasPrefix("--") else { return nil }
      let key = String(name.dropFirst(2))
      let both = block.body[name]?.stringValue
      let light = block.light[name]?.stringValue ?? both
      let dark = block.dark[name]?.stringValue ?? both
      switch (light, dark) {
      case let (l?, d?): return VariableOverride(key: key, light: l, dark: l == d ? nil : d)
      case let (l?, nil): return VariableOverride(key: key, light: l, lightOnly: true)
      case let (nil, d?): return VariableOverride(key: key, light: "", dark: d)
      default: return nil
      }
    }
  }

  /// The own theme follows the config (B4: the config stays the source of colors and fonts): each
  /// block the file already has is rewritten from `config`. A block the file lacks is not added (a
  /// copied theme keeps its own colors), one the config has nothing for is left as it is, and a
  /// file whose blocks already say it is not touched. Answers the ids it rewrote.
  @discardableResult
  public static func follow(project: String, name: String, config: QuartzConfig) async throws -> [String] {
    let wanted = blocks(from: config)
    return try await ProjectLock.styles.run(project) {
      let path = NodePath.join(folder(project: project, name: name), cssFile)
      let css = try StyleSheets.readText(path)
      var next = css
      var written: [String] = []
      for (id, declarations) in [("fonts", wanted.fonts), ("colors", wanted.colors)] {
        guard !declarations.isEmpty, ManagedBlocks.body(next, id, marker: marker) != nil,
              declarations != Self.declarations(next, block: id) else { continue }
        next = with(next, block: id, declarations)
        written.append(id)
      }
      if !written.isEmpty { try StyleSheets.writeText(next, to: path) }
      return written
    }
  }

  /// The first line of the folder's `LICENSE` (`MIT License`, `GNU GENERAL PUBLIC LICENSE`), trimmed;
  /// nil without the file or with nothing in it.
  public static func licenseTitle(project: String, name: String) -> String? {
    guard let text = try? StyleSheets.readText(NodePath.join(folder(project: project, name: name), licenseFile)) else { return nil }
    return JSText.split(text, "\n").lazy.map { JS.trim($0) }.first { !$0.isEmpty }
  }

  /// Removes an own theme's folder, after a snapshot of the project (`styleChange`, the theme's
  /// name): the folder may hold the user's own rules. A snapshot that fails stops it before anything
  /// is removed. Whether the config still loads it is the caller's question.
  public static func delete(project: String, name: String, snapshot: SnapshotStore.Take) async throws {
    if let problem = check(name: name) { throw CreateError.name(problem) }
    _ = try await snapshot(project, "styleChange", name)
    try await ProjectLock.styles.run(project) {
      let folder = folder(project: project, name: name)
      if Posix.kind(folder) == .directory { try FileManager.default.removeItem(atPath: folder) }
    }
  }

  public static func readCss(project: String, name: String) throws -> String {
    try StyleSheets.readText(NodePath.join(folder(project: project, name: name), cssFile))
  }

  /// Rewrites one block of the theme's `theme.css`, read fresh under the lock so a change the user
  /// made outside the block meanwhile stays.
  public static func write(project: String, name: String, block id: String, _ declarations: Declarations) async throws {
    try await ProjectLock.styles.run(project) {
      let path = NodePath.join(folder(project: project, name: name), cssFile)
      let css = try StyleSheets.readText(path)
      try StyleSheets.writeText(with(css, block: id, declarations), to: path)
    }
  }
}
