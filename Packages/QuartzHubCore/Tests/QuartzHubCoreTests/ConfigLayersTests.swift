import Foundation
import Testing
@testable import QuartzHubCore

/// What a save writes into a config that `extends` another (`ConfigLayers.overlay`): only the
/// changes, into the file's own entries, as Quartz's plugin commands do. Match keys here are the
/// plugin's short name, as Quartz's `pluginMatchKey` gives them for these sources.
@Suite struct ConfigLayersTests {
  static func entry(_ source: String, enabled: Bool, options: JSONObject? = nil) -> JSONObject {
    var object = JSONObject([("source", .string(source)), ("enabled", .bool(enabled))])
    if let options { object["options"] = .object(options) }
    return object
  }

  static let base = JSONObject([
    ("configuration", .object(JSONObject([("pageTitle", .string("Quartz")), ("locale", .string("en-US")),
                                          ("theme", .object(JSONObject([("cdnCaching", .bool(true))])))]))),
    ("plugins", .array([.object(entry("@quartz-community/graph", enabled: true)),
                        .object(entry("@quartz-community/explorer", enabled: true, options: JSONObject([("folderDefaultState", .string("collapsed"))]))),
                        .object(entry("@quartz-community/darkmode", enabled: true))]))
  ])
  /// The file: graph off, an explorer option, no `enabled` on the explorer (inherited).
  static let own = JSONObject([
    ("extends", .string("default")),
    ("configuration", .object(JSONObject([("pageTitle", .string("Mein Garten"))]))),
    ("plugins", .array([.object(JSONObject([("source", .string("@quartz-community/graph")), ("enabled", .bool(false))])),
                        .object(JSONObject([("source", .string("@quartz-community/explorer")),
                                            ("options", .object(JSONObject([("folderDefaultState", .string("open"))])))]))]))
  ])
  static let effective = JSONObject([
    ("configuration", .object(JSONObject([("pageTitle", .string("Mein Garten")), ("locale", .string("en-US")),
                                          ("theme", .object(JSONObject([("cdnCaching", .bool(true))])))]))),
    ("plugins", .array([.object(entry("@quartz-community/graph", enabled: false)),
                        .object(entry("@quartz-community/explorer", enabled: true, options: JSONObject([("folderDefaultState", .string("open"))]))),
                        .object(entry("@quartz-community/darkmode", enabled: true))]))
  ])

  static func key(_ source: JSONValue?) -> String? {
    source?.stringValue.map { String($0.split(separator: "/").last ?? "") }
  }

  func save(_ change: (inout QuartzConfig) -> Void) throws -> JSONObject {
    let before = try ConfigFile.shape(Self.effective)
    var after = before
    change(&after)
    return try ConfigLayers.overlay(own: Self.own, before: before, after: after, base: Self.base, key: Self.key)
  }

  func index(_ config: QuartzConfig, _ name: String) -> Int { config.plugins.firstIndex { $0.name == name }! }

  @Test func anUnchangedSaveLeavesTheFileAsItIs() throws {
    let next = try save { _ in }
    #expect(ConfigLayers.same(.object(next), .object(Self.own)), "\(JSJSON.compact(.object(next)))")
  }

  @Test func aChangedValueGoesIntoTheFileAndOnlyThat() throws {
    let next = try save { config in
      config.configuration["locale"] = .string("de-DE")
      config.plugins[index(config, "graph")].enabled = true
    }
    #expect(next["configuration"]?["locale"] == .string("de-DE"))
    #expect(next["configuration"]?["pageTitle"] == .string("Mein Garten"))
    #expect(next["configuration"]?["theme"] == nil, "the theme did not change")
    let plugins = next["plugins"]?.arrayValue ?? []
    #expect(plugins.count == 2)
    #expect(plugins[0]["enabled"] == .bool(true))
    #expect(plugins[1]["enabled"] == nil, "the explorer's state stays inherited")
  }

  @Test func aRemovedValueIsNullWhereABaseSetsIt() throws {
    let next = try save { config in
      config.configuration["locale"] = nil
      config.configuration["pageTitle"] = nil
      config.configuration["analytics"] = .string("x")
    }
    #expect(next["configuration"]?["locale"] == .null)
    #expect(next["configuration"]?["pageTitle"] == .null, "own value gone, the base's reset")
    #expect(next["configuration"]?["analytics"] == .string("x"))
  }

  @Test func anInheritedPluginGetsAnEntryOfItsOwn() throws {
    let next = try save { config in
      config.plugins[index(config, "darkmode")].object["options"] = .object(JSONObject([("x", .number(1))]))
    }
    let plugins = next["plugins"]?.arrayValue ?? []
    #expect(plugins.count == 3)
    #expect(ConfigLayers.same(plugins[2], .object(JSONObject([("source", .string("@quartz-community/darkmode")),
                                                              ("options", .object(JSONObject([("x", .number(1))])))]))))
  }

  @Test func anOptionRemovedFromABasesPluginIsNull() throws {
    let next = try save { config in
      config.plugins[index(config, "explorer")].object["options"] = .object(JSONObject())
    }
    #expect(next["plugins"]?.arrayValue?[1]["options"]?["folderDefaultState"] == .null)
  }

  @Test func aBasesPluginIsSwitchedOffAndAnOwnPluginRemoved() throws {
    var effective = Self.effective
    effective["plugins"] = .array((effective["plugins"]?.arrayValue ?? []) + [.object(Self.entry("github:me/mine", enabled: true))])
    var own = Self.own
    own["plugins"] = .array((own["plugins"]?.arrayValue ?? []) + [.object(Self.entry("github:me/mine", enabled: true))])
    let before = try ConfigFile.shape(effective)
    var after = before
    after.plugins.removeAll { $0.name == "darkmode" || $0.name == "mine" }
    let next = try ConfigLayers.overlay(own: own, before: before, after: after, base: Self.base, key: Self.key)
    let plugins = next["plugins"]?.arrayValue ?? []
    #expect(!plugins.contains { $0["source"] == .string("github:me/mine") })
    #expect(plugins.contains { $0["source"] == .string("@quartz-community/darkmode") && $0["enabled"] == .bool(false) })
  }

  static var layers: ConfigLayers { ConfigLayers(own: own, effective: effective, base: base) }

  @Test func originSaysWhoSetsAValue() {
    #expect(Self.layers.origin(["pageTitle"]) == .own)
    #expect(Self.layers.origin(["locale"]) == .inherited)
    #expect(Self.layers.origin(["theme", "cdnCaching"]) == .inherited)
    #expect(Self.layers.origin(["analytics"]) == .unset)
    var reset = Self.layers
    reset.resets = [["pageTitle"]]
    #expect(reset.origin(["pageTitle"]) == .inherited, "a reset counts as gone")
  }

  /// "Zurücksetzen" puts the inherited value in the draft; the save takes the file's value out
  /// instead of writing the inherited one as its own. Typed over afterwards, the typed value stays.
  @Test func aResetTakesTheOwnValueOut() throws {
    let before = try ConfigFile.shape(Self.effective)
    var after = before
    after.layers = Self.layers
    after.configuration["pageTitle"] = .string("Quartz")
    after.layers?.resets = [["pageTitle"]]
    let next = try ConfigLayers.overlay(own: Self.own, before: before, after: after, base: Self.base, key: Self.key)
    #expect(next["configuration"]?["pageTitle"] == nil, "\(JSJSON.compact(.object(next)))")

    after.configuration["pageTitle"] = .string("Neu")
    let typed = try ConfigLayers.overlay(own: Self.own, before: before, after: after, base: Self.base, key: Self.key)
    #expect(typed["configuration"]?["pageTitle"] == .string("Neu"))
  }

  @Test func aNewPluginIsAppendedWhole() throws {
    let next = try save { config in
      config.plugins.append(PluginEntry(object: JSONObject([("source", .string("github:me/new")), ("enabled", .bool(true)),
                                                             ("name", .string("new"))])))
    }
    #expect(next["plugins"]?.arrayValue?.last == .object(JSONObject([("source", .string("github:me/new")), ("enabled", .bool(true))])))
  }

  // MARK: A plugin listed more than once

  static func nav(_ title: String, enabled: Bool? = true) -> JSONObject {
    var object = JSONObject([("source", .string("@quartz-community/navigations"))])
    if let enabled { object["enabled"] = .bool(enabled) }
    object["options"] = .object(JSONObject([("title", .string(title))]))
    return object
  }
  static let bare = JSONObject([("source", .string("@quartz-community/navigations"))])

  /// The file's plugin list after a save, with only navigations in play.
  func saved(own: [JSONObject], base: [JSONObject], merged: [JSONObject], _ change: (inout [PluginEntry]) -> Void) throws -> [JSONObject] {
    func config(_ plugins: [JSONObject]) -> JSONObject { JSONObject([("plugins", .array(plugins.map(JSONValue.object)))]) }
    let before = try ConfigFile.shape(config(merged))
    var after = before
    change(&after.plugins)
    let next = try ConfigLayers.overlay(own: config(own), before: before, after: after, base: config(base), key: Self.key)
    return next["plugins"]?.arrayValue?.compactMap(\.objectValue) ?? []
  }

  func title(_ text: String) -> JSONValue { .object(JSONObject([("title", .string(text))])) }

  func expect(_ plugins: [JSONObject], _ wanted: [JSONObject], _ comment: Comment, sourceLocation: SourceLocation = #_sourceLocation) {
    let list = { (entries: [JSONObject]) in JSJSON.compact(.array(entries.map(JSONValue.object))) }
    #expect(list(plugins) == list(wanted), comment, sourceLocation: sourceLocation)
  }

  /// From Quartz 5.6 on each entry is an instance. Until 2026-12-20 every save, also one of the page
  /// title, wrote the first entry's values over the second.
  @Test func furtherEntriesOfTheFileStayTheirOwn() throws {
    let own = [Self.nav("Eins"), Self.nav("Zwei"), Self.nav("Drei")]
    for base in [[], [Self.nav("Basis", enabled: false)]] {
      expect(try saved(own: own, base: base, merged: own) { _ in }, own, "unchanged")
      expect(try saved(own: own, base: base, merged: own) { $0[0].object["options"] = title("Neu") },
             [Self.nav("Neu"), own[1], own[2]], "the first")
      expect(try saved(own: own, base: base, merged: own) { $0[2].object["options"] = title("Neu") },
             [own[0], own[1], Self.nav("Neu")], "the last")
      expect(try saved(own: own, base: base, merged: own) { $0.remove(at: 1) }, [own[0], own[2]], "the second removed")
      expect(try saved(own: own, base: base, merged: own) { $0.append(PluginEntry(object: Self.nav("Vier"))) },
             own + [Self.nav("Vier")], "a fourth")
    }
    expect(try saved(own: own, base: [], merged: own) { $0.removeFirst() }, [own[1], own[2]], "the first removed")
    expect(try saved(own: own, base: [Self.nav("Basis")], merged: own) { $0.removeFirst() },
           [Self.nav("Eins", enabled: false), own[1], own[2]], "a base's is switched off")
  }

  /// The file's first entry merges into the base's: a further instance needs one before it.
  @Test func aFurtherInstanceOfABasesPluginGetsABareEntryBeforeIt() throws {
    let base = [Self.nav("Basis")]
    expect(try saved(own: [], base: base, merged: base) { $0.append(PluginEntry(object: Self.nav("Neu"))) },
           [Self.bare, Self.nav("Neu")], "only added")
    expect(try saved(own: [], base: base, merged: base) {
      $0.insert(PluginEntry(object: Self.nav("Neu")), at: 0)
      $0[1].enabled = false
    }, [Self.nav("Neu", enabled: nil), Self.nav("Basis", enabled: false)], "paired in their order: the first takes the new values")
  }

  /// Before Quartz 5.6 all entries merged into one, the last winning: a change goes to the last.
  @Test func entriesQuartzMergesAreChangedInTheLast() throws {
    let own = [Self.nav("Eins"), Self.nav("Zwei")]
    for base in [[], [Self.nav("Basis")]] {
      expect(try saved(own: own, base: base, merged: [own[1]]) { _ in }, own, "unchanged")
      expect(try saved(own: own, base: base, merged: [own[1]]) { $0[0].object["options"] = title("Neu") },
             [own[0], Self.nav("Neu")], "changed")
      var without = own[1]
      without["options"] = .object(JSONObject([("title", .null)]))
      expect(try saved(own: own, base: base, merged: [own[1]]) { $0[0].object["options"] = .object(JSONObject()) },
             [own[0], without], "an option taken out, set by the earlier entry too")
    }
    expect(try saved(own: own, base: [], merged: [own[1]]) { $0.removeAll() }, [], "removed")
  }

  @Test func aBasesFurtherEntryCannotBeChangedHere() throws {
    let base = [Self.nav("Eins"), Self.nav("Zwei")]
    expect(try saved(own: [], base: base, merged: base) { _ in }, [], "unchanged")
    expect(try saved(own: [], base: base, merged: base) { $0[0].enabled = false },
           [JSONObject([("source", Self.bare["source"]!), ("enabled", .bool(false))])], "the first")
    let refused = ConfigFile.Failure.extendsBaseEntry(name: "navigations")
    #expect(throws: refused) { try saved(own: [], base: base, merged: base) { $0[1].enabled = false } }
    #expect(throws: refused) { try saved(own: [], base: base, merged: base) { $0.removeLast() } }
  }

  @Test func onlyTheBasesInstanceIsInherited() throws {
    let own = [Self.nav("Eins"), Self.nav("Zwei")]
    let source = Self.bare["source"]!
    func layers(_ own: [JSONObject], _ base: [JSONObject]) -> ConfigLayers {
      let list = { (p: [JSONObject]) in JSONObject([("plugins", .array(p.map(JSONValue.object)))]) }
      return ConfigLayers(own: list(own), effective: JSONObject(), base: list(base), matchKeys: [ConfigLayers.sourceKey(source): "navigations"])
    }
    let plugins = own.map(PluginEntry.init)
    let mixed = layers(own, [Self.nav("Basis")])
    #expect([0, 1].map { mixed.isInherited(at: $0, in: plugins) } == [true, false])
    #expect([0, 1].map { mixed.hasOwnEntry(at: $0, in: plugins) } == [true, true])
    let based = layers([], own)
    #expect([0, 1].map { based.isInherited(at: $0, in: plugins) } == [true, true])
    #expect([0, 1].map { based.hasOwnEntry(at: $0, in: plugins) } == [false, false])
  }

  /// "Eigene Einstellungen entfernen" on the base's instance leaves the file's further one a further one.
  @Test func removingTheOwnSettingsKeepsAFurtherInstance() {
    let own = [Self.nav("Eins"), Self.nav("Zwei")].map(JSONValue.object)
    let matches = { (source: JSONValue?) in Self.key(source) == "navigations" }
    #expect(ConfigLayers.withoutOwnEntry(own, inBase: 1, inMerged: 2, matches: matches) == [.object(Self.bare), own[1]])
    #expect(ConfigLayers.withoutOwnEntry(own, inBase: 1, inMerged: 1, matches: matches) == [], "merged into one before 5.6")
    #expect(ConfigLayers.withoutOwnEntry([own[0]], inBase: 1, inMerged: 1, matches: matches) == [])
  }
}
