import Foundation

/// Components Quartz places without a `layout:` block. `buildLayoutForEntries` (plugins/loader/
/// config-loader.ts, since 2026-07) takes `layout.position ?? manifest.defaultPosition` and
/// `layout.priority ?? manifest.defaultPriority ?? 50`; QuartzHub's board, ported from QuartzControl,
/// knows only entries with a block (`LayoutEntries.components`) and so did not show these at all
/// while the site rendered them (decisions/quartz-fragen.md, A2). The board stays as measured; the
/// Layout page names them and writes Quartz's own placement as a block when asked.
///
/// The manifest is the package.json's `quartz.components`, its first component with a
/// `defaultPosition`, as `quartz plugin add` reads it when it writes the block itself
/// (cli/plugin-git-handlers.js). An entry stands in config order; at equal priority Quartz puts a
/// placed-by-manifest component after the configured ones, and a written block takes that back.
public enum LayoutDefaults {
  public struct Unplaced: Sendable, Equatable {
    /// Index in `plugins:`.
    public var index: Int
    public var name: String
    public var position: String
    public var priority: Double
  }

  /// Enabled entries without a layout block whose plugin declares a valid default position.
  /// `directories`: where Quartz puts each plugin (`PluginDirectories`).
  public static func unplaced(project: String, plugins: [PluginEntry], directories: PluginDirectories?) -> [Unplaced] {
    plugins.enumerated().compactMap { index, entry in
      guard entry.enabled, !LayoutEntries.hasLayout(entry), let source = PluginSource(entry.source),
            let dir = PluginSchemaReader.packageDirectory(project: project, source: source, directories: directories),
            case .ok(let package) = JSONStore.peek(NodePath.join(dir, "package.json")),
            let declared = defaultPlacement(package["quartz"]?["components"]) else { return nil }
      return Unplaced(index: index, name: entry.name, position: declared.position, priority: declared.priority)
    }
  }

  static func defaultPlacement(_ components: JSONValue?) -> (position: String, priority: Double)? {
    guard case .object(let map)? = components else { return nil }
    for key in map.keys {
      guard case .string(let position)? = map[key]?["defaultPosition"], LayoutEntries.positions.contains(position) else { continue }
      var priority = 50.0
      if case .number(let given)? = map[key]?["defaultPriority"], given.isFinite { priority = given }
      return (position, priority)
    }
    return nil
  }

  /// The entries with Quartz's placement written as their block.
  public static func adopt(_ plugins: [PluginEntry], _ unplaced: [Unplaced]) -> [PluginEntry] {
    var next = plugins
    for item in unplaced where next.indices.contains(item.index) && !LayoutEntries.hasLayout(next[item.index]) {
      next[item.index].object["layout"] = .object(JSONObject([("position", .string(item.position)), ("priority", .number(item.priority))]))
    }
    return next
  }
}
