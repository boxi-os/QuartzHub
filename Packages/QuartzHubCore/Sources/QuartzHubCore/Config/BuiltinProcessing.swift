import Foundation

/// What a project's Quartz can do, read from the project itself rather than from a version number:
/// a checkout of the v5 branch between two releases carries the new code under the old
/// `package.json` version. Quartz 5.1 brought all four together.
public struct QuartzFeatures: Equatable, Sendable {
  /// `version` of the project's package.json (`5.1.0`), nil when unreadable.
  public var version: String?
  /// `quartz/plugins/builtins/index.ts`: frontmatter, links, drafts and the content index are part
  /// of Quartz, configured under `configuration.<key>` (`BuiltinProcessing`).
  public var builtins: Bool
  /// `configuration.prefetch` and `configuration.publishAssets`, declared in `quartz/cfg.ts`.
  public var prefetch: Bool
  public var publishAssets: Bool
  /// `layout.sidebars` (`fit`/`scroll`/`static`), declared in `quartz/cfg.ts`.
  public var sidebars: Bool
  /// PostHog's `apiHost`, `uiHost` and `personProfiles` and umami's `script`, declared in `quartz/cfg.ts`.
  public var analytics51: Bool
  /// `quartz/plugins/builtins/fonts.ts` (Quartz 5.2): font loading is built in as
  /// `configuration.fonts` and absorbs the quartz-fonts plugin.
  public var fontsBuiltin: Bool
  /// The built-in loads the interface and per-heading fonts like the others (Quartz 5.2.1): its
  /// `FontRole` declares `"interface"`. 5.2.0 set their variables and loaded none of them.
  public var fontsLoadsAll: Bool
  /// Quartz 5.4.2: the Fonts built-in loads every font, Quartz's own `<Head>` and
  /// `componentResources` none while it is on, and its unset `fontOrigin` follows `theme` (`fontOriginOf`
  /// declared in fonts.ts; #2741).
  public var fontsFollowTheme: Bool = false
  /// Quartz 5.5: `quartz sync` sets `content/` aside during the pull only when it is a link (a vault); a real
  /// folder stays, so a dev server beside it sees no notes vanish. Read from `quartz/cli/handlers.js`, which
  /// declares `isSymlink` and asks it for the content folder (`Sync.movesContent`).
  public var syncKeepsContent: Bool = false
  /// The installed `@quartz-themes/core` declares `resolveTheme` (3.x, pinned by Quartz 5.2.1): a
  /// theme is a name, a repo, an address or a file, loaded at build time (`ThemeFetch`). Read from
  /// `node_modules`, so it says what the next build runs, not what package.json asks for.
  public var themesCore3: Bool
  /// What the project's Quartz says about its built-ins and conditions (helper `quartz-facts`),
  /// asked by the pages that show them; nil: QuartzHub's constants. Not part of `read`, which
  /// stays synchronous and without a process.
  public var facts: QuartzFacts?

  public init(version: String? = nil, builtins: Bool = false, prefetch: Bool = false, publishAssets: Bool = false, sidebars: Bool = false,
              analytics51: Bool = false, fontsBuiltin: Bool = false, fontsLoadsAll: Bool = false, themesCore3: Bool = false) {
    self.version = version
    self.builtins = builtins
    self.prefetch = prefetch
    self.publishAssets = publishAssets
    self.sidebars = sidebars
    self.analytics51 = analytics51
    self.fontsBuiltin = fontsBuiltin
    self.fontsLoadsAll = fontsLoadsAll
    self.themesCore3 = themesCore3
  }

  /// Everything a 5.1 project has, for tests and previews.
  public static let quartz51 = QuartzFeatures(version: "5.1.0", builtins: true, prefetch: true, publishAssets: true, sidebars: true,
                                              analytics51: true)
  /// Everything a 5.2.0 project has.
  public static let quartz52 = QuartzFeatures(version: "5.2.0", builtins: true, prefetch: true, publishAssets: true, sidebars: true,
                                              analytics51: true, fontsBuiltin: true)
  /// Everything a 5.2.1 project has, its packages installed.
  public static let quartz521 = QuartzFeatures(version: "5.2.1", builtins: true, prefetch: true, publishAssets: true, sidebars: true,
                                               analytics51: true, fontsBuiltin: true, fontsLoadsAll: true, themesCore3: true)

  public static func read(project: String) -> QuartzFeatures {
    var features = QuartzFeatures()
    if case .ok(let package) = JSONStore.peek(NodePath.join(project, "package.json")) {
      features.version = package["version"]?.stringValue
    }
    features.builtins = Posix.exists(NodePath.join(project, "quartz", "plugins", "builtins", "index.ts"))
    let fonts = NodePath.join(project, "quartz", "plugins", "builtins", "fonts.ts")
    features.fontsBuiltin = Posix.exists(fonts)
    // The declaration: `type FontRole = "title" | … | "interface"`.
    if features.fontsBuiltin, let data = try? Posix.read(fonts), data.count < 1_000_000 {
      let text = String(decoding: data, as: UTF8.self)
      features.fontsLoadsAll = JSText.split(text, "\n").contains { $0.hasPrefix("type FontRole =") && $0.contains("\"interface\"") }
      features.fontsFollowTheme = text.contains("export function fontOriginOf(")
    }
    // core's own declaration file, the one its package.json names under `types` since 3.0.
    let themesTypes = NodePath.join(project, "node_modules", "@quartz-themes", "core", "dist", "index.d.ts")
    if let data = try? Posix.read(themesTypes), data.count < 1_000_000 {
      features.themesCore3 = JSText.split(String(decoding: data, as: UTF8.self), "\n").contains { $0.hasPrefix("declare function resolveTheme(") }
    }
    // `const setAside = await isSymlink(contentFolder)` in handleSync; before 5.5 it stashed the folder whatever it was.
    if let data = try? Posix.read(NodePath.join(project, "quartz", "cli", "handlers.js")), data.count < 1_000_000 {
      features.syncKeepsContent = String(decoding: data, as: UTF8.self).contains("await isSymlink(contentFolder)")
    }
    // The declarations, not the comments around them: `prefetch?: "viewport" | …`.
    if let data = try? Posix.read(NodePath.join(project, "quartz", "cfg.ts")), data.count < 1_000_000 {
      let text = String(decoding: data, as: UTF8.self)
      features.prefetch = text.contains("prefetch?:")
      features.publishAssets = text.contains("publishAssets?:")
      features.sidebars = text.contains("sidebars?:")
      features.analytics51 = text.contains("apiHost?:")
    }
    return features
  }
}

/// Quartz's built-in processing (`quartz/plugins/builtins/index.ts`, `planBuiltins`): which of
/// the built-ins run, with which options and order, and which plugin entries they absorb.
///
/// | built-in      | configuration key            | formerly                        | since |
/// |---------------|------------------------------|---------------------------------|-------|
/// | frontmatter   | `configuration.frontmatter`  | parsing half of note-properties | 5.1   |
/// | links         | `configuration.links`        | crawl-links                     | 5.1   |
/// | drafts        | `configuration.drafts`       | remove-draft                    | 5.1   |
/// | contentIndex  | `configuration.contentIndex` | content-index                   | 5.1   |
/// | fonts         | `configuration.fonts`        | quartz-fonts                    | 5.2   |
///
/// Which there are depends on the project's Quartz (`QuartzFeatures`): on a 5.1 project the
/// quartz-fonts entry is a plugin like any other. Ported from 5.1.0 and 5.2.0 and tested against
/// their `builtins.test.ts` cases (BuiltinProcessingTests).
/// Deviations: a plugin's short name is the name QuartzHub derives from its source
/// (`PluginEntry.name`), not the manifest's `name`, which Quartz prefers; the two differ only for
/// a plugin whose package calls itself something else. The notices Quartz prints are not built:
/// QuartzHub says the same in its own words.
public enum BuiltinProcessing {
  public enum Builtin: String, CaseIterable, Sendable {
    case frontmatter, links, drafts, contentIndex, fonts

    public var configKey: String { rawValue }

    /// The built-ins of a project's Quartz.
    public static func available(_ features: QuartzFeatures) -> [Builtin] {
      features.fontsBuiltin ? allCases : allCases.filter { $0 != .fonts }
    }

    /// Position among plugins of the same category (the scale of a plugin's `order`).
    public var defaultOrder: Double {
      switch self {
      case .frontmatter: 0
      case .links, .fonts: 60
      case .drafts, .contentIndex: 50
      }
    }

    public var defaults: JSONObject {
      switch self {
      case .frontmatter: JSONObject([("delimiters", .string("---")), ("language", .string("yaml"))])
      case .links:
        JSONObject([("markdownLinkResolution", .string("shortest")), ("prettyLinks", .bool(true)), ("openLinksInNewTab", .bool(false)),
                    ("lazyLoad", .bool(false)), ("externalLinkIcon", .bool(true)), ("disableBrokenWikilinks", .bool(false))])
      case .drafts: JSONObject([("publish", .bool(false))])
      // `fontsDefaults` without the keys that are `undefined` there (title … h6).
      case .fonts: JSONObject([("useThemeFonts", .bool(true)), ("fontOrigin", .string("googleFonts"))])
      case .contentIndex:
        JSONObject([("enableSiteMap", .bool(true)), ("enableRSS", .bool(true)), ("rssLimit", .number(10)), ("rssFullHtml", .bool(false)),
                    ("rssSlug", .string("index")), ("includeEmptyFiles", .bool(true))])
      }
    }

    /// The official plugins whose entries it absorbs (short names).
    public var absorbs: [String] {
      switch self {
      case .frontmatter: []
      case .links: ["crawl-links"]
      case .drafts: ["remove-draft"]
      case .contentIndex: ["content-index"]
      case .fonts: ["quartz-fonts", "fonts"]
      }
    }

    /// Defaults of the absorbed plugin that differ from the built-in's: crawl-links resolved
    /// "absolute", the built-in "shortest".
    var absorbedDefaults: JSONObject {
      self == .links ? JSONObject([("markdownLinkResolution", .string("absolute"))]) : JSONObject()
    }

    /// A plugin providing any of these replaces it (`replacedBy`).
    var replacedBy: [String: [String]] {
      switch self {
      case .frontmatter: ["data": ["frontmatter"]]
      case .links: ["data": ["links"]]
      case .drafts: [:]
      case .contentIndex: ["files": ["static/contentIndex.json"]]
      case .fonts: ["files": ["static/fonts/quartz-fonts.css"]]
      }
    }
  }

  public enum Note: Equatable, Sendable {
    /// `configuration.<key>.enabled: false` (or `<key>: false`).
    case disabledInConfiguration
    /// The absorbed plugin's entry is there and off, and the configuration does not say.
    case disabledByEntry(plugin: String)
    /// An enabled plugin provides the same thing.
    case replacedBy(plugin: String)
  }

  public struct Planned: Equatable, Sendable {
    public var builtin: Builtin
    public var enabled: Bool
    public var options: JSONObject
    public var order: JSONValue
    public var note: Note?
    /// Index into `plugins` of the entry whose settings it took (the enabled one, else the first).
    public var absorbed: Int?
  }

  public struct Plan: Equatable, Sendable {
    public var builtins: [Planned]
    /// Indices into `plugins` of the entries Quartz handles itself: not installed, not loaded.
    public var absorbedEntries: Set<Int>

    /// A built-in every Quartz with built-ins has (not `fonts`, which is 5.2's).
    public subscript(builtin: Builtin) -> Planned { builtins.first { $0.builtin == builtin }! }

    /// A built-in the project's Quartz may not have.
    public func planned(_ builtin: Builtin) -> Planned? { builtins.first { $0.builtin == builtin } }

    /// Whether `draft: true` keeps a page off the site.
    public var removesDrafts: Bool {
      let drafts = self[.drafts]
      return drafts.enabled && drafts.options["publish"] != .bool(true)
    }
  }

  /// Short name of an official `quartz-community` plugin source, nil for anything else.
  public static func officialPluginName(_ source: JSONValue?) -> String? {
    switch source {
    case .object(let object)?: return officialPluginName(object["repo"])
    case .string(let source)?:
      if let match = source.wholeMatch(of: npmOfficial) { return String(match.output.1) }
      if let match = source.wholeMatch(of: githubOfficial) { return String(match.output.1) }
      return nil
    default: return nil
    }
  }

  nonisolated(unsafe) private static let npmOfficial = #/@quartz-community\/([a-z0-9-]+)(?:@.*)?/#.matchingSemantics(.unicodeScalar)
  nonisolated(unsafe) private static let githubOfficial =
    #/(?:github:|git\+https:\/\/github\.com\/|https:\/\/github\.com\/)quartz-community\/([a-z0-9-]+?)(?:\.git)?(?:#.*)?/#.matchingSemantics(.unicodeScalar)

  /// The built-in that absorbs this entry, if its plugin now lives in the project's Quartz.
  public static func absorbing(_ entry: PluginEntry, features: QuartzFeatures = .quartz51) -> Builtin? {
    guard features.builtins, let name = officialPluginName(entry.source) else { return nil }
    return Builtin.available(features).first { absorbs($0, features).contains(name) }
  }

  /// What the project's Quartz says the built-in absorbs (`QuartzFacts`, `builtins/index.ts`), else
  /// QuartzHub's list; `qh-check quartz-facts` says when the list is behind Quartz.
  static func absorbs(_ builtin: Builtin, _ features: QuartzFeatures) -> [String] {
    features.facts?.builtin(builtin)?.absorbs ?? builtin.absorbs
  }

  /// The built-in that does the job of a marketplace repository (`quartz-community/quartz-fonts`)
  /// in the project's Quartz; nil for anything else and for a Quartz without built-ins.
  public static func absorbing(repository fullName: String, features: QuartzFeatures) -> Builtin? {
    let prefix = "quartz-community/"
    guard features.builtins, fullName.lowercased().hasPrefix(prefix) else { return nil }
    let name = String(fullName.lowercased().dropFirst(prefix.count))
    return Builtin.available(features).first { absorbs($0, features).contains(name) }
  }

  /// The entries `quartz plugin doctor --fix` would change (`findBuiltinMigrations`): every entry of
  /// an absorbed plugin, on or off, and note-properties while its options name `delimiters` or
  /// `language`. Indices into `plugins`.
  public static func pendingMigrations(_ plugins: [PluginEntry], features: QuartzFeatures = .quartz51) -> [Int] {
    plugins.indices.filter { index in
      let entry = plugins[index]
      if absorbing(entry, features: features) != nil { return true }
      guard officialPluginName(entry.source) == "note-properties", let options = entry.object["options"]?.objectValue else { return false }
      return options["delimiters"] != nil || options["language"] != nil
    }
  }

  /// GitHubFlavoredMarkdown has to run before ObsidianFlavoredMarkdown since Quartz 5.1 ("as the
  /// default config does and 5.1 requires", CHANGELOG 5.1.0, 7236249); 5.0's templates and
  /// QuartzControl's basic template had them the other way round (30 and 40), and neither the core
  /// update nor `plugin doctor` changes or reports that. The indices of the two enabled entries
  /// when they are in the wrong order, by their `order` or, without one, the plugins' own
  /// defaults (30 and 40).
  public static func markdownOrderProblem(_ plugins: [PluginEntry]) -> (gfm: Int, ofm: Int)? {
    func index(_ name: String) -> Int? { plugins.indices.first { plugins[$0].enabled && officialPluginName(plugins[$0].source) == name } }
    guard let gfm = index("github-flavored-markdown"), let ofm = index("obsidian-flavored-markdown") else { return nil }
    let order = { (index: Int, fallback: Double) in plugins[index].object["order"]?.numberValue ?? fallback }
    return order(gfm, 30) >= order(ofm, 40) ? (gfm, ofm) : nil
  }

  /// The two `order` values after the fix: the pair swapped where both had one, else 30 and 40.
  public static func fixedMarkdownOrder(_ plugins: [PluginEntry], gfm: Int, ofm: Int) -> (gfm: Double, ofm: Double) {
    if let a = plugins[gfm].object["order"]?.numberValue, let b = plugins[ofm].object["order"]?.numberValue, a != b { return (b, a) }
    return (30, 40)
  }

  /// `planBuiltins`. `providesOf` gives an enabled entry's `quartz.capabilities.provides`
  /// (`providedCapabilities`); nil when it declares none.
  public static func plan(configuration: JSONObject, plugins: [PluginEntry], features: QuartzFeatures = .quartz51,
                          providesOf: (PluginEntry) -> [String: [String]]? = { _ in nil }) -> Plan {
    var absorbedEntries = Set<Int>()
    var planned: [Planned] = []
    let shortName = { (entry: PluginEntry) in officialPluginName(entry.source) ?? entry.name }

    for builtin in Builtin.available(features) {
      var configured = JSONObject()
      switch configuration[builtin.configKey] {
      case .bool(let flag)?: configured["enabled"] = .bool(flag)
      case .object(let object)?: configured = object
      default: break
      }
      let explicitEnabled = configured["enabled"]
      let configuredOrder = configured["order"]
      configured["enabled"] = nil
      configured["order"] = nil

      // Quartz's own defaults and order where the project says them (QuartzFacts), else QuartzHub's.
      let facts = features.facts ?? QuartzFacts()
      var options = facts.defaults(builtin)
      // Quartz 5.4.2 leaves the built-in's origin unset, to follow `theme` (`fontOriginOf`).
      if builtin == .fonts && features.fontsFollowTheme { options["fontOrigin"] = nil }
      var order = JSONValue.number(facts.order(builtin))
      var enabled = explicitEnabled != .bool(false)
      var note: Note? = explicitEnabled == .bool(false) ? .disabledInConfiguration : nil
      var absorbed: Int?

      // 1. The entry of the official plugin it replaces.
      let legacy = plugins.indices.filter { absorbing(plugins[$0], features: features) == builtin }
      absorbedEntries.formUnion(legacy)
      if let index = legacy.first(where: { plugins[$0].enabled }) ?? legacy.first {
        absorbed = index
        let entry = plugins[index]
        if entry.enabled {
          merge(&options, facts.absorbedDefaults(builtin))
          if let own = entry.object["options"]?.objectValue { merge(&options, own) }
          // `legacyEntry.order !== undefined`: a written `order: null` counts, as in Quartz
          // (Review 2026-11-11 (2), nebenbei 6).
          if let own = entry.object["order"] { order = own }
        } else if explicitEnabled == nil {
          enabled = false
          note = .disabledByEntry(plugin: shortName(entry))
        }
      }

      // 2. Options a still-supported plugin donates: note-properties' delimiters and language.
      if builtin == .frontmatter, let donor = plugins.first(where: { $0.enabled && shortName($0) == "note-properties" }) {
        for key in ["delimiters", "language"] {
          if let value = donor.object["options"]?.objectValue?[key], configured[key] == nil { options[key] = value }
        }
      }

      merge(&options, configured)
      if case .number? = configuredOrder { order = configuredOrder! }

      // 3. Yield to an enabled plugin that provides the same thing, unless forced on.
      if enabled, explicitEnabled != .bool(true),
         let provider = plugins.indices.first(where: { index in
           plugins[index].enabled && !absorbedEntries.contains(index) && !legacy.contains(index)
             && overlaps(builtin.replacedBy, providesOf(plugins[index]))
         }) {
        enabled = false
        note = .replacedBy(plugin: plugins[provider].name)
      }

      planned.append(Planned(builtin: builtin, enabled: enabled, options: options, order: order, note: note, absorbed: absorbed))
    }
    return Plan(builtins: planned, absorbedEntries: absorbedEntries)
  }

  /// `{ ...a, ...b }`: b's keys win, a's order stays, new keys go to the end.
  static func merge(_ into: inout JSONObject, _ other: JSONObject) {
    for key in other.keys { into[key] = other[key] }
  }

  static func overlaps(_ wanted: [String: [String]], _ provided: [String: [String]]?) -> Bool {
    guard let provided else { return false }
    let strip = { (name: String) in String(name.drop { $0 == "/" }) }
    for (kind, names) in wanted {
      let other = Set((provided[kind] ?? []).map(strip))
      if names.contains(where: { other.contains(strip($0)) }) { return true }
    }
    return false
  }

  /// `quartz.capabilities.provides` of a plugin's package.json, as `parseCapabilities` keeps it:
  /// string entries of the known kinds.
  public static func providedCapabilities(project: String, entry: PluginEntry, directories: PluginDirectories? = nil) -> [String: [String]]? {
    guard let source = PluginSource(entry.source), let dir = PluginSchemaReader.packageDirectory(project: project, source: source, directories: directories),
          case .ok(let package) = JSONStore.peek(NodePath.join(dir, "package.json")),
          case .object(let provides)? = package["quartz"]?["capabilities"]?["provides"] else { return nil }
    var out: [String: [String]] = [:]
    for kind in provides.keys where ["data", "dom", "globals", "events", "files", "cssVars"].contains(kind) {
      if case .array(let list)? = provides[kind] { out[kind] = list.compactMap(\.stringValue) }
    }
    return out
  }
}
