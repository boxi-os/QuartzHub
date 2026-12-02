import Foundation
import Testing
@testable import QuartzHubCore

/// An own theme under `themes/<Name>/` (ThemeAuthoring). The colors and fonts are checked against
/// core's own tables (`scripts/theme-bridge-golden.mjs`, Fixtures/theme-bridge): what the theme
/// says in Obsidian's names must be what core's bridge hands back to Quartz's variables.
@Suite struct ThemeAuthoringTests {
  static let fixture = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures/theme-bridge/core.json")
  static func core() throws -> JSONObject { try #require(try JSJSON.parse(Data(contentsOf: fixture)).objectValue) }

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
    let next = ThemeAuthoring.using(config, name: "Garten")
    #expect(next.plugins.count == 1)
    let options = next.plugins[0].object["options"]?.objectValue
    #expect(options?["theme"] == .string("./themes/Garten"))
    #expect(options?["themeFonts"] == .bool(false))
    #expect(options?["version"] == nil)
    #expect(options?["mode"] == .string("dark"))
    #expect(options?["styleSettings"] != nil)
    #expect(ThemeAuthoring.active(next) == "Garten")

    let fresh = ThemeAuthoring.using(QuartzConfig(), name: "Garten")
    #expect(fresh.plugins.count == 1 && fresh.plugins[0].object["options"]?["mode"] == .string("both"))
    #expect(ThemeAuthoring.active(fresh) == "Garten")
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
