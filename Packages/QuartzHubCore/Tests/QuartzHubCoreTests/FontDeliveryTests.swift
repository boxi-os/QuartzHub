import Foundation
import Testing
@testable import QuartzHubCore

/// FontDelivery against QuartzControl's fontDelivery.ts, fontSpec.ts, previewFonts.ts and
/// cssFixes.ts (`scripts/font-delivery-golden.mjs`).
struct FontDeliveryTests {
  static let fixtures = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures/font-delivery")

  static func load() throws -> JSONValue {
    try JSJSON.parse(Data(contentsOf: fixtures.appendingPathComponent("cases.json")))
  }

  static func faces(_ value: JSONValue?) -> [SiteFonts.Face] {
    (value?.arrayValue ?? []).map {
      SiteFonts.Face(family: $0["family"]?.stringValue ?? "", weight: $0["weight"]?.stringValue ?? "", style: $0["style"]?.stringValue ?? "",
                     origin: $0["origin"]?.stringValue ?? "", source: $0["source"]?.stringValue ?? "")
    }
  }

  static func state(_ state: FontDelivery.BuildState?) -> JSONValue {
    let families: (String, [String]) -> JSONValue = { kind, list in
      .object(JSONObject([("kind", .string(kind)), ("families", .array(list.map { .string($0) }))]))
    }
    switch state {
    case nil: return .null
    case .notBuilt?: return .object(JSONObject([("kind", .string("notBuilt"))]))
    case .missing(let list)?: return families("missing", list)
    case .notFetched(let list)?: return families("notFetched", list)
    case .noRule(let list)?: return families("noRule", list)
    }
  }

  @Test func everyConfig() throws {
    let cases = try Self.load()
    let configs = cases["configs"]?.arrayValue ?? []
    #expect(configs.count > 250)
    let blocks = (cases["blocks"]?.arrayValue ?? []).compactMap(\.stringValue)
    var mismatches: [String] = []
    for entry in configs {
      let name = entry["name"]?.stringValue ?? ""
      guard let config = entry["config"].flatMap(QuartzConfig.init(jsonValue:)) else { mismatches.append("\(name): config not read"); continue }
      func check(_ what: String, _ got: JSONValue, _ expected: JSONValue?) {
        if got != expected { mismatches.append("\(name) \(what): \(expected.map(JSJSON.stringify) ?? "nil"), here \(JSJSON.stringify(got))") }
      }
      let loaders = FontDelivery.loaders(config).map { JSONValue.object(JSONObject([("via", .string($0.via)), ("mode", .string($0.mode))])) }
      check("loaders", .array(loaders), entry["loaders"])
      check("callsGoogle", .bool(FontDelivery.callsGoogle(config)), entry["callsGoogle"])
      check("themeFontsEnabled", .bool(FontDelivery.themeFontsEnabled(config)), entry["themeFontsEnabled"])
      check("withThemeFonts on", FontDelivery.withThemeFonts(config, true).jsonValue, entry["withThemeFontsOn"])
      check("withThemeFonts off", FontDelivery.withThemeFonts(config, false).jsonValue, entry["withThemeFontsOff"])
      // QuartzHub's one addition to QuartzControl's answer: `configuration.fonts.fontOrigin: local`
      // with "local" (Quartz 5.2), and nothing else; taken out here, checked on its own.
      func ownAddition(_ got: QuartzConfig, local: Bool) -> JSONValue {
        let added = got.configuration["fonts"]
        if config.configuration["fonts"] == nil {
          let expected: JSONValue? = local ? .object(JSONObject([("fontOrigin", .string("local"))])) : nil
          if added != expected { mismatches.append("\(name): configuration.fonts \(added.map(JSJSON.stringify) ?? "nil")") }
        }
        var stripped = got
        stripped.configuration["fonts"] = config.configuration["fonts"]
        return stripped.jsonValue
      }
      check("selfHosted on", ownAddition(FontDelivery.withSelfHostedFonts(config, true), local: true), entry["selfHostedOn"])
      check("selfHosted off", ownAddition(FontDelivery.withSelfHostedFonts(config, false), local: false), entry["selfHostedOff"])
      check("fetchesGoogleFonts", .bool(FontDelivery.fetchesGoogleFonts(config)), entry["fetchesGoogleFonts"])
      check("persist", ownAddition(FontDelivery.persist(config), local: FontDelivery.fetchesGoogleFonts(config)), entry["persist"])
      check("present", .array(blocks.map { FontDelivery.present(config, scss: $0).jsonValue }), entry["present"])
      for (key, list) in cases["faceSets"]?.objectValue.map({ object in object.keys.map { ($0, object[$0]) } }) ?? [] {
        let got = [nil, true, false].map { Self.state(FontDelivery.buildState(config, faces: Self.faces(list), built: $0)) }
        check("buildState \(key)", .array(got), entry["buildState"]?[key])
      }
      let fixes = FontDelivery.cssFixes.map { JSONValue.object(JSONObject([("id", .string($0.id)), ("applies", .bool($0.appliesTo(config, .quartz51)))])) }
      check("fixes", .array(fixes), entry["fixes"])
    }
    #expect(mismatches.isEmpty, "\(mismatches.count) mismatches:\n\(mismatches.prefix(20).joined(separator: "\n"))")
  }

  @Test func familiesFacesAndFixes() throws {
    let cases = try Self.load()
    for entry in cases["primaryFamily"]?.arrayValue ?? [] {
      #expect(FontDelivery.primaryFamily(entry["stack"]?.stringValue) == entry["family"]?.stringValue, "\(String(describing: entry["stack"]))")
    }
    let all = Self.faces(cases["faceSets"]?["all"])
    for entry in cases["summaries"]?.arrayValue ?? [] {
      let summary = FontDelivery.summarizeFaces(all, family: entry["family"]?.stringValue ?? "")
      let got: JSONValue = summary.map {
        .object(JSONObject([("weights", .array($0.weights.map { .string($0) })), ("italic", .bool($0.italic)), ("origins", .array($0.origins.map { .string($0) }))]))
      } ?? .null
      #expect(got == entry["summary"], "\(entry["family"]?.stringValue ?? "")")
    }
    let fixes = cases["fixes"]?.arrayValue ?? []
    #expect(fixes.count == FontDelivery.cssFixes.count)
    for (fix, expected) in zip(FontDelivery.cssFixes, fixes) {
      #expect(fix.id == expected["id"]?.stringValue)
      #expect(fix.fileName == expected["fileName"]?.stringValue)
      #expect(fix.content { "[[\($0)]]" } == expected["content"]?.stringValue)
    }
    #expect(GoogleFontList.families.count == Int(cases["googleFontsCount"]?.numberValue ?? 0))
    #expect(GoogleFontList.families.first == GoogleFontList.Family(name: "Roboto", category: .sansSerif))
  }

  // MARK: Quartz 5.2's built-in fonts (measured on gui-test, 2026-11-22, decisions/phase-5-gleichstand.md)

  static func config52(theme: [(String, JSONValue)], fonts: JSONValue? = nil, plugins: [PluginEntry] = []) -> QuartzConfig {
    var config = QuartzConfig(plugins: plugins)
    config.theme = JSONObject(theme)
    if let fonts { config.configuration["fonts"] = fonts }
    return config
  }

  static let googleBlock = "/* --- QuartzControl:managed:google-fonts:start --- */\n/* --- QuartzControl:managed:google-fonts:end --- */"

  static func quartzFonts(_ enabled: Bool) -> PluginEntry {
    PluginEntry(object: JSONObject([("source", .string("@quartz-community/quartz-fonts")), ("enabled", .bool(enabled))]))
  }

  @Test func theBuiltInIsALoaderOn52Only() {
    // No entry, no configuration.fonts, Quartz's own fonts local: 5.2 links Google (148 pages).
    let local = Self.config52(theme: [("fontOrigin", .string("local"))])
    #expect(FontDelivery.loaders(local, .quartz52) == [FontDelivery.Loader(via: "builtin", mode: "google")])
    #expect(FontDelivery.callsGoogle(local, .quartz52))
    #expect(FontDelivery.loaders(local, .quartz51).isEmpty)
    // fontOrigin local loads nothing; selfHosted downloads at build.
    let builtinLocal = Self.config52(theme: [("fontOrigin", .string("local"))], fonts: .object(JSONObject([("fontOrigin", .string("local"))])))
    #expect(FontDelivery.loaders(builtinLocal, .quartz52).isEmpty)
    let selfHosted = Self.config52(theme: [("fontOrigin", .string("local"))], fonts: .object(JSONObject([("fontOrigin", .string("selfHosted"))])))
    #expect(FontDelivery.loaders(selfHosted, .quartz52) == [FontDelivery.Loader(via: "builtin", mode: "selfHosted")])
    // A disabled quartz-fonts entry turns it off (gui-test: no file named Google).
    let entryOff = Self.config52(theme: [("fontOrigin", .string("local"))], plugins: [Self.quartzFonts(false)])
    #expect(FontDelivery.loaders(entryOff, .quartz52).isEmpty)
    // An enabled entry is the built-in's on 5.2, the plugin's on 5.1.
    let entryOn = Self.config52(theme: [("fontOrigin", .string("local"))], plugins: [Self.quartzFonts(true)])
    #expect(FontDelivery.loaders(entryOn, .quartz52) == [FontDelivery.Loader(via: "builtin", mode: "google")])
    #expect(FontDelivery.loaders(entryOn, .quartz51) == [FontDelivery.Loader(via: "plugin", mode: "google")])
  }

  static var quartz542: QuartzFeatures {
    var features = QuartzFeatures.quartz521
    features.version = "5.4.2"
    features.fontsFollowTheme = true
    return features
  }

  /// Quartz 5.4.2 (#2741): while the built-in is on it is the one loader of Quartz's own, its unset
  /// origin following `theme` (`fontOriginOf`, read in builtins/fonts.ts, Head.tsx and
  /// componentResources.ts of the 5.4.2 release).
  @Test func onQuartz542TheBuiltInFollowsTheThemeAndLoadsAlone() {
    let googleLinked = Self.config52(theme: [("fontOrigin", .string("googleFonts")), ("cdnCaching", .bool(true))])
    #expect(FontDelivery.loaders(googleLinked, Self.quartz542) == [FontDelivery.Loader(via: "builtin", mode: "google")])
    // Counter-check: 5.2 to 5.4.1 has core and the built-in link Google both.
    #expect(FontDelivery.loaders(googleLinked, .quartz52) == [FontDelivery.Loader(via: "core", mode: "google"),
                                                              FontDelivery.Loader(via: "builtin", mode: "google")])
    // `local` on the theme: the built-in loads nothing (5.2 linked Google, 148 pages).
    let local = Self.config52(theme: [("fontOrigin", .string("local"))])
    #expect(FontDelivery.loaders(local, Self.quartz542).isEmpty)
    #expect(!FontDelivery.callsGoogle(local, Self.quartz542))
    // `cdnCaching: false`: the built-in downloads at build time, core does not, so no base URL is needed.
    let download = Self.config52(theme: [("fontOrigin", .string("googleFonts")), ("cdnCaching", .bool(false))])
    #expect(FontDelivery.loaders(download, Self.quartz542) == [FontDelivery.Loader(via: "builtin", mode: "selfHosted")])
    #expect(!FontDelivery.coreDownloadsGoogleFonts(download, Self.quartz542))
    #expect(FontDelivery.coreDownloadsGoogleFonts(download, .quartz52))
    // The built-in's own origin wins; turned off, core loads as before.
    let own = Self.config52(theme: [("fontOrigin", .string("local"))], fonts: .object(JSONObject([("fontOrigin", .string("selfHosted"))])))
    #expect(FontDelivery.loaders(own, Self.quartz542) == [FontDelivery.Loader(via: "builtin", mode: "selfHosted")])
    let off = Self.config52(theme: [("fontOrigin", .string("googleFonts")), ("cdnCaching", .bool(false))],
                            fonts: .object(JSONObject([("enabled", .bool(false))])))
    #expect(FontDelivery.loaders(off, Self.quartz542) == [FontDelivery.Loader(via: "core", mode: "selfHosted")])
    #expect(FontDelivery.coreDownloadsGoogleFonts(off, Self.quartz542))
  }

  @Test func builtinOriginIsFontOriginOf() {
    let cases: [(JSONObject, JSONObject, String)] = [
      (JSONObject(), JSONObject(), "googleFonts"),
      (JSONObject(), JSONObject([("fontOrigin", .string("local"))]), "local"),
      (JSONObject(), JSONObject([("cdnCaching", .bool(false))]), "selfHosted"),
      (JSONObject(), JSONObject([("fontOrigin", .string("local")), ("cdnCaching", .bool(false))]), "local"),
      (JSONObject([("fontOrigin", .string("googleFonts"))]), JSONObject([("fontOrigin", .string("local"))]), "googleFonts"),
    ]
    for (options, theme, origin) in cases {
      #expect(FontDelivery.builtinOrigin(options: options, theme: theme, features: Self.quartz542) == origin, "\(theme)")
    }
    // Before 5.4.2 the built-in reads only its own option.
    #expect(FontDelivery.builtinOrigin(options: JSONObject(), theme: JSONObject([("fontOrigin", .string("local"))]), features: .quartz52) == "googleFonts")
  }

  /// Built without a base URL on the 5.2 copy of gui-test (2026-11-22): core throws for Google
  /// with `cdnCaching` false or missing, builds with it true, with `local` and without a fontOrigin.
  @Test func onlyCoresOwnDownloadNeedsTheBaseUrl() {
    let google = { (caching: JSONValue?) in
      Self.config52(theme: [("fontOrigin", .string("googleFonts"))] + (caching.map { [("cdnCaching", $0)] } ?? []))
    }
    #expect(FontDelivery.coreDownloadsGoogleFonts(google(.bool(false))))
    #expect(FontDelivery.coreDownloadsGoogleFonts(google(nil)))
    #expect(!FontDelivery.coreDownloadsGoogleFonts(google(.bool(true))))
    #expect(!FontDelivery.coreDownloadsGoogleFonts(Self.config52(theme: [("fontOrigin", .string("local"))])))
    #expect(!FontDelivery.coreDownloadsGoogleFonts(Self.config52(theme: [("cdnCaching", .bool(false))])))
    // The plugin serving its own files is no reason any more (quartz-fonts 1.0.1).
    var plugin = Self.quartzFonts(true)
    plugin.object["options"] = .object(JSONObject([("fontOrigin", .string("selfHosted"))]))
    #expect(!FontDelivery.coreDownloadsGoogleFonts(Self.config52(theme: [("fontOrigin", .string("local"))], plugins: [plugin])))
    // QuartzHub's "served locally" is that pair only in the draft; saved, it is `local`.
    let served = FontDelivery.withSelfHostedFonts(google(.bool(true)), true, .quartz52)
    #expect(FontDelivery.coreDownloadsGoogleFonts(served))
    #expect(!FontDelivery.coreDownloadsGoogleFonts(FontDelivery.persist(served)))
  }

  /// Quartz reads `cdnCaching` by truthiness: missing, Google is downloaded at build time, not
  /// linked (the build without a base URL threw, 2026-11-22). QuartzControl showed it as linked.
  @Test func aMissingCdnCachingIsQuartzDownloading() {
    let google = { (caching: JSONValue?) in
      Self.config52(theme: [("fontOrigin", .string("googleFonts"))] + (caching.map { [("cdnCaching", $0)] } ?? []))
    }
    let missing = google(nil)
    #expect(FontDelivery.loaders(missing) == [FontDelivery.Loader(via: "core", mode: "google")], "QuartzControl's answer, kept")
    let read = FontDelivery.themeFontsAsQuartzReadsIt(missing)
    #expect(read.theme["cdnCaching"] == .bool(false))
    #expect(FontDelivery.loaders(read) == [FontDelivery.Loader(via: "core", mode: "selfHosted")])
    #expect(!FontDelivery.callsGoogle(read))
    #expect(FontDelivery.fetchesGoogleFonts(read))
    #expect(FontDelivery.persist(read).theme["fontOrigin"] == .string("local"))
    // Another value by its truthiness; a Boolean and another origin stay as they are.
    #expect(FontDelivery.themeFontsAsQuartzReadsIt(google(.string("yes"))).theme["cdnCaching"] == .bool(true))
    #expect(FontDelivery.themeFontsAsQuartzReadsIt(google(.number(0))).theme["cdnCaching"] == .bool(false))
    #expect(FontDelivery.themeFontsAsQuartzReadsIt(google(.bool(true))) == google(.bool(true)))
    let local = Self.config52(theme: [("fontOrigin", .string("local"))])
    #expect(FontDelivery.themeFontsAsQuartzReadsIt(local) == local)
  }

  /// A missing `fontOrigin` loads nothing from Quartz, as `local` (built on the 5.2 copy of
  /// gui-test, 2026-11-22: no page or stylesheet named Google; with `googleFonts` 148 did).
  @Test func aMissingFontOriginIsLocal() {
    let noOrigin = Self.config52(theme: [("cdnCaching", .bool(true))])
    #expect(FontDelivery.loaders(noOrigin) == [FontDelivery.Loader(via: "core", mode: "google")], "QuartzControl's answer, kept")
    let read = FontDelivery.themeFontsAsQuartzReadsIt(noOrigin)
    #expect(read.theme["fontOrigin"] == .string("local"))
    #expect(read.theme["cdnCaching"] == .bool(true))
    #expect(FontDelivery.loaders(read).isEmpty)
    #expect(!FontDelivery.coreDownloadsGoogleFonts(read))
    // With QuartzHub's block it is QuartzHub serving them, as `local` is.
    #expect(FontDelivery.fetchesGoogleFonts(FontDelivery.present(read, scss: Self.googleBlock)))
    // Another origin stays, `selfHosted` included (Quartz's core loads nothing for it either).
    let selfHosted = Self.config52(theme: [("fontOrigin", .string("selfHosted"))])
    #expect(FontDelivery.themeFontsAsQuartzReadsIt(selfHosted) == selfHosted)
  }

  @Test func servingLocallyTurnsTheBuiltInToLocal() {
    // The page's draft spelling of "served by QuartzHub": Google with cdnCaching false.
    let draft = Self.config52(theme: [("fontOrigin", .string("googleFonts"))])
    let on = FontDelivery.withSelfHostedFonts(draft, true, .quartz52)
    #expect(on.configuration["fonts"] == .object(JSONObject([("fontOrigin", .string("local"))])))
    #expect(!FontDelivery.callsGoogle(on, .quartz52))
    #expect(FontDelivery.loaders(on, .quartz52) == [FontDelivery.Loader(via: "core", mode: "selfHosted")])
    let persisted = FontDelivery.persist(on)
    #expect(persisted.theme["fontOrigin"] == .string("local"))
    #expect(persisted.configuration["fonts"]?["fontOrigin"] == .string("local"))
    // Back: the key goes, the other options stay.
    var withOptions = on
    withOptions.configuration["fonts"] = .object(JSONObject([("fontOrigin", .string("local")), ("h1", .string("Lora"))]))
    let off = FontDelivery.withSelfHostedFonts(withOptions, false, .quartz52)
    #expect(off.configuration["fonts"] == .object(JSONObject([("h1", .string("Lora"))])))
    #expect(FontDelivery.withSelfHostedFonts(on, false, .quartz52).configuration["fonts"] == nil)
    // Someone else's selfHosted stays when QuartzHub turns its own off.
    let theirs = Self.config52(theme: [], fonts: .object(JSONObject([("fontOrigin", .string("selfHosted"))])))
    #expect(FontDelivery.withSelfHostedFonts(theirs, false, .quartz52).configuration["fonts"] == theirs.configuration["fonts"])
    // `fonts: false` keeps its meaning.
    let disabled = Self.config52(theme: [], fonts: .bool(false))
    #expect(FontDelivery.withSelfHostedFonts(disabled, true, .quartz52).configuration["fonts"]
            == .object(JSONObject([("enabled", .bool(false)), ("fontOrigin", .string("local"))])))
  }

  @Test func fontsOffByAnOldEntryOnlyAreTurnedOnAsTheSiteWas() {
    let typography = JSONValue.object(JSONObject([("header", .string("Noto Sans")), ("body", .string("Noto Serif")), ("code", .string("Noto Sans Mono"))]))
    // 00_test before plugin doctor: the template's entry off, configuration.fonts without `enabled`.
    let before = Self.config52(theme: [("fontOrigin", .string("local")), ("typography", typography)],
                               fonts: .object(JSONObject([("fontOrigin", .string("local"))])), plugins: [Self.quartzFonts(false)])
    #expect(FontDelivery.fontsOffOnlyByOldEntry(before, .quartz52))
    #expect(!FontDelivery.fontsOffOnlyByOldEntry(before, .quartz51))
    // Off in the configuration, or on: not the entry's doing.
    var ownOff = before
    ownOff.configuration["fonts"] = .object(JSONObject([("fontOrigin", .string("local")), ("enabled", .bool(false))]))
    #expect(!FontDelivery.fontsOffOnlyByOldEntry(ownOff, .quartz52))
    #expect(!FontDelivery.fontsOffOnlyByOldEntry(Self.config52(theme: [], plugins: [Self.quartzFonts(true)]), .quartz52))
    #expect(!FontDelivery.fontsOffOnlyByOldEntry(Self.config52(theme: []), .quartz52))

    // After the move (doctor wrote `enabled: false`, the entry is gone): on, the body font as interface font.
    let moved = Self.config52(theme: [("fontOrigin", .string("local")), ("typography", typography)],
                              fonts: .object(JSONObject([("fontOrigin", .string("local")), ("enabled", .bool(false))])))
    let on = FontDelivery.withFontsOnAsBefore(moved)
    #expect(on.configuration["fonts"] == .object(JSONObject([("fontOrigin", .string("local")), ("enabled", .bool(true)),
                                                             ("interface", .string("Noto Serif"))])))
    #expect(FontDelivery.fontsBuiltin(on, .quartz52)?.enabled == true)
    #expect(!FontDelivery.callsGoogle(on, .quartz52))
    // An interface font someone set stays.
    var own = moved
    own.configuration["fonts"] = .object(JSONObject([("enabled", .bool(false)), ("interface", .string("Inter"))]))
    #expect(FontDelivery.withFontsOnAsBefore(own).configuration["fonts"]?["interface"] == .string("Inter"))
    // A theme that brings its fonts keeps them; one with its fonts off does not count.
    let theme = { (themeFonts: Bool) in
      PluginEntry(object: JSONObject([("source", .string("@quartz-themes/core")), ("enabled", .bool(true)),
                                      ("options", .object(JSONObject([("theme", .string("minimal")), ("themeFonts", .bool(themeFonts))])))]))
    }
    var themed = moved
    themed.plugins = [theme(true)]
    #expect(FontDelivery.withFontsOnAsBefore(themed).configuration["fonts"]?["interface"] == nil)
    themed.plugins = [theme(false)]
    #expect(FontDelivery.withFontsOnAsBefore(themed).configuration["fonts"]?["interface"] == .string("Noto Serif"))
    // With the theme's fonts turned off for Quartz, the theme does not count either.
    themed.plugins = [theme(true)]
    themed.configuration["fonts"] = .object(JSONObject([("enabled", .bool(false)), ("useThemeFonts", .bool(false))]))
    #expect(FontDelivery.withFontsOnAsBefore(themed).configuration["fonts"]?["interface"] == .string("Noto Serif"))
  }

  /// core 2 loaded a theme's fonts from unpkg; core 3 puts them into the site.
  @Test func aCore3ThemesFontsAreTheSites() {
    let theme = { (themeFonts: Bool) in
      PluginEntry(object: JSONObject([("source", .string("@quartz-themes/core")), ("enabled", .bool(true)),
                                      ("options", .object(JSONObject([("theme", .string("Catppuccin")), ("themeFonts", .bool(themeFonts))])))]))
    }
    let local = [("fontOrigin", JSONValue.string("local"))]
    let fontsLocal = JSONValue.object(JSONObject([("enabled", .bool(true)), ("fontOrigin", .string("local"))]))
    let on = Self.config52(theme: local, fonts: fontsLocal, plugins: [theme(true)])
    #expect(FontDelivery.loaders(on, .quartz521) == [FontDelivery.Loader(via: "theme", mode: "local")])
    #expect(FontDelivery.loaders(on, .quartz52) == [FontDelivery.Loader(via: "theme", mode: "cdn")])
    #expect(!FontDelivery.callsGoogle(on, .quartz521))
    #expect(FontDelivery.loaders(Self.config52(theme: local, fonts: fontsLocal, plugins: [theme(false)]), .quartz521).isEmpty)
  }

  @Test func aLocalProjectKeepsTheBuiltInLocalWhereverItsConfigCameFrom() throws {
    // The demo project after its core update and plugin doctor's move: fonts {enabled: false}.
    let moved = Self.config52(theme: [("fontOrigin", .string("local"))], fonts: .object(JSONObject([("enabled", .bool(false))])))
    let kept = try #require(FontDelivery.withLocalBuiltinOrigin(moved, .quartz52))
    #expect(kept.configuration["fonts"] == .object(JSONObject([("enabled", .bool(false)), ("fontOrigin", .string("local"))])))
    // Turned on, it loads nothing from Google; without the key it linked Google.
    var on = kept
    on.configuration["fonts"] = .object(JSONObject([("enabled", .bool(true)), ("fontOrigin", .string("local"))]))
    #expect(!FontDelivery.callsGoogle(on, .quartz52))
    var onWithout = moved
    onWithout.configuration["fonts"] = .object(JSONObject([("enabled", .bool(true))]))
    #expect(FontDelivery.callsGoogle(onWithout, .quartz52))
    // No configuration.fonts at all (a core update without an entry).
    let none = Self.config52(theme: [("fontOrigin", .string("local"))])
    #expect(FontDelivery.withLocalBuiltinOrigin(none, .quartz52)?.configuration["fonts"] == .object(JSONObject([("fontOrigin", .string("local"))])))
    // Nothing to do: on 5.1, with Google, with an origin someone wrote, with the key already there.
    #expect(FontDelivery.withLocalBuiltinOrigin(none, .quartz51) == nil)
    #expect(FontDelivery.withLocalBuiltinOrigin(Self.config52(theme: [("fontOrigin", .string("googleFonts"))]), .quartz52) == nil)
    #expect(FontDelivery.withLocalBuiltinOrigin(Self.config52(theme: []), .quartz52) == nil)
    let theirs = Self.config52(theme: [("fontOrigin", .string("local"))], fonts: .object(JSONObject([("fontOrigin", .string("selfHosted"))])))
    #expect(FontDelivery.withLocalBuiltinOrigin(theirs, .quartz52) == nil)
    #expect(FontDelivery.withLocalBuiltinOrigin(kept, .quartz52) == nil)
  }

  @Test func theFontSourcePickerSetsTheBuiltInsToo() {
    let draft = Self.config52(theme: [("fontOrigin", .string("googleFonts"))])
    let local = FontDelivery.withCoreFontOrigin(draft, "local")
    #expect(local.theme["fontOrigin"] == .string("local"))
    #expect(local.configuration["fonts"]?["fontOrigin"] == .string("local"))
    #expect(FontDelivery.loaders(local, .quartz52).isEmpty)
    let google = FontDelivery.withCoreFontOrigin(local, "googleFonts")
    #expect(google.configuration["fonts"] == nil)
  }

  @Test func theHeadingFixIsForThePluginOnly() {
    let theme = PluginEntry(object: JSONObject([("source", .string("@quartz-themes/core")), ("enabled", .bool(true))]))
    let config = QuartzConfig(plugins: [Self.quartzFonts(true), theme])
    #expect(FontDelivery.headingFontFix.appliesTo(config, .quartz51))
    #expect(!FontDelivery.headingFontFix.appliesTo(config, .quartz52), "5.2 leaves a theme's headings alone")
  }

  /// `activeThemeIdOf` of the Styles page: the first theme plugin decides, on or off.
  @Test func activeThemeId() {
    func config(_ plugins: [(String, Bool, JSONValue?)]) -> QuartzConfig {
      QuartzConfig(plugins: plugins.map { source, enabled, theme in
        var object = JSONObject([("source", .string(source)), ("enabled", .bool(enabled))])
        if let theme { object["options"] = .object(JSONObject([("theme", theme)])) }
        return PluginEntry(object: object)
      })
    }
    #expect(FontDelivery.activeThemeId(config([("@quartz-themes/minimal", true, .string("minimal"))])) == "minimal")
    #expect(FontDelivery.activeThemeId(config([("@quartz-themes/minimal", false, .string("minimal")), ("@quartz-themes/b", true, .string("b"))])) == nil)
    #expect(FontDelivery.activeThemeId(config([("@quartz-themes/minimal", true, .number(3))])) == nil)
    #expect(FontDelivery.activeThemeId(config([("@quartz-themes/minimal", true, nil)])) == nil)
    #expect(FontDelivery.activeThemeId(config([("other", true, .string("x"))])) == nil)
  }

  // MARK: Quartz 5.2's own font fields

  @Test func theBuiltInsOwnFieldsAreFetchedWithTheTypography() {
    let typography: JSONValue = .object(JSONObject([("header", .string("Noto Sans"))]))
    let fonts: JSONValue = .object(JSONObject([("fontOrigin", .string("local")), ("interface", .string("Inter")),
                                               ("h1", .object(JSONObject([("name", .string("Lora")), ("weights", .array([.number(500)]))])))]))
    let config = Self.config52(theme: [("typography", typography)], fonts: fonts)
    let fetched = FontDelivery.fetchedTypography(config, .quartz52)
    #expect(fetched.keys == ["header", "interface", "h1"])
    #expect(GoogleFontRequest.css2Url(fetched)
            == "https://fonts.googleapis.com/css2?family=Noto+Sans:wght@400;700&family=Inter:wght@400;600&family=Lora:wght@500&display=swap")
    // 5.1 has no such fields, and with the built-in off Quartz ignores them.
    #expect(FontDelivery.fetchedTypography(config, .quartz51).keys == ["header"])
    var offFonts = fonts.objectValue!
    offFonts["enabled"] = .bool(false)
    let off = Self.config52(theme: [("typography", typography)], fonts: .object(offFonts))
    #expect(FontDelivery.fetchedTypography(off, .quartz52).keys == ["header"])
    let entryOff = Self.config52(theme: [("typography", typography)], plugins: [Self.quartzFonts(false)])
    #expect(FontDelivery.builtinFont(entryOff, .quartz52, "h1") == nil)
    // An enabled entry's options are the built-in's.
    var entryOn = Self.quartzFonts(true)
    entryOn.object["options"] = .object(JSONObject([("h2", .string("Merriweather"))]))
    #expect(FontDelivery.builtinFont(Self.config52(theme: [], plugins: [entryOn]), .quartz52, "h2") == .string("Merriweather"))
  }

  @Test func aFamilyOfTheBuiltInsFieldsIsMissingUntilFetched() {
    // Held by the project (the draft's spelling), the h1 font has no rule yet.
    let config = Self.config52(theme: [("fontOrigin", .string("googleFonts")), ("cdnCaching", .bool(false)),
                                       ("typography", .object(JSONObject([("header", .string("Noto Sans"))])))],
                               fonts: .object(JSONObject([("fontOrigin", .string("local")), ("h1", .string("Lora"))])))
    let noto = SiteFonts.Face(family: "Noto Sans", weight: "400", style: "normal", origin: "project", source: "x")
    #expect(FontDelivery.buildState(config, faces: [noto], built: true, features: .quartz52) == .notFetched(["Lora"]))
    #expect(FontDelivery.buildState(config, faces: [noto], built: true, features: .quartz51) == nil)
  }

  @Test func theBuiltInsFieldsAreWrittenUnderConfigurationFonts() {
    let none = Self.config52(theme: [])
    let set = FontDelivery.withBuiltinFont(none, "h1", "Lora")
    #expect(set.configuration["fonts"] == .object(JSONObject([("h1", .string("Lora"))])))
    // An object keeps its weights; an empty name takes the key and an empty object out.
    let object = Self.config52(theme: [], fonts: .object(JSONObject([("h2", .object(JSONObject([("name", .string("A")), ("weights", .array([.number(500)]))])))])))
    #expect(FontDelivery.withBuiltinFont(object, "h2", "B").configuration["fonts"]?["h2"]
            == .object(JSONObject([("name", .string("B")), ("weights", .array([.number(500)]))])))
    #expect(FontDelivery.withBuiltinFont(set, "h1", " ").configuration["fonts"] == nil)
    // Other options stay, and `fonts: true` keeps its meaning.
    let local = Self.config52(theme: [], fonts: .object(JSONObject([("fontOrigin", .string("local")), ("h1", .string("Lora"))])))
    #expect(FontDelivery.withBuiltinFont(local, "h1", "").configuration["fonts"] == .object(JSONObject([("fontOrigin", .string("local"))])))
    #expect(FontDelivery.withBuiltinFont(Self.config52(theme: [], fonts: .bool(true)), "interface", "Inter").configuration["fonts"]
            == .object(JSONObject([("enabled", .bool(true)), ("interface", .string("Inter"))])))
  }
}
