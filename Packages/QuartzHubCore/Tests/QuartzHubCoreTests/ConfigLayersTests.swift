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
    return ConfigLayers.overlay(own: Self.own, before: before, after: after, base: Self.base, key: Self.key)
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
    let next = ConfigLayers.overlay(own: own, before: before, after: after, base: Self.base, key: Self.key)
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
    let next = ConfigLayers.overlay(own: Self.own, before: before, after: after, base: Self.base, key: Self.key)
    #expect(next["configuration"]?["pageTitle"] == nil, "\(JSJSON.compact(.object(next)))")

    after.configuration["pageTitle"] = .string("Neu")
    let typed = ConfigLayers.overlay(own: Self.own, before: before, after: after, base: Self.base, key: Self.key)
    #expect(typed["configuration"]?["pageTitle"] == .string("Neu"))
  }

  @Test func aNewPluginIsAppendedWhole() throws {
    let next = try save { config in
      config.plugins.append(PluginEntry(object: JSONObject([("source", .string("github:me/new")), ("enabled", .bool(true)),
                                                             ("name", .string("new"))])))
    }
    #expect(next["plugins"]?.arrayValue?.last == .object(JSONObject([("source", .string("github:me/new")), ("enabled", .bool(true))])))
  }
}
