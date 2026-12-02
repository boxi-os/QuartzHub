import Foundation
import Synchronization
import Testing
@testable import QuartzHubCore

/// An own theme under `themes/<Name>/` (ThemeAuthoring). The colors and fonts are checked against
/// core's own tables (`scripts/theme-bridge-golden.mjs`, Fixtures/theme-bridge): what the theme
/// says in Obsidian's names must be what core's bridge hands back to Quartz's variables.
@Suite struct ThemeAuthoringTests {
  static let fixture = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures/theme-bridge/core.json")
  static func core() throws -> JSONObject { try #require(try JSJSON.parse(Data(contentsOf: fixture)).objectValue) }
  /// The custom properties Obsidian's app.css declares (core lays it under every theme).
  static func obsidianVariables() throws -> Set<String> {
    let known = ThemeAuthoring.obsidianVariables
    try #require(known.count > 500, "the resource obsidian-variables.json")
    return known
  }

  /// The properties a stylesheet sets and the ones it reads, comments out.
  static func properties(_ css: String) -> (set: Set<String>, read: Set<String>) {
    let bare = JSText.replaceAll(css, #"/\*[\s\S]*?\*/"#, template: " ")
    let set = JSText.matches(bare, #"(?<![\w-])(--[A-Za-z][\w-]*)\s*:"#).compactMap { $0.groups[1] }
    let read = JSText.matches(bare, #"var\(\s*(--[A-Za-z][\w-]*)"#).compactMap { $0.groups[1] }
    return (Set(set), Set(read))
  }

  /// What a stylesheet sets or reads beyond Obsidian's names, its own `--qh-` ones and those of the blocks.
  static func foreign(_ css: String, known: Set<String>, blocks: Set<String>) -> [String] {
    let (set, read) = properties(css)
    let own = Set(set.filter { $0.hasPrefix("--qh-") })
    return (set.subtracting(known).subtracting(own).map { "sets \($0)" }
      + read.subtracting(known).subtracting(own).subtracting(blocks).map { "reads \($0)" }).sorted()
  }

  /// gui-test's palettes (qc-basic), `dark` changed so it differs from `darkgray`.
  static let light = JSONObject([("light", .string("#FCFCFA")), ("lightgray", .string("#DDDDDD")), ("gray", .string("#5F5F5F")),
                                 ("darkgray", .string("#333333")), ("dark", .string("#111111")), ("secondary", .string("#1463A3")),
                                 ("tertiary", .string("#196B6B")), ("highlight", .string("rgba(42, 78, 108, 0.10)")),
                                 ("textHighlight", .string("rgba(226, 189, 92, 0.55)"))])
  static let dark = JSONObject([("light", .string("#16171A")), ("lightgray", .string("#2E2E2E")), ("gray", .string("#A1A1A1")),
                                ("darkgray", .string("#DDDDDD")), ("dark", .string("#DDDDDD")), ("secondary", .string("#699DC3")),
                                ("tertiary", .string("#2CAFAD")), ("highlight", .string("rgba(140, 184, 218, 0.12)")),
                                ("textHighlight", .string("rgba(140, 184, 218, 0.30)"))])

  /// Each Quartz color comes back through core's bridge with the value Quartz had; `dark` only where
  /// the bridge has no variable of its own for it.
  @Test func quartzColorsComeBackThroughCoresBridge() throws {
    let bridge = try #require(try Self.core()["bridge"]?.objectValue)
    let colors = ThemeAuthoring.colors(lightMode: Self.light, darkMode: Self.dark)
    var checked = 0
    for (palette, written) in [(Self.light, colors.light), (Self.dark, colors.dark)] {
      for key in palette.keys {
        let reads = try #require(bridge["--\(key)"]?.stringValue, "core's bridge has no --\(key)")
        let variable = try #require(JSText.firstMatch(reads, #"\Avar\((--[\w-]+)\)\z"#)?.groups[1])
        let expected = key == "dark" ? palette["darkgray"] : palette[key]
        #expect(written[variable] == expected, "--\(key) reads \(variable)")
        checked += 1
      }
    }
    #expect(checked == 18)
    #expect(bridge["--dark"] == bridge["--darkgray"], "core gives dark no variable of its own; else map it there")
    #expect(colors.light["--h2-color"] == .string("#111111"), "a dark of its own goes to the headings")
    #expect(colors.dark["--h2-color"] == nil, "the same as darkgray: nothing extra")
    #expect(colors.light["--accent-h"] == .string("207") && colors.light["--accent-s"] == .string("78%")
      && colors.light["--accent-l"] == .string("36%"), "\(JSJSON.compact(.object(colors.light)))")
    #expect(colors.body.keys.isEmpty)
  }

  /// core takes the font block out of the theme with `themeFonts: false` and leaves the colors in.
  @Test func coreStripsTheFontBlockAndKeepsTheColors() throws {
    let stripped = try #require(try Self.core()["stripped"]?.objectValue)
    let typography = JSONObject([("header", .string("Noto Serif")), ("body", .object(JSONObject([("name", .string("Noto Sans"))]))),
                                 ("code", .string("Noto Sans Mono"))])
    let fonts = ThemeAuthoring.fonts(typography: typography)
    #expect(fonts.body.keys.count == 10)
    #expect(fonts.body["--font-text-theme"] == .string("\"Noto Sans\""))
    for name in fonts.body.keys { #expect(stripped[name] == .bool(true), "\(name) stays on the site") }
    let colors = ThemeAuthoring.colors(lightMode: Self.light, darkMode: Self.dark)
    for name in colors.light.keys + colors.dark.keys { #expect(stripped[name] == .bool(false), "\(name) is taken out") }
    // Counter-check: the fixture says true somewhere, or the loop above proves nothing.
    #expect(stripped.keys.contains { stripped[$0] == .bool(true) } && stripped.keys.contains { stripped[$0] == .bool(false) })
  }

  @Test func theHeaderFontOnlyWhenItDiffers() {
    let same = ThemeAuthoring.fonts(typography: JSONObject([("header", .string("Inter")), ("body", .string("Inter"))]))
    #expect(same.body["--h1-font"] == nil && same.body["--font-text-theme"] == .string("\"Inter\""))
    let quoted = ThemeAuthoring.fonts(typography: JSONObject([("body", .string("Bad\"Font"))]))
    #expect(quoted.isEmpty)
  }

  @Test func names() {
    #expect(ThemeAuthoring.check(name: "Mein Garten-Ü") == nil)
    #expect(ThemeAuthoring.check(name: "") == .empty)
    #expect(ThemeAuthoring.check(name: "  ") == .empty)
    #expect(ThemeAuthoring.check(name: " Garten") == .surroundingSpace)
    #expect(ThemeAuthoring.check(name: "a/b") == .separator)
    #expect(ThemeAuthoring.check(name: "a:b") == .separator)
    #expect(ThemeAuthoring.check(name: ".hidden") == .leadingDot)
    #expect(ThemeAuthoring.check(name: "a\u{7}b") == .control)
    #expect(ThemeAuthoring.check(name: String(repeating: "ü", count: 128)) == .tooLong)
  }

  @Test func theEntryNamesTheFolder() {
    #expect(ThemeAuthoring.entry(name: "Garten") == "./themes/Garten")
    for spec in ["./themes/Garten", "./themes/Garten/", "./themes/Garten/theme.css", " ./themes/Garten "] {
      #expect(ThemeAuthoring.name(ofEntry: spec) == "Garten", "\(spec)")
    }
    for spec in ["themes/Garten", "./other/Garten", "minimal", "./themes/", "./themes/a/b", "../themes/Garten"] {
      #expect(ThemeAuthoring.name(ofEntry: spec) == nil, "\(spec)")
    }
  }

  @Test func usingAnOwnThemeTakesTheEntryOver() {
    let entry = PluginEntry(object: JSONObject([
      ("source", .string("@quartz-themes/core")), ("enabled", .bool(false)),
      ("options", .object(JSONObject([("theme", .string("minimal")), ("version", .string("9.1.4")), ("mode", .string("dark")),
                                      ("styleSettings", .object(JSONObject([("x", .bool(true))])))]))),
    ]))
    let config = QuartzConfig(plugins: [entry])
    #expect(ThemeAuthoring.active(config) == nil)
    let next = ThemeAuthoring.using(config, name: "Garten", copies: [])
    #expect(next.plugins.count == 1)
    let options = next.plugins[0].object["options"]?.objectValue
    #expect(options?["theme"] == .string("./themes/Garten"))
    #expect(options?["themeFonts"] == .bool(false))
    #expect(options?["version"] == nil)
    #expect(options?["mode"] == .string("dark"))
    #expect(options?["styleSettings"] != nil)
    #expect(ThemeAuthoring.active(next) == "Garten")

    let fresh = ThemeAuthoring.using(QuartzConfig(), name: "Garten", copies: [])
    #expect(fresh.plugins.count == 1 && fresh.plugins[0].object["options"]?["mode"] == .string("both"))
    #expect(ThemeAuthoring.active(fresh) == "Garten")
  }

  /// A copy keeps its fonts (decided 2026-12-02): the `false` an own theme needs goes with it, the one
  /// chosen under Basis for a theme that brings fonts stays.
  @Test func aCopyKeepsItsFonts() {
    func fonts(_ config: QuartzConfig) -> JSONValue? { config.plugins.first?.object["options"]?["themeFonts"] }
    let copies: Set<String> = ["Kopie", "Zweite"]
    let fresh = ThemeAuthoring.using(QuartzConfig(), name: "Kopie", copies: copies)
    #expect(fresh.plugins.count == 1 && fonts(fresh) == nil)
    #expect(FontDelivery.themeFontsEnabled(fresh))

    let own = ThemeAuthoring.using(fresh, name: "Garten", copies: copies)
    #expect(fonts(own) == .bool(false))
    #expect(fonts(ThemeAuthoring.using(own, name: "Kopie", copies: copies)) == nil)

    let off = FontDelivery.withThemeFonts(fresh, false)
    #expect(fonts(off) == .bool(false))
    #expect(fonts(ThemeAuthoring.using(off, name: "Zweite", copies: copies)) == .bool(false))

    // The same for a theme of the list, which the page sets itself.
    #expect(ThemeAuthoring.themeFonts(.bool(false), from: "./themes/Garten", to: "Catppuccin", copies: copies) == nil)
    #expect(ThemeAuthoring.themeFonts(.bool(false), from: "minimal", to: "Catppuccin", copies: copies) == .bool(false))
    #expect(ThemeAuthoring.themeFonts(nil, from: "minimal", to: "./themes/Garten/theme.css", copies: copies) == .bool(false))
    #expect(ThemeAuthoring.themeFonts(nil, from: nil, to: "Catppuccin", copies: copies) == nil)
  }

  /// A block is rewritten where it stands; the user's rules before and after stay, a rule under a
  /// selector that is not QuartzHub's is not read, and an empty block goes.
  @Test func blocksKeepTheUsersText() {
    let colors = ThemeAuthoring.colors(lightMode: Self.light, darkMode: Self.dark)
    var css = "/* mine */\n.markdown-rendered h2 { letter-spacing: 1px; }\n"
    css = ThemeAuthoring.with(css, block: "colors", colors)
    css += "\n.callout { border-radius: 0; }\n"
    #expect(ThemeAuthoring.declarations(css, block: "colors") == colors)
    #expect(css.contains("/* --- QuartzHub:managed:colors:start --- */\n.theme-light {\n  --background-primary: #FCFCFA;"))

    var changed = colors
    changed.light["--text-accent"] = .string("#a20")
    let rewritten = ThemeAuthoring.with(css, block: "colors", changed)
    #expect(ThemeAuthoring.declarations(rewritten, block: "colors").light["--text-accent"] == .string("#a20"))
    #expect(rewritten.hasPrefix("/* mine */\n.markdown-rendered h2 { letter-spacing: 1px; }\n"))
    #expect(rewritten.hasSuffix(".callout { border-radius: 0; }\n"))

    let foreign = css.replacingOccurrences(of: ".theme-dark {", with: ".theme-dark .x {")
    #expect(ThemeAuthoring.declarations(foreign, block: "colors").dark.keys.isEmpty)
    #expect(!ThemeAuthoring.declarations(foreign, block: "colors").light.keys.isEmpty)

    let emptied = ThemeAuthoring.with(css, block: "colors", ThemeAuthoring.Declarations())
    #expect(!emptied.contains("QuartzHub:managed"))
    #expect(emptied.contains(".callout") && emptied.contains("letter-spacing"))
    // Another app's markers are not QuartzHub's block.
    let other = css.replacingOccurrences(of: "QuartzHub:managed", with: "QuartzControl:managed")
    #expect(ThemeAuthoring.declarations(other, block: "colors").isEmpty)
  }

  /// QuartzHub Basis says everything in Obsidian's names (decided 2026-12-02): what it sets is a
  /// variable of Obsidian's app.css or its own `--qh-`; what it reads is one of those or one the
  /// blocks write. No Quartz name (`--secondary`) and no template token (`--tpl-…`).
  @Test func basisSpeaksObsidian() throws {
    let known = try Self.obsidianVariables()
    let colors = ThemeAuthoring.colors(lightMode: Self.light, darkMode: Self.dark)
    let fonts = ThemeAuthoring.fonts(typography: JSONObject([("header", .string("Noto Serif")), ("body", .string("Noto Sans")), ("code", .string("Noto Sans Mono"))]))
    let blocks = Set(colors.body.keys + colors.light.keys + colors.dark.keys + fonts.body.keys)
    let rules = try ThemeAuthoring.basisRules()
    #expect(Self.foreign(rules, known: known, blocks: blocks) == [])
    #expect(Self.properties(rules).set.count > 80, "\(Self.properties(rules).set.count)")
    // Counter-check: a template token and a Quartz name are caught.
    let wrong = rules + "\n.markdown-rendered p { --tpl-space-lg: 1rem; color: var(--secondary); }\n"
    #expect(Self.foreign(wrong, known: known, blocks: blocks) == ["reads --secondary", "sets --tpl-space-lg"])
  }

  /// Each Style Setting of QuartzHub Basis has its default in the theme, as the plugin expects (core
  /// writes only the values a user set): a variable on `body`, a class toggle as a rule on its class.
  @Test func basisSettingsHaveTheirDefaults() throws {
    let rules = try ThemeAuthoring.basisRules()
    let block = try #require(JSText.firstMatch(rules, #"/\*\s*@settings([\s\S]*?)\*/"#)?.groups[1])
    #expect(JSText.firstMatch(block, #"\nid:\s*quartzhub-basis\n"#) != nil)
    let settings = JSText.matches(block, #"- id:\s*([\w-]+)\n(?:[ \t]+[\w.-]+:.*\n)*?[ \t]+type:\s*([\w-]+)"#)
      .map { ($0.groups[1]!, $0.groups[2]!) }
    #expect(settings.count == 5, "\(settings)")
    func missing(_ css: String) -> [String] {
      let bare = JSText.replaceAll(css, #"/\*[\s\S]*?\*/"#, template: " ")
      return settings.compactMap { id, type in
        if type.hasPrefix("variable-") { return JSText.includes(bare, "--\(id):") ? nil : id }
        if type == "class-toggle" { return JSText.includes(bare, ".\(id)") ? nil : id }
        return "\(id) (\(type))"
      }
    }
    #expect(missing(rules) == [])
    // Counter-check: without its default, the line height is missing.
    #expect(missing(rules.replacingOccurrences(of: "  --line-height-normal: 1.6;\n", with: "")) == ["line-height-normal"])
  }

  @Test func createFromBasisAddsRulesAndLicense() async throws {
    let scratch = try HostPathTests.Scratch(umlaut: true)
    let project = scratch.path
    try await ThemeAuthoring.create(project: project, name: ThemeAuthoring.basisName, colors: ThemeAuthoring.colors(lightMode: Self.light, darkMode: Self.dark),
                                    start: .basis)
    let folder = ThemeAuthoring.folder(project: project, name: ThemeAuthoring.basisName)
    let license = try StyleSheets.readText(NodePath.join(folder, ThemeAuthoring.licenseFile))
    #expect(license.hasPrefix("MIT License\n"))
    let css = try ThemeAuthoring.readCss(project: project, name: ThemeAuthoring.basisName)
    #expect(css.contains("Based on QuartzHub Basis 1.0.0, MIT License (LICENSE in this folder)."))
    let colorsEnd = try #require(css.range(of: "QuartzHub:managed:colors:end"))
    let settings = try #require(css.range(of: "@settings"))
    #expect(colorsEnd.upperBound < settings.lowerBound, "the rules follow the blocks")
    #expect(css.hasSuffix(try ThemeAuthoring.basisRules()))
    // A block written later stays where it is, the rules after it.
    var colors = ThemeAuthoring.declarations(css, block: "colors")
    colors.light["--text-accent"] = .string("#a20")
    try await ThemeAuthoring.write(project: project, name: ThemeAuthoring.basisName, block: "colors", colors)
    let after = try ThemeAuthoring.readCss(project: project, name: ThemeAuthoring.basisName)
    #expect(after.hasSuffix(try ThemeAuthoring.basisRules()))
    #expect(ThemeAuthoring.declarations(after, block: "colors").light["--text-accent"] == .string("#a20"))
    // An empty start writes neither.
    try await ThemeAuthoring.create(project: project, name: "Leer")
    #expect(Posix.kind(NodePath.join(ThemeAuthoring.folder(project: project, name: "Leer"), ThemeAuthoring.licenseFile)) == nil)
    #expect(!(try ThemeAuthoring.readCss(project: project, name: "Leer")).contains("@settings"))
  }

  /// Two themes from QuartzHub Basis do not share their Style Settings: name and id are the theme's,
  /// everything after them the same.
  @Test func aThemeFromBasisHasItsOwnSettings() async throws {
    let scratch = try HostPathTests.Scratch(umlaut: true)
    let name = "Gärten \"Nord\" #1"
    try await ThemeAuthoring.create(project: scratch.path, name: name, start: .basis)
    let css = try ThemeAuthoring.readCss(project: scratch.path, name: name)
    let id = ThemeAuthoring.basisSettingsId(name)
    #expect(css.contains("/* @settings\n\nname: \"Gärten \\\"Nord\\\" #1\"\nid: \(id)\nsettings:\n"))
    #expect(!css.contains("id: quartzhub-basis\n"))
    let rest = try #require(try ThemeAuthoring.basisRules().components(separatedBy: ThemeAuthoring.basisSettingsHead).last)
    #expect(css.hasSuffix(rest))

    #expect(ThemeAuthoring.basisSettingsId("Mein Garten") == "quartzhub-basis-mein-garten")
    let ids = ["Gärten", "Görten", "G-rten", "庭", "園"].map(ThemeAuthoring.basisSettingsId)
    #expect(Set(ids).count == ids.count, "\(ids)")
    #expect(ids.allSatisfy { JSText.test($0, #"\A[a-z0-9_-]+\z"#) }, "\(ids)")
    // The disk may hand the name back decomposed.
    #expect(ThemeAuthoring.basisSettingsId("Ga\u{308}rten") == ids[0])
  }

  /// The blocks a new theme starts with come from the config's palettes and typography.
  @Test func blocksFromTheConfig() {
    var config = QuartzConfig()
    config.theme = JSONObject([
      ("colors", .object(JSONObject([("lightMode", .object(Self.light)), ("darkMode", .object(Self.dark))]))),
      ("typography", .object(JSONObject([("body", .string("Noto Sans"))]))),
    ])
    let blocks = ThemeAuthoring.blocks(from: config)
    #expect(blocks.colors == ThemeAuthoring.colors(lightMode: Self.light, darkMode: Self.dark))
    #expect(blocks.fonts.body["--font-text-theme"] == .string("\"Noto Sans\""))
    #expect(ThemeAuthoring.blocks(from: QuartzConfig()).colors.isEmpty)
  }

  /// The theme follows the config in the blocks it has; a theme without them (a copy) keeps its own
  /// colors, and an unchanged file is not written.
  @Test func theThemeFollowsTheConfig() async throws {
    let scratch = try HostPathTests.Scratch(umlaut: true)
    let project = scratch.path
    func config(accent: String) -> QuartzConfig {
      var light = Self.light
      light["secondary"] = .string(accent)
      var config = QuartzConfig()
      config.theme = JSONObject([
        ("colors", .object(JSONObject([("lightMode", .object(light)), ("darkMode", .object(Self.dark))]))),
        ("typography", .object(JSONObject([("body", .string("Noto Sans"))]))),
      ])
      return config
    }
    let before = config(accent: "#284b63")
    let blocks = ThemeAuthoring.blocks(from: before)
    try await ThemeAuthoring.create(project: project, name: "Eigen", colors: blocks.colors, fonts: blocks.fonts, start: .basis)
    let path = NodePath.join(ThemeAuthoring.folder(project: project, name: "Eigen"), ThemeAuthoring.cssFile)
    try StyleSheets.writeText(try StyleSheets.readText(path) + "\n.mine { color: red; }\n", to: path)

    #expect(try await ThemeAuthoring.follow(project: project, name: "Eigen", config: before) == [])
    #expect(try await ThemeAuthoring.follow(project: project, name: "Eigen", config: config(accent: "#a20000")) == ["colors"])
    let css = try StyleSheets.readText(path)
    #expect(ThemeAuthoring.declarations(css, block: "colors").light["--text-accent"] == .string("#a20000"))
    #expect(css.hasSuffix(".mine { color: red; }\n"))
    #expect(css.contains("@settings"))

    // A copy has no blocks: it keeps its colors.
    let copy = ThemeAuthoring.folder(project: project, name: "Kopie")
    try Posix.mkdirs(copy)
    let copied = ".theme-light { --text-accent: #123456; }\n"
    try StyleSheets.writeText(copied, to: NodePath.join(copy, ThemeAuthoring.cssFile))
    #expect(try await ThemeAuthoring.follow(project: project, name: "Kopie", config: config(accent: "#a20000")) == [])
    #expect(try StyleSheets.readText(NodePath.join(copy, ThemeAuthoring.cssFile)) == copied)
  }

  /// Stile ▸ Variablen with an own theme: Obsidian's names and the theme's own go into its block,
  /// per mode; Quartz's names do not. The block reads back as the same overrides.
  @Test func variablesGoIntoTheTheme() throws {
    let rules = try ThemeAuthoring.basisRules()
    #expect(ThemeAuthoring.takesVariable("h1-size", themeCss: ""))
    #expect(ThemeAuthoring.takesVariable("text-normal", themeCss: ""))
    #expect(ThemeAuthoring.takesVariable("qh-callout-tint", themeCss: rules))
    #expect(!ThemeAuthoring.takesVariable("qh-callout-tint", themeCss: "/* --qh-callout-tint: 1 */"))
    #expect(!ThemeAuthoring.takesVariable("secondary", themeCss: rules))
    #expect(!ThemeAuthoring.takesVariable("quartz-nav-rail-width", themeCss: rules))
    #expect(!ThemeAuthoring.takesVariable("h1-size-x", themeCss: rules))

    let overrides = [
      VariableOverride(key: "h1-size", light: "2.5em"),
      VariableOverride(key: "text-normal", light: "#222", dark: "#eee"),
      VariableOverride(key: "background-primary", light: "#fff", lightOnly: true),
    ]
    let declarations = ThemeAuthoring.variableDeclarations(overrides)
    #expect(declarations.body.keys.isEmpty)
    #expect(declarations.light["--h1-size"] == .string("2.5em") && declarations.dark["--h1-size"] == .string("2.5em"))
    #expect(declarations.dark["--text-normal"] == .string("#eee"))
    #expect(declarations.light["--background-primary"] == .string("#fff") && declarations.dark["--background-primary"] == nil)
    let css = ThemeAuthoring.with(rules, block: ThemeAuthoring.variablesBlock, declarations)
    #expect(ThemeAuthoring.variableOverrides(css) == overrides)
    #expect(css.hasPrefix(rules), "the block comes after the rules, so it wins at equal weight")
  }

  /// Delete takes its snapshot first, and a failing snapshot removes nothing; the license's title is
  /// its first line.
  @Test func deleteAfterASnapshot() async throws {
    let scratch = try HostPathTests.Scratch(umlaut: true)
    let project = scratch.path
    try await ThemeAuthoring.create(project: project, name: ThemeAuthoring.basisName, start: .basis)
    #expect(ThemeAuthoring.licenseTitle(project: project, name: ThemeAuthoring.basisName) == "MIT License")
    try await ThemeAuthoring.create(project: project, name: "Eigenes")
    #expect(ThemeAuthoring.licenseTitle(project: project, name: "Eigenes") == nil)

    struct Refused: Error {}
    await #expect(throws: Refused.self) {
      try await ThemeAuthoring.delete(project: project, name: "Eigenes", snapshot: { _, _, _ in throw Refused() })
    }
    #expect(ThemeAuthoring.names(project: project).contains("Eigenes"))

    let taken = Mutex<[String]>([])
    try await ThemeAuthoring.delete(project: project, name: "Eigenes", snapshot: { _, kind, label in
      taken.withLock { $0.append("\(kind) \(label)") }
      return "id"
    })
    #expect(taken.withLock { $0 } == ["styleChange Eigenes"])
    #expect(ThemeAuthoring.names(project: project) == [ThemeAuthoring.basisName])
    await #expect(throws: ThemeAuthoring.CreateError.name(.separator)) {
      try await ThemeAuthoring.delete(project: project, name: "../x", snapshot: { _, _, _ in nil })
    }
  }

  @Test func createWritesAFolderObsidianTakes() async throws {
    let scratch = try HostPathTests.Scratch(umlaut: true)
    let project = scratch.path
    let name = "Garten-Ü"
    try await ThemeAuthoring.create(project: project, name: name, author: "Jemand",
                                    colors: ThemeAuthoring.colors(lightMode: Self.light, darkMode: Self.dark),
                                    fonts: ThemeAuthoring.fonts(typography: JSONObject([("body", .string("Noto Sans"))])))
    #expect(ThemeAuthoring.names(project: project).map { Array($0.utf8) } == [Array(name.utf8)])
    let manifest = try #require(ThemeAuthoring.readManifest(folder: ThemeAuthoring.folder(project: project, name: name)))
    #expect(manifest.keys == ["name", "version", "minAppVersion", "author"])
    #expect(manifest["name"].map { Array(JSJSON.compact($0).utf8) } == Array(JSJSON.compact(.string(name)).utf8))
    let css = try ThemeAuthoring.readCss(project: project, name: name)
    #expect(css.hasPrefix("/* \(name)\n"))
    #expect(ThemeAuthoring.declarations(css, block: "fonts").body["--font-text-theme"] == .string("\"Noto Sans\""))
    #expect(ThemeAuthoring.declarations(css, block: "colors").dark["--text-normal"] == .string("#DDDDDD"))

    await #expect(throws: ThemeAuthoring.CreateError.exists) {
      try await ThemeAuthoring.create(project: project, name: name)
    }
    await #expect(throws: ThemeAuthoring.CreateError.name(.separator)) {
      try await ThemeAuthoring.create(project: project, name: "a/b")
    }

    // The user's text outside the blocks survives a write of a block.
    let path = NodePath.join(ThemeAuthoring.folder(project: project, name: name), ThemeAuthoring.cssFile)
    try StyleSheets.writeText(css + "\n.mine { color: red; }\n", to: path)
    var colors = ThemeAuthoring.declarations(css, block: "colors")
    colors.light["--text-accent"] = .string("#a20")
    try await ThemeAuthoring.write(project: project, name: name, block: "colors", colors)
    let after = try ThemeAuthoring.readCss(project: project, name: name)
    #expect(after.contains(".mine { color: red; }"))
    #expect(ThemeAuthoring.declarations(after, block: "colors").light["--text-accent"] == .string("#a20"))
    // A folder without theme.css is no theme.
    try Posix.mkdirs(NodePath.join(project, "themes", "leer"))
    #expect(ThemeAuthoring.names(project: project).count == 1)
  }
}
