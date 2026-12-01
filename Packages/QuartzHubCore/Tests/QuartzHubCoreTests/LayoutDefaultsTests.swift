import Foundation
import Testing
@testable import QuartzHubCore

/// Components without a layout block, placed by Quartz from their manifest (`buildLayoutForEntries`).
@Suite struct LayoutDefaultsTests {
  let scratch: HostPathTests.Scratch
  var project: String { scratch.path }

  init() throws {
    scratch = try HostPathTests.Scratch(umlaut: true)
  }

  func package(_ name: String, components: String) throws {
    let dir = "\(project)/node_modules/\(name)"
    try Posix.mkdirs(dir)
    try Posix.write("\(dir)/package.json", Data(#"{"name":"\#(name)","quartz":{"components":\#(components)}}"#.utf8))
  }

  func entry(_ source: String, enabled: Bool = true, layout: JSONValue? = nil) -> PluginEntry {
    var object = JSONObject([("name", .string(PluginEntry.derivedName(.string(source)) ?? "")), ("source", .string(source)), ("enabled", .bool(enabled))])
    if let layout { object["layout"] = layout }
    return PluginEntry(object: object)
  }

  @Test func quartzPlacesWhatHasNoBlock() throws {
    try package("@x/recent", components: #"{"RecentNotes":{"defaultPosition":"right","defaultPriority":40}}"#)
    try package("@x/nopriority", components: #"{"A":{"displayName":"A"},"B":{"defaultPosition":"left"}}"#)
    try package("@x/odd", components: #"{"A":{"defaultPosition":"sidebar"}}"#)
    try package("@x/none", components: #"{"A":{"displayName":"A"}}"#)
    let plugins = [
      entry("@x/recent"),
      entry("@x/nopriority"),
      entry("@x/odd"),
      entry("@x/none"),
      entry("@x/recent", enabled: false),
      entry("@x/recent", layout: .object(JSONObject([("position", .string("left")), ("priority", .number(5))]))),
    ]
    let found = LayoutDefaults.unplaced(project: project, plugins: plugins, directories: nil)
    #expect(found == [
      .init(index: 0, name: "recent", position: "right", priority: 40),
      .init(index: 1, name: "nopriority", position: "left", priority: 50),
    ])
    // Counter-check: the board knows only the entry with a block.
    #expect(LayoutEntries.components(plugins).map(\.index) == [5])
    let adopted = LayoutDefaults.adopt(plugins, found)
    #expect(LayoutEntries.components(adopted).map(\.index) == [0, 1, 5])
    #expect(LayoutEntries.positionMap(adopted)["right"] == [0])
    #expect(LayoutEntries.positionMap(adopted)["left"] == [5, 1])
    #expect(LayoutDefaults.unplaced(project: project, plugins: adopted, directories: nil).isEmpty)
  }
}
