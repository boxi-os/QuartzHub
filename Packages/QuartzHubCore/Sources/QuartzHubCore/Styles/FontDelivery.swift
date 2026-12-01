import Foundation

/// Where a site's webfonts come from, and the two switches the Basis tab of the Styles page has
/// for it: a port of `src/routes/Styles/fontDelivery.ts`, with `primaryFamily` and
/// `summarizeFaces` of `fontSpec.ts`, `fontBuildState` of `previewFonts.ts` and the ready-made
/// stylesheets of `cssFixes.ts`. Measured against QuartzControl's code
/// (`scripts/font-delivery-golden.mjs`).
///
/// Three things can load a webfont, and QuartzControl's comment says which and how it was
/// measured: Quartz's own `theme.fontOrigin`/`cdnCaching`, the plugin
/// `@quartz-community/quartz-fonts` with its own `fontOrigin` (default Google), and a community
/// theme's own `@font-face` rules on unpkg (off only with `themeFonts: false`). core 3 moves a
/// theme's embedded fonts into the site (`static/plugins/quartz-themes/fonts/`, measured on the demo
/// with Catppuccin, decisions/phase-5-gleichstand.md, „Schriften und Variablen aus dem Build“): the
/// theme's loader is `local` there, nothing is fetched from elsewhere.
///
/// Quartz 5.2 builds the plugin in (`configuration.fonts`, `BuiltinProcessing`): a fourth loader,
/// on by default with Google as its origin, which does not read `theme.fontOrigin` (measured on
/// gui-test, 2026-11-22: with `theme.fontOrigin: local` and no entry, 148 pages linked Google). So
/// wherever QuartzHub says "local", it writes `configuration.fonts.fontOrigin: local` as well, on a
/// 5.1 project too: 5.1 does not read the key, and the project is right once its core is updated.
/// Quartz 5.4.2 makes the built-in the only one of Quartz's loaders while it is on, its unset origin
/// following `theme` (`builtinOrigin`, `QuartzFeatures.fontsFollowTheme`); the written `local` stays
/// right there too.
///
/// "Served locally" means since QuartzControl 1.0.1: the app fetched the Google fonts into the
/// project, and the config says `fontOrigin: local`. On the page the draft keeps the older spelling
/// (`googleFonts` with `cdnCaching: false`), because that is what the switch and the font fields
/// mean; `present` and `persist` translate on the way in and out.
public enum FontDelivery {
  public static let fontsPluginSource = "@quartz-community/quartz-fonts"
  public static let themePluginPrefix = "@quartz-themes/"

  public struct Loader: Equatable, Sendable, Hashable {
    /// `core`, `plugin`, `builtin` (Quartz 5.2's `configuration.fonts`) or `theme`.
    public var via: String
    /// `google`, `selfHosted`, `cdn` (a core 2 theme, unpkg) or `local` (a core 3 theme, files of the site).
    public var mode: String
  }

  public static func enabled(_ plugin: PluginEntry) -> Bool { JS.truthy(plugin.object["enabled"]) }

  public static func isThemePlugin(_ plugin: PluginEntry) -> Bool {
    if case .string(let source)? = plugin.source { return JSText.startsWith(source, themePluginPrefix) }
    return false
  }

  /// The Fonts plugin's entry, while it is a plugin: on Quartz 5.2 the built-in takes it over.
  static func fontsPluginIndex(_ config: QuartzConfig, _ features: QuartzFeatures = .quartz51) -> Int? {
    guard !features.fontsBuiltin else { return nil }
    return config.plugins.firstIndex { enabled($0) && $0.source == .string(fontsPluginSource) }
  }

  /// Quartz 5.2's font loading as the build will run it, its plugin entry included; nil without it.
  public static func fontsBuiltin(_ config: QuartzConfig, _ features: QuartzFeatures) -> BuiltinProcessing.Planned? {
    guard features.builtins, features.fontsBuiltin else { return nil }
    return BuiltinProcessing.plan(configuration: config.configuration, plugins: config.plugins, features: features).planned(.fonts)
  }

  /// The theme plugin, while it emits its font rules.
  static func themeFontsIndex(_ config: QuartzConfig) -> Int? {
    config.plugins.firstIndex { enabled($0) && isThemePlugin($0) && $0.object["options"]?["themeFonts"] != .bool(false) }
  }

  /// Where the built-in loads fonts from. Quartz 5.4.2's `fontOriginOf` (builtins/fonts.ts), copied
  /// because the Basis tab asks it on every change of the draft; `qh-check quartz-facts` compares the
  /// copy with the project's own function (`QuartzCall.fontOrigins`). Before 5.4.2 the built-in
  /// read only its own option, Google by default.
  public static func builtinOrigin(options: JSONObject, theme: JSONObject, features: QuartzFeatures) -> String {
    if case .string(let own)? = options["fontOrigin"], !own.isEmpty { return own }
    guard features.fontsFollowTheme else { return "googleFonts" }
    if theme["fontOrigin"] == .string("local") { return "local" }
    if theme["cdnCaching"] == .bool(false) { return "selfHosted" }
    return "googleFonts"
  }

  /// Whether Quartz 5.4.2's built-in is the one loader of Quartz's own: then `<Head>` links nothing
  /// and `componentResources` downloads nothing.
  static func builtinLoadsAlone(_ config: QuartzConfig, _ features: QuartzFeatures) -> Bool {
    features.fontsFollowTheme && fontsBuiltin(config, features)?.enabled == true
  }

  /// Everything that will fetch a webfont for this site. Empty: nothing does.
  public static func loaders(_ config: QuartzConfig, _ features: QuartzFeatures = .quartz51) -> [Loader] {
    var loaders: [Loader] = []
    let coreOrigin = config.theme["fontOrigin"]?.stringValue ?? "googleFonts"
    if coreOrigin == "googleFonts" && !builtinLoadsAlone(config, features) {
      loaders.append(Loader(via: "core", mode: config.theme["cdnCaching"] == .bool(false) ? "selfHosted" : "google"))
    }
    if let index = fontsPluginIndex(config, features) {
      let origin = config.plugins[index].object["options"]?["fontOrigin"]
      loaders.append(Loader(via: "plugin", mode: origin == .string("selfHosted") ? "selfHosted" : "google"))
    }
    // `local` loads nothing: the variables only.
    if let builtin = fontsBuiltin(config, features), builtin.enabled {
      switch builtinOrigin(options: builtin.options, theme: config.theme, features: features) {
      case "googleFonts": loaders.append(Loader(via: "builtin", mode: "google"))
      case "selfHosted": loaders.append(Loader(via: "builtin", mode: "selfHosted"))
      default: break
      }
    }
    if themeFontsIndex(config) != nil { loaders.append(Loader(via: "theme", mode: features.themesCore3 ? "local" : "cdn")) }
    return loaders
  }

  public static func themeFontsEnabled(_ config: QuartzConfig) -> Bool { themeFontsIndex(config) != nil }

  /// Whether a theme plugin is on at all.
  public static func hasTheme(_ config: QuartzConfig) -> Bool { config.plugins.contains { enabled($0) && isThemePlugin($0) } }

  /// The theme's own fonts on or off. Not part of the self-hosting switch: there is no option to
  /// serve them locally, so turning them off changes how the site looks.
  public static func withThemeFonts(_ config: QuartzConfig, _ on: Bool) -> QuartzConfig {
    guard let index = config.plugins.firstIndex(where: { enabled($0) && isThemePlugin($0) }) else { return config }
    var next = config
    var options = next.plugins[index].object["options"]?.objectValue ?? JSONObject()
    options["themeFonts"] = on ? nil : .bool(false)
    next.plugins[index].object["options"] = .object(options)
    return next
  }

  public static func callsGoogle(_ config: QuartzConfig, _ features: QuartzFeatures = .quartz51) -> Bool {
    loaders(config, features).contains { $0.mode == "google" }
  }

  /// Every loader to its self-hosted spelling, or back: the plugin's `options.fontOrigin`, core's
  /// `cdnCaching` while core's own fontOrigin is Google's, and the built-in's `fontOrigin`. The
  /// plugin is addressed by index.
  public static func withSelfHostedFonts(_ config: QuartzConfig, _ selfHosted: Bool, _ features: QuartzFeatures = .quartz51) -> QuartzConfig {
    var next = config
    let origin = config.theme["fontOrigin"]
    if origin == .string("googleFonts") || origin == nil { next.theme["cdnCaching"] = .bool(!selfHosted) }
    if let index = fontsPluginIndex(config, features) {
      var options = next.plugins[index].object["options"]?.objectValue ?? JSONObject()
      options["fontOrigin"] = .string(selfHosted ? "selfHosted" : "googleFonts")
      next.plugins[index].object["options"] = .object(options)
    }
    return withBuiltinFontOrigin(next, local: selfHosted)
  }

  /// Quartz's own font source (`theme.fontOrigin`, the Basis tab's picker), with the built-in's to
  /// match: "local" there means the project's own files, which the built-in must not override with
  /// Google's.
  public static func withCoreFontOrigin(_ config: QuartzConfig, _ origin: String) -> QuartzConfig {
    var next = config
    next.theme["fontOrigin"] = .string(origin)
    return withBuiltinFontOrigin(next, local: origin == "local")
  }

  /// `theme.fontOrigin: local` with the built-in's origin to match, for a config that reached Quartz
  /// 5.2 another way than the Basis tab: a core update, plugin doctor moving a quartz-fonts entry
  /// (it writes `fonts: {enabled: false}`, nothing more), a hand edit. Without it the built-in
  /// linked Google once turned on (demo project, 2026-11-22). Only where the key is missing: an
  /// origin someone wrote stays. nil when there is nothing to do.
  public static func withLocalBuiltinOrigin(_ config: QuartzConfig, _ features: QuartzFeatures) -> QuartzConfig? {
    guard features.fontsBuiltin, config.theme["fontOrigin"] == .string("local") else { return nil }
    if case .object(let fonts)? = config.configuration["fonts"], fonts["fontOrigin"] != nil { return nil }
    return withBuiltinFontOrigin(config, local: true)
  }

  /// Quartz 5.2's fonts are off only because an old quartz-fonts entry is off, with no `enabled` of
  /// their own under `configuration.fonts`. plugin doctor's move turns that into `enabled: false`
  /// and the interface and heading fonts go dark (00_test, 2026-11-22): QuartzControl's template
  /// shipped the entry off, for the plugin's Google request, not to turn fonts off.
  public static func fontsOffOnlyByOldEntry(_ config: QuartzConfig, _ features: QuartzFeatures) -> Bool {
    guard let planned = fontsBuiltin(config, features), !planned.enabled, case .disabledByEntry? = planned.note else { return false }
    return true
  }

  /// Quartz 5.2's fonts on with the site as it was: `enabled: true`, and the body font as the
  /// interface font. Off, Quartz's base sets `--font-interface: var(--bodyFont)`; on without an
  /// interface font, Obsidian's system sans stack (00_test copy, both built: eight places in the
  /// template changed). Not with a theme that brings its fonts: Quartz then leaves the theme's
  /// variables alone (built: only the four of Quartz's own, same values), and an interface font
  /// written here would override the theme's. An interface font someone set stays.
  public static func withFontsOnAsBefore(_ config: QuartzConfig) -> QuartzConfig {
    var next = config
    var fonts: JSONObject
    switch config.configuration["fonts"] {
    case .object(let object)?: fonts = object
    default: fonts = JSONObject()
    }
    fonts["enabled"] = .bool(true)
    let themeBringsFonts = fonts["useThemeFonts"] != .bool(false) && themeFontsIndex(config) != nil
    if !themeBringsFonts, fonts["interface"] == nil, let body = config.theme["typography"]?["body"] {
      fonts["interface"] = body
    }
    next.configuration["fonts"] = .object(fonts)
    return next
  }

  /// `configuration.fonts.fontOrigin: local`, or back to the built-in's default. Only `local` is
  /// QuartzHub's: another origin someone wrote stays, and so do the other options.
  static func withBuiltinFontOrigin(_ config: QuartzConfig, local: Bool) -> QuartzConfig {
    var next = config
    var fonts: JSONObject
    switch config.configuration["fonts"] {
    case .object(let object)?: fonts = object
    case .bool(let flag)?: fonts = JSONObject([("enabled", .bool(flag))])
    default: fonts = JSONObject()
    }
    if local {
      fonts["fontOrigin"] = .string("local")
    } else if fonts["fontOrigin"] == .string("local") {
      fonts["fontOrigin"] = nil
    } else {
      return config
    }
    next.configuration["fonts"] = fonts.keys.isEmpty ? nil : .object(fonts)
    return next
  }

  // MARK: Quartz 5.2's own font fields

  /// The built-in's fields beyond the typography (`FontsConfig`): the interface font and one per
  /// heading level. Quartz sets their variables (`buildLayeredCSS`) but loads none of them, so they
  /// reach a reader only from the project's own files or the reader's device.
  public static let builtinSlots = GoogleFontRequest.builtinRoles

  /// The variable Quartz sets for a slot: Obsidian's names.
  public static func builtinVariable(_ slot: String) -> String { slot == "interface" ? "font-interface" : "\(slot)-font" }

  /// A slot's font as the build will take it, an absorbed entry's included; nil while the
  /// built-in is off or the project's Quartz has none.
  public static func builtinFont(_ config: QuartzConfig, _ features: QuartzFeatures, _ slot: String) -> JSONValue? {
    guard let planned = fontsBuiltin(config, features), planned.enabled else { return nil }
    return planned.options[slot]
  }

  /// A slot's family under `configuration.fonts`: an object entry keeps its weights, an empty name
  /// takes the key out (Quartz's fallback: the header font, Obsidian's sans stack for the interface).
  public static func withBuiltinFont(_ config: QuartzConfig, _ slot: String, _ family: String) -> QuartzConfig {
    var next = config
    var fonts: JSONObject
    switch config.configuration["fonts"] {
    case .object(let object)?: fonts = object
    case .bool(let flag)?: fonts = JSONObject([("enabled", .bool(flag))])
    default: fonts = JSONObject()
    }
    if JS.trim(family).isEmpty {
      fonts[slot] = nil
    } else if case .object(var entry)? = fonts[slot] {
      entry["name"] = .string(family)
      fonts[slot] = .object(entry)
    } else {
      fonts[slot] = .string(family)
    }
    next.configuration["fonts"] = fonts.keys.isEmpty ? nil : .object(fonts)
    return next
  }

  /// What QuartzHub fetches from Google when it holds the fonts: the typography and, with the
  /// built-in on, its own fields, which nothing else would load.
  public static func fetchedTypography(_ config: QuartzConfig, _ features: QuartzFeatures) -> JSONObject {
    var typography = config.theme["typography"]?.objectValue ?? JSONObject()
    for slot in builtinSlots {
      if let spec = builtinFont(config, features, slot), !familyOf(spec).isEmpty { typography[slot] = spec }
    }
    return typography
  }

  // MARK: Google fonts held by the project

  /// Whether a stylesheet holds the block of Google fonts fetched into the project.
  public static func holdsGoogleFonts(_ scss: String) -> Bool {
    JSText.test(scss, "/\\* --- [\(JSText.word)-]+:managed:google-fonts:start --- \\*/")
  }

  /// On the way in: `local` plus the block reads as "Google, served locally".
  public static func present(_ config: QuartzConfig, scss: String) -> QuartzConfig {
    guard config.theme["fontOrigin"] == .string("local"), holdsGoogleFonts(scss) else { return config }
    var next = config
    next.theme["fontOrigin"] = .string("googleFonts")
    next.theme["cdnCaching"] = .bool(false)
    return next
  }

  /// Whether the draft asks for Google fonts served from the project.
  public static func fetchesGoogleFonts(_ config: QuartzConfig) -> Bool {
    let origin = config.theme["fontOrigin"]
    return (origin == .string("googleFonts") || origin == nil) && config.theme["cdnCaching"] == .bool(false)
  }

  /// On the way in, before `present`: `theme.fontOrigin` and `cdnCaching` read as Quartz reads
  /// them, measured on the 5.2 copy of gui-test (decisions/phase-5-gleichstand.md, „Schriften
  /// eingebaut“). Kept out of the functions compared with QuartzControl, which stay as its code
  /// answers; QuartzControl took both missing keys for Google's link.
  /// - A missing `fontOrigin` is `local`: `Head.tsx` links only for `"googleFonts"`, and
  ///   `componentResources.ts` downloads only for it (no default anywhere; the build linked Google
  ///   on no page, with `"googleFonts"` on 148).
  /// - With `"googleFonts"`, a `cdnCaching` that is no Boolean counts by its truthiness, so a
  ///   missing key is `false` and Quartz downloads at build time (the build without a base URL
  ///   threw there).
  public static func themeFontsAsQuartzReadsIt(_ config: QuartzConfig) -> QuartzConfig {
    var next = config
    switch config.theme["fontOrigin"] {
    case nil:
      next.theme["fontOrigin"] = .string("local")
    case .string("googleFonts")?:
      if case .bool? = config.theme["cdnCaching"] { break }
      next.theme["cdnCaching"] = .bool(JS.truthy(config.theme["cdnCaching"]))
    default:
      break
    }
    return next
  }

  /// Whether Quartz's core downloads the Google fonts during the build, read from the config as it
  /// is on disk: Quartz's own test in `componentResources.ts` (`fontOrigin === "googleFonts" &&
  /// !cdnCaching`, a missing `cdnCaching` included), which throws without a base URL. Not the
  /// page's draft, where that pair means "served by QuartzHub" until `persist` writes `local`.
  /// Measured on 5.2 (decisions/phase-5-gleichstand.md, „Schriften eingebaut“): neither
  /// quartz-fonts since 1.0.1 nor the built-in needs the base URL.
  /// On 5.4.2 with the built-in on, Quartz's core downloads nothing (the built-in needs no base URL).
  public static func coreDownloadsGoogleFonts(_ config: QuartzConfig, _ features: QuartzFeatures = .quartz51) -> Bool {
    !builtinLoadsAlone(config, features)
      && config.theme["fontOrigin"] == .string("googleFonts") && !JS.truthy(config.theme["cdnCaching"])
  }

  /// On the way out: what the config file says once the fonts are in the project, the built-in's
  /// origin with it.
  public static func persist(_ config: QuartzConfig) -> QuartzConfig {
    guard fetchesGoogleFonts(config) else { return config }
    var next = config
    next.theme["fontOrigin"] = .string("local")
    return withBuiltinFontOrigin(next, local: true)
  }

  // MARK: The theme

  /// The active community theme's id: the first `@quartz-themes/` plugin, if it is on and names one.
  public static func activeThemeId(_ config: QuartzConfig) -> String? {
    guard let plugin = config.plugins.first(where: isThemePlugin), enabled(plugin) else { return nil }
    return plugin.object["options"]?["theme"]?.stringValue
  }

  // MARK: Families and faces

  /// A typography entry is a bare family or `{ name, weights?, includeItalic? }`.
  public static func familyOf(_ spec: JSONValue?) -> String {
    switch spec {
    case .string(let family)?: return family
    case .object(let object)?: return object["name"]?.stringValue ?? ""
    default: return ""
    }
  }

  /// A font stack's first family, without its quotes.
  public static func primaryFamily(_ stack: String?) -> String {
    let first = JS.trim(stack.map { JSText.split($0, ",")[0] } ?? "")
    return JSText.replaceAll(first, "\\A[\"']|[\"']\\z", with: "")
  }

  public struct FaceSummary: Equatable, Sendable {
    public var weights: [String]
    public var italic: Bool
    public var origins: [String]
  }

  /// What the site has of one family: its weights (a variable range as `100–900`), whether there is
  /// an italic, and where the faces come from.
  public static func summarizeFaces(_ faces: [SiteFonts.Face], family: String) -> FaceSummary? {
    let key = family.lowercased()
    let matching = faces.filter { $0.family.lowercased() == key }
    guard !matching.isEmpty else { return nil }
    var weights: [String] = []
    for face in matching {
      let parts = JSText.split(JS.trim(face.weight), " ").filter { !$0.isEmpty }
      let formatted = parts.count == 2 ? "\(parts[0])–\(parts[1])" : (parts.first ?? "")
      if !weights.contains(formatted) { weights.append(formatted) }
    }
    // A stable sort by JavaScript's parseInt, NaN as 0.
    weights = weights.enumerated().sorted { a, b in
      let x = parseIntOrZero(a.element), y = parseIntOrZero(b.element)
      return x != y ? x < y : a.offset < b.offset
    }.map(\.element)
    var origins: [String] = []
    for face in matching where !origins.contains(face.origin) { origins.append(face.origin) }
    let italic = matching.contains { $0.style.lowercased().contains("italic") || $0.style.lowercased().contains("oblique") }
    return FaceSummary(weights: weights, italic: italic, origins: origins)
  }

  static func parseIntOrZero(_ text: String) -> Double {
    guard let match = JSText.firstMatch(text, "\\A[\(JSText.space)]*([+-]?[0-9]+)"), let digits = match.groups[1] else { return 0 }
    return Double(digits) ?? 0
  }

  // MARK: Whether the fonts are there yet

  public enum BuildState: Equatable, Sendable {
    case notBuilt
    case missing([String])
    case notFetched([String])
    /// Nothing fetches these, and no rule in the project declares them.
    case noRule([String])
  }

  /// Whether the families the site asks for have files yet: under the app's own fetch, in the
  /// project; under the Fonts plugin's `selfHosted`, in the last build; with no loader at all, a
  /// rule of the project's own.
  public static func buildState(_ config: QuartzConfig, faces: [SiteFonts.Face], built: Bool?,
                                features: QuartzFeatures = .quartz51) -> BuildState? {
    let loaders = loaders(config, features)
    let heldByProject = loaders.contains { $0.via == "core" && $0.mode == "selfHosted" }
    let pluginAtBuild = loaders.contains { $0.via != "core" && $0.mode == "selfHosted" }
    let typography = fetchedTypography(config, features)
    if !heldByProject && !pluginAtBuild {
      if !loaders.isEmpty { return nil }
      let unique = missing(typography, faces.filter { $0.origin != "build" })
      return unique.isEmpty ? nil : .noRule(unique)
    }
    let counted = heldByProject ? faces.filter { $0.origin != "build" } : faces
    let unique = missing(typography, counted)
    if heldByProject { return unique.isEmpty ? nil : .notFetched(unique) }
    guard let built else { return nil }
    if !built { return .notBuilt }
    return unique.isEmpty ? nil : .missing(unique)
  }

  /// The slot families none of `faces` declares, each once; the built-in's fields with them, which
  /// only `fetchedTypography` carries.
  static func missing(_ typography: JSONObject, _ faces: [SiteFonts.Face]) -> [String] {
    let have = Set(faces.map { $0.family.lowercased() })
    var out: [String] = []
    for slot in ["header", "body", "code"] + builtinSlots {
      guard let family = GoogleFontRequest.request(slot, typography[slot])?.family, !family.isEmpty,
            !have.contains(family.lowercased()), !out.contains(family) else { continue }
      out.append(family)
    }
    return out
  }

  // MARK: Ready-made stylesheets

  /// A conflict this app can see but not settle with a setting, because it is in the cascade: the
  /// fix is a stylesheet the user owns under quartz/styles/custom/. Nothing is applied by itself.
  public struct CssFix: Sendable {
    public var id: String
    public var fileName: String
    public var appliesTo: @Sendable (QuartzConfig, QuartzFeatures) -> Bool
    /// `t` is the catalogue, so the comment follows the app's language.
    public var content: @Sendable (_ t: (String) -> String) -> String
  }

  /// quartz-fonts emits `h1,…,h6 { font-family: … }` unlayered, which beats the theme's layers and
  /// an equally specific rule of the user's; `body hN` is one step more specific and points at the
  /// variables, so the Variablen tab is in control again (QuartzControl measured it in a build).
  /// Quartz 5.2's built-in leaves a theme's headings alone unless a heading font is set
  /// (`buildUnlayeredCSS`, its test "with a theme, its fonts are left alone"): no conflict there.
  public static let headingFontFix = CssFix(
    id: "heading-fonts",
    fileName: "fix-heading-fonts.scss",
    appliesTo: { config, features in
      fontsPluginIndex(config, features) != nil && config.plugins.contains { enabled($0) && isThemePlugin($0) }
    },
    content: { t in
      var lines = ["// \(t("styles.fixes.heading-fonts.title"))", "//"]
      lines += JSText.split(t("styles.fixes.heading-fonts.comment"), "\n").map { "// \($0)" }
      lines.append("")
      lines += (1...6).map { "body h\($0) { font-family: var(--h\($0)-font, var(--headerFont)); }" }
      lines.append("")
      return lines.joined(separator: "\n")
    }
  )

  public static let cssFixes = [headingFontFix]
}

/// Every family Google Fonts served when QuartzControl's list was made, most popular first.
public enum GoogleFontList {
  public enum Category: String, Sendable { case sansSerif = "sans-serif", serif, monospace, display, handwriting }

  public struct Family: Sendable, Equatable {
    public var name: String
    public var category: Category
  }

  public static let families: [Family] = table.split(separator: "\n").compactMap { line in
    let parts = line.split(separator: "\t")
    guard parts.count == 2, let category = Category(rawValue: String(parts[1])) else { return nil }
    return Family(name: String(parts[0]), category: category)
  }

  public static let names: Set<String> = Set(families.map(\.name))

  /// The day the list was fetched, for the sentence under a name it does not know.
  public static var fetchedOn: String { fetched }
}
