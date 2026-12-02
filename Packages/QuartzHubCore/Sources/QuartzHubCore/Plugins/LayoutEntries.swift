import Foundation

/// The component entries of `plugins:` as the layout board orders them (QuartzControl's
/// `routes/LayoutEditor/utils.ts`, the part the plugin editors share with the board; measured
/// against it in NavigationsTests). The Layout page adds the rest.
///
/// Priorities are numbers in every config QuartzHub and QuartzControl write. One that is missing
/// or not a number made QuartzControl's sort comparator answer NaN, which a stable sort reads as
/// "equal", and the order then depends on the sort algorithm; here such an entry keeps its place
/// among its equals too, but that order is not measured.
public enum LayoutEntries {
  public static let positions = ["header", "left", "right", "beforeBody", "afterBody", "footer"]

  /// `getLayout`: the entry's `layout` block, if it has one.
  public static func layout(_ entry: PluginEntry) -> JSONObject? {
    entry.object["layout"]?.objectValue
  }

  /// Whether QuartzControl's `getLayout` found a block: any object, a list too (`typeof` says
  /// "object" for both). A list has no position and stands in no position's list.
  public static func hasLayout(_ entry: PluginEntry) -> Bool {
    switch entry.object["layout"] {
    case .object?, .array?: true
    default: false
    }
  }

  /// `componentItems`: the entries with a layout block, with their index in `plugins:`.
  public static func components(_ plugins: [PluginEntry]) -> [(plugin: PluginEntry, index: Int)] {
    plugins.enumerated().compactMap { index, plugin in hasLayout(plugin) ? (plugin, index) : nil }
  }

  static func priority(_ entry: PluginEntry) -> Double {
    JS.toNumber(layout(entry)?["priority"])
  }

  /// `buildPositionMap`: each position's entries by priority, as Quartz's config loader sorts them.
  public static func positionMap(_ plugins: [PluginEntry]) -> [String: [Int]] {
    let items = components(plugins)
    var map: [String: [Int]] = [:]
    for position in positions {
      let here = items.filter { layout($0.plugin)?["position"] == .string(position) }
      map[position] = here.enumerated().sorted { a, b in
        let d = priority(a.element.plugin) - priority(b.element.plugin)
        return d.isNaN || d == 0 ? a.offset < b.offset : d < 0
      }.map(\.element.index)
    }
    return map
  }

  /// `duplicateRanks`: each component's 1-based rank among the components of its name.
  public static func duplicateRanks(_ plugins: [PluginEntry]) -> [Int: Int] {
    var seen: [String: Int] = [:]
    var ranks: [Int: Int] = [:]
    for (plugin, index) in components(plugins) {
      let rank = (seen[plugin.name] ?? 0) + 1
      seen[plugin.name] = rank
      ranks[index] = rank
    }
    return ranks
  }

  /// `componentRef`: what the Layout page remembers as selected, the name with its rank.
  public static func componentRef(_ plugins: [PluginEntry], _ index: Int) -> (name: String, occurrence: Int)? {
    guard plugins.indices.contains(index), hasLayout(plugins[index]) else { return nil }
    return (plugins[index].name, duplicateRanks(plugins)[index] ?? 1)
  }

  /// `placeComponent`: the entry at `index` moved into `position` (at `insertIndex`, else at the
  /// end), every position it left and the one it joined renumbered in steps of ten. `group`: a
  /// group's name makes it a member, `.some(nil)` takes it out of any group, nil leaves the group
  /// alone. An entry in no position's list simply joins; one without a layout block is left as it is.
  /// `positions` are the lists as the board shows them (`LayoutBoard.boardPositions`, without the
  /// parked entries); nil takes every component's.
  public static func place(_ plugins: [PluginEntry], index: Int, position: String, insertIndex: Int? = nil,
                           group: String?? = nil, positions given: [String: [Int]]? = nil) -> [PluginEntry] {
    let positions = given ?? positionMap(plugins)
    var next = positions
    var touched = [position]
    for pos in Self.positions where positions[pos]?.contains(index) == true {
      next[pos] = positions[pos]?.filter { $0 != index }
      if !touched.contains(pos) { touched.append(pos) }
    }
    var target = next[position] ?? []
    let wanted = insertIndex ?? target.count
    // `splice(Math.min(i, length), 0, x)`: a negative start counts from the end.
    let at = wanted < 0 ? max(target.count + wanted, 0) : min(wanted, target.count)
    target.insert(index, at: at)
    next[position] = target
    var renumbered: [Int: (position: String, priority: Double)] = [:]
    for pos in touched {
      for (i, entry) in (next[pos] ?? []).enumerated() { renumbered[entry] = (pos, Double((i + 1) * 10)) }
    }
    return plugins.enumerated().map { i, plugin in
      guard let update = renumbered[i], truthy(plugin.object["layout"]) else { return plugin }
      var layout = LayoutBoxes.spread(plugin.object["layout"])
      layout["position"] = .string(update.position)
      layout["priority"] = .number(update.priority)
      if i == index, let group {
        layout["group"] = group.map(JSONValue.string)
      }
      var object = plugin.object
      object["layout"] = .object(layout)
      return PluginEntry(object: object)
    }
  }

  private static func truthy(_ value: JSONValue?) -> Bool {
    switch value {
    case nil, .null?, .bool(false)?, .number(0)?, .string("")?: false
    case .number(let n)?: !n.isNaN
    default: true
    }
  }

  /// `duplicateEntry`: a copy with its own layout. A navigation's `id` stays behind (two with the
  /// same one share element ids and their stored state), and a navigation or a box gets a class of
  /// its own. What a copy does not inherit is listed here and nowhere else.
  public static func duplicate(_ source: PluginEntry, layout: JSONObject, plugins: [PluginEntry], styled: Set<String> = []) -> PluginEntry {
    var object = source.object
    object["layout"] = .object(layout)
    if var options = source.object["options"]?.objectValue, options["id"] != nil,
       PluginSource(source.source)?.quartzName == NavigationVariants.plugin {
      options["id"] = nil
      object["options"] = .object(options)
    }
    return InstanceClass.withOwnForCopy(PluginEntry(object: object), source: source, plugins: plugins, styled: styled)
  }

  /// `duplicateAfter`: the copy right after the entry in its position, that position renumbered
  /// in steps of ten. The copy is appended to `plugins:`; nil for an entry without a layout or in
  /// a position the board does not know.
  public static func duplicateAfter(_ plugins: [PluginEntry], _ sourceIndex: Int, styled: Set<String> = [])
    -> (plugins: [PluginEntry], newIndex: Int)? {
    guard plugins.indices.contains(sourceIndex), let layout = layout(plugins[sourceIndex]),
          case .string(let position)? = layout["position"], let list = positionMap(plugins)[position] else { return nil }
    var order = list
    order.insert(-1, at: (list.firstIndex(of: sourceIndex) ?? -1) + 1)
    var priorities: [Int: Double] = [:]
    for (i, index) in order.enumerated() { priorities[index] = Double((i + 1) * 10) }
    var copyLayout = layout
    copyLayout["priority"] = .number(priorities[-1] ?? JS.toNumber(layout["priority"]) + 1)
    let copy = duplicate(plugins[sourceIndex], layout: copyLayout, plugins: plugins, styled: styled)
    let next = (plugins + [copy]).enumerated().map { i, plugin -> PluginEntry in
      guard let priority = priorities[i], var own = self.layout(plugin), own["position"] == .string(position) else { return plugin }
      own["priority"] = .number(priority)
      var object = plugin.object
      object["layout"] = .object(own)
      return PluginEntry(object: object)
    }
    return (next, plugins.count)
  }

  /// Entry `index` of `draft` (the Layout page's unsaved list) in `plugins` (the file): the entry
  /// with the same source and options, the n-th of its equals as in the draft. The Layout page
  /// changes placement, never options, so these two say which entry it is whether the draft was
  /// saved or discarded. nil when the file has no such entry (review 2026-11-17, M1: the draft's
  /// index was taken as the file's, and after a removed component and „Änderungen verwerfen“ the
  /// Plugins page selected the box after the one asked for).
  public static func counterpart(of index: Int, in draft: [PluginEntry], among plugins: [PluginEntry]) -> Int? {
    mark(of: index, in: draft).flatMap { find($0, among: plugins) }
  }

  /// What finds entry `index` again after the list changed elsewhere: its source, its options and
  /// which of its equals it is, as text for `@SceneStorage`. A selection kept as the n-th
  /// navigation or box showed another entry after one before it was removed on the Layout page
  /// (review 2026-11-17, nebenbei 6). nil for an index outside the list.
  public static func mark(of index: Int, in plugins: [PluginEntry]) -> String? {
    guard plugins.indices.contains(index) else { return nil }
    let entry = plugins[index]
    var mark = JSONObject()
    mark["source"] = entry.source
    mark["options"] = entry.object["options"]
    mark["nth"] = .number(Double(plugins[...index].filter { same($0, entry) }.count))
    return JSJSON.compact(.object(mark))
  }

  /// The entry `mark` names; nil when the list has no such entry (removed, or its options changed).
  public static func find(_ mark: String, among plugins: [PluginEntry]) -> Int? {
    guard let object = (try? JSJSON.parse(mark))?.objectValue, case .number(let nth)? = object["nth"], nth >= 1 else { return nil }
    var wanted = JSONObject()
    wanted["source"] = object["source"]
    wanted["options"] = object["options"]
    let entry = PluginEntry(object: wanted)
    let matches = plugins.indices.filter { same(plugins[$0], entry) }
    return matches.count >= Int(nth) ? matches[Int(nth) - 1] : nil
  }

  private static func same(_ a: PluginEntry, _ b: PluginEntry) -> Bool {
    a.source == b.source && a.object["options"] == b.object["options"]
  }
}
