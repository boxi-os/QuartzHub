import Foundation

/// A `quartz.config.yaml` with `extends` (Quartz 5.3, stable since 5.4): the file holds only its
/// changes on top of other configs. QuartzHub read it as a whole config and saw 2 of 40 plugins, and a
/// save turned every missing `enabled` into `false`, which switched inherited plugins off
/// (decisions/quartz-fragen.md, A3).
///
/// Now `ConfigFile.read` hands the pages the configuration the build uses, merged by the project's
/// Quartz (`QuartzCall.extendsConfig`), with these layers attached; `ConfigFile.write` puts only what
/// a page changed into the file, as Quartz's own plugin commands do (`readConfigForEdit`,
/// `overlayEntryFor` in cli/plugin-git-handlers.js):
///
/// - `configuration` (with `theme`) and `layout`: a value that changed is written, even when it equals
///   the inherited one, so a new Quartz default does not change it silently; a value removed is `null`
///   where a base sets it (the plugin's or Quartz's default applies again), gone otherwise; what did
///   not change stays as the file has it.
/// - `plugins`: matched by Quartz's `pluginMatchKey`; a change goes to the file's entry for that
///   plugin, which is created as `{ source }` when needed; `options` and `layout` as above. A plugin
///   new to the merged list is appended whole. A plugin a base brings cannot be removed, only
///   switched off; one only the file has is removed from it.
/// - A plugin listed more than once (two navigations) is as many instances from Quartz 5.6 on: the
///   file's first entry merges into the base's first, each further one stands for itself. Before, all
///   of them merged into one (`PluginPlaces`). What the file cannot say is a `Failure`: a change to
///   the second entry of a base.
/// - The list order of a base stays (merging keeps it); moving entries changes nothing on the site.
public struct ConfigLayers: Equatable, Sendable {
  /// The file's value as read: its own changes, `extends` and `$schema` included.
  public var own: JSONObject
  /// The merged configuration the pages were handed, before any change.
  public var effective: JSONObject
  /// What the bases give without the file's own changes.
  public var base: JSONObject
  /// Quartz's match key per source (`ConfigLayers.sourceKey`).
  public var matchKeys: [String: String]
  /// Local files of the chain, `quartz.config.default.yaml` for `default` included.
  public var localFiles: [String]
  /// Bases fetched over https: read, not written by QuartzHub.
  public var remoteFiles: [String]
  /// Paths under `configuration` a page set back to the inherited value: the file's own value goes
  /// on save, as long as the page still shows the inherited one.
  public var resets: [[String]] = []

  public enum Origin: Sendable, Equatable {
    /// The file sets it.
    case own
    /// A base sets it.
    case inherited
    /// Neither: Quartz's or the plugin's default.
    case unset
  }

  /// Where a value under `configuration` comes from, as the file was read (a reset counts as gone).
  public func origin(_ path: [String]) -> Origin {
    if !resets.contains(path), Self.value(own["configuration"], path) != nil { return .own }
    return Self.value(base["configuration"], path) != nil ? .inherited : .unset
  }

  /// What the bases give for a path under `configuration`.
  public func inheritedValue(_ path: [String]) -> JSONValue? { Self.value(base["configuration"], path) }

  static func value(_ root: JSONValue?, _ path: [String]) -> JSONValue? {
    var node = root
    for key in path {
      guard case .object(let object)? = node else { return nil }
      node = object[key]
    }
    if case .null? = node { return nil }
    return node
  }

  /// `value` with `path` set to `new` (removed for nil), objects made on the way.
  public static func setting(_ path: [String], to new: JSONValue?, in value: JSONValue) -> JSONValue {
    guard let first = path.first else { return new ?? .null }
    var object = value.objectValue ?? JSONObject()
    if path.count == 1 {
      object[first] = new
    } else {
      object[first] = setting(Array(path.dropFirst()), to: new, in: object[first] ?? .object(JSONObject()))
    }
    return .object(object)
  }

  static func removing(_ path: [String], from value: JSONValue?) -> JSONValue? {
    guard let first = path.first, case .object(var object)? = value else { return value }
    if path.count == 1 {
      object[first] = nil
    } else if let inner = object[first] {
      object[first] = removing(Array(path.dropFirst()), from: inner)
    }
    return .object(object)
  }

  public init(own: JSONObject, effective: JSONObject, base: JSONObject, matchKeys: [String: String] = [:],
              localFiles: [String] = [], remoteFiles: [String] = []) {
    self.own = own
    self.effective = effective
    self.base = base
    self.matchKeys = matchKeys
    self.localFiles = localFiles
    self.remoteFiles = remoteFiles
  }

  static func sourceKey(_ source: JSONValue?) -> String { JSJSON.compact(source ?? .null) }

  public func matchKey(_ source: JSONValue?) -> String? { matchKeys[Self.sourceKey(source)] }

  /// Whether the file names a base at all; Quartz decides whether it counts (`configExtends`).
  static func mentionsExtends(_ file: JSONObject) -> Bool { file["extends"] != nil }

  /// Whether the file has an entry for the plugin at `index` of the merged list (its own options,
  /// state or layout).
  public func hasOwnEntry(at index: Int, in plugins: [PluginEntry]) -> Bool {
    guard let (key, place) = place(at: index, in: plugins) else { return false }
    let inBase = basePlugins.count { matchKey($0["source"]) == key }
    return place >= max(inBase, 1) || (place == 0 && ownPlugins.contains { matchKey($0["source"]) == key })
  }

  /// Whether a base brings the plugin at `index` of the merged list (it can then only be switched
  /// off). A further entry of the file for the same plugin is the file's alone.
  public func isInherited(at index: Int, in plugins: [PluginEntry]) -> Bool {
    guard let (key, place) = place(at: index, in: plugins) else { return false }
    return place < basePlugins.count { matchKey($0["source"]) == key }
  }

  /// The match key of the plugin at `index` and which of the entries with that key it is, from 0.
  private func place(at index: Int, in plugins: [PluginEntry]) -> (key: String, place: Int)? {
    guard plugins.indices.contains(index), let key = matchKey(plugins[index].source) else { return nil }
    return (key, plugins[..<index].count { matchKey($0.source) == key })
  }

  /// The bases for a sentence: Quartz's defaults for `quartz.config.default.yaml`, a file of the
  /// project by its path in it, anything else by its full path, then the https bases.
  public func baseNames(project: String) -> [String] {
    let real = ContentFolder.realPath(project) ?? project
    let local = localFiles.map { file -> String in
      for root in [project, real] where file.hasPrefix(root + "/") {
        let inside = String(file.dropFirst(root.count + 1))
        return inside == "quartz.config.default.yaml" ? L10n.t("config.extends.default") : inside
      }
      return file
    }
    return local + remoteFiles
  }

  var ownPlugins: [JSONObject] { own["plugins"]?.arrayValue?.compactMap(\.objectValue) ?? [] }
  var basePlugins: [JSONObject] { base["plugins"]?.arrayValue?.compactMap(\.objectValue) ?? [] }

  // MARK: write

  /// The file's new value: `own` (as the file is now) with the changes from `before` to `after`.
  /// `key` is Quartz's match key for a source, nil where Quartz could not name one.
  static func overlay(own: JSONObject, before: QuartzConfig, after: QuartzConfig, base: JSONObject,
                      key: (JSONValue?) -> String?) throws -> JSONObject {
    var next = own
    let baseConfiguration = base["configuration"]
    var beforeConfiguration = before.configuration
    beforeConfiguration["theme"] = before.theme.isEmpty ? nil : .object(before.theme)
    var afterConfiguration = after.configuration
    afterConfiguration["theme"] = after.theme.isEmpty ? nil : .object(after.theme)
    set(&next, "configuration", delta(own: own["configuration"], before: .object(beforeConfiguration),
                                      after: .object(afterConfiguration), base: baseConfiguration))
    // Back to inherited: the file's value goes where the page still shows what the bases give.
    for path in after.layers?.resets ?? [] where same(value(.object(afterConfiguration), path), value(baseConfiguration, path)) {
      if let configuration = next["configuration"] { next["configuration"] = removing(path, from: configuration) }
    }
    if before.layout != nil || after.layout != nil {
      set(&next, "layout", delta(own: own["layout"], before: before.layout.map(JSONValue.object),
                                 after: after.layout.map(JSONValue.object), base: base["layout"]))
    }
    let plugins = try pluginsOverlay(own: own["plugins"]?.arrayValue ?? [], before: before.plugins, after: after.plugins,
                                 base: base["plugins"]?.arrayValue?.compactMap(\.objectValue) ?? [], key: key)
    if !plugins.isEmpty || own["plugins"] != nil { next["plugins"] = .array(plugins) }
    return next
  }

  /// `.some(nil)` removes the key from the file.
  private static func set(_ object: inout JSONObject, _ key: String, _ value: JSONValue??) {
    switch value {
    case .none: break
    case .some(.none): object[key] = nil
    case .some(.some(let value)): object[key] = value
    }
  }

  static func same(_ a: JSONValue?, _ b: JSONValue?) -> Bool {
    switch (a, b) {
    case (nil, nil): true
    case (let a?, let b?): Array(JSJSON.compact(a).utf8) == Array(JSJSON.compact(b).utf8)
    default: false
    }
  }

  /// The file's value for one key after a change from `before` to `after` in the merged config:
  /// nil (outer) leaves the file as it is, `.some(nil)` removes the key, `.some(value)` writes it.
  static func delta(own: JSONValue?, before: JSONValue?, after: JSONValue?, base: JSONValue?) -> JSONValue?? {
    if same(before, after) { return .none }
    guard let after else { return .some(base == nil ? nil : .null) }
    guard case .object(let beforeObject)? = before, case .object(let afterObject) = after else { return .some(after) }
    var result = own?.objectValue ?? JSONObject()
    let baseObject = base?.objectValue
    for name in beforeObject.keys + afterObject.keys.filter({ beforeObject[$0] == nil }) {
      set(&result, name, delta(own: result[name], before: beforeObject[name], after: afterObject[name], base: baseObject?[name]))
    }
    return .some(.object(result))
  }

  /// Where the entries of one plugin (one match key) in the merged list come from: the base's, the
  /// first of them merged with the file's first, then the file's further ones, as
  /// `mergeQuartzConfigs` builds the list.
  struct PluginPlaces: Equatable {
    /// How many entries the bases bring.
    var inBase: Int
    /// The file's entries, as indices of its list.
    var own: [Int]
    /// Before Quartz 5.6 all entries of the file merged into one, the last winning. Told from the
    /// merged list itself, not from a version.
    var merges: Bool

    init(inBase: Int, own: [Int], inMerged: Int) {
      self.inBase = inBase
      self.own = own
      merges = own.count > 1 && inMerged <= max(inBase, 1)
    }

    /// Whether only a base can say something about this entry of the merged list.
    func onlyInBase(_ place: Int) -> Bool { place > 0 && place < inBase }

    /// The file's entry behind an entry of the merged list; for the first, the one a change goes to.
    func ownIndex(_ place: Int) -> Int? {
      if place == 0 { return merges ? own.last : own.first }
      let index = place - max(inBase, 1) + 1
      return own.indices.contains(index) ? own[index] : nil
    }
  }

  /// Which entry of `before` each entry of `after` was, for the entries of one plugin: the unchanged
  /// ones first, the others in their order. Entries carry no mark of their own, and none is needed:
  /// what a pair differs in is written, so any pairing gives the same site.
  static func pairs(before: [JSONObject], after: [JSONObject]) -> [Int?] {
    var left = Array(before.indices)
    var pairs: [Int?] = after.map { entry in
      guard let i = left.firstIndex(where: { same(.object(before[$0]), .object(entry)) }) else { return nil }
      return left.remove(at: i)
    }
    for i in pairs.indices where pairs[i] == nil && !left.isEmpty { pairs[i] = left.removeFirst() }
    return pairs
  }

  /// An object with the keys of both, at every depth: `delta` only asks its base whether it sets a key.
  static func keys(of one: JSONObject?, and other: JSONObject?) -> JSONObject? {
    guard var result = one else { return other }
    for name in other?.keys ?? [] {
      if let inner = result[name]?.objectValue, let more = other?[name]?.objectValue {
        result[name] = keys(of: inner, and: more).map(JSONValue.object)
      } else {
        result[name] = other?[name]
      }
    }
    return result
  }

  static func pluginsOverlay(own: [JSONValue], before: [PluginEntry], after: [PluginEntry], base: [JSONObject],
                             key: (JSONValue?) -> String?) throws -> [JSONValue] {
    /// Nil: taken out at the end, so the indices stay.
    var list: [JSONValue?] = own
    func indices(_ k: String) -> [Int] {
      list.indices.filter { i in list[i]?.objectValue.map { key($0["source"]) == k } ?? false }
    }
    func unnamed(_ entry: PluginEntry) -> JSONObject {
      var object = entry.object
      object["name"] = nil
      return object
    }
    func grouped(_ entries: [PluginEntry]) -> [String: [Int]] {
      Dictionary(grouping: entries.indices.filter { key(entries[$0].source) != nil }) { key(entries[$0].source)! }
    }
    let beforeByKey = grouped(before)
    let afterByKey = grouped(after)
    let baseByKey = Dictionary(grouping: base.filter { key($0["source"]) != nil }) { key($0["source"])! }
    var places = beforeByKey.reduce(into: [String: PluginPlaces]()) { places, item in
      places[item.key] = PluginPlaces(inBase: baseByKey[item.key]?.count ?? 0, own: indices(item.key), inMerged: item.value.count)
    }
    /// Index in `after` to the place among the entries of its key in `before`.
    var placeOf: [Int: Int] = [:]
    for (k, entries) in afterByKey {
      let pairs = pairs(before: (beforeByKey[k] ?? []).map { unnamed(before[$0]) }, after: entries.map { unnamed(after[$0]) })
      for (index, place) in zip(entries, pairs) { placeOf[index] = place }
    }

    for (index, entry) in after.enumerated() {
      guard let k = key(entry.source) else { continue }
      let written = unnamed(entry)
      guard let place = placeOf[index] else {
        // New to the merged list: the whole entry, as a full config would hold it. The file's first
        // entry for a base's plugin merges into it, so a further instance needs one before it.
        if places[k]?.inBase ?? 0 > 0, places[k]?.own.isEmpty == true {
          places[k]?.own = [list.count]
          list.append(.object(JSONObject([("source", before[beforeByKey[k]![0]].source ?? .null)])))
        }
        list.append(.object(written))
        continue
      }
      let previous = before[beforeByKey[k]![place]]
      let old = unnamed(previous)
      var fromBase = baseByKey[k].flatMap { $0.indices.contains(place) ? $0[place] : nil }
      let ownIndex = places[k]?.ownIndex(place)
      // Merged into one, the file's earlier entries set values under the last as a base does.
      if let known = places[k], known.merges {
        for i in known.own.dropLast() { fromBase = Self.keys(of: fromBase, and: list[i]?.objectValue) }
      }
      var target = ownIndex.flatMap { list[$0]?.objectValue } ?? JSONObject([("source", previous.source ?? .null)])
      var changed = false
      for field in old.keys + written.keys.filter({ old[$0] == nil }) {
        let change: JSONValue??
        if field == "options" || field == "layout" {
          change = delta(own: target[field], before: old[field], after: written[field], base: fromBase?[field])
        } else if same(old[field], written[field]) {
          change = .none
        } else {
          change = .some(written[field] ?? (fromBase?[field] == nil ? nil : .null))
        }
        if case .some = change { set(&target, field, change); changed = true }
      }
      guard changed else { continue }
      if places[k]?.onlyInBase(place) == true { throw ConfigFile.Failure.extendsBaseEntry(name: entry.name) }
      if let ownIndex {
        list[ownIndex] = .object(target)
      } else {
        places[k]?.own = [list.count]
        list.append(.object(target))
      }
    }
    // Removed from the merged list: a base's plugin is switched off, the file's own entry goes.
    for (index, entry) in before.enumerated() {
      guard let k = key(entry.source), let place = beforeByKey[k]?.firstIndex(of: index), let known = places[k],
            !(afterByKey[k] ?? []).contains(where: { placeOf[$0] == place }) else { continue }
      if known.onlyInBase(place) { throw ConfigFile.Failure.extendsBaseEntry(name: entry.name) }
      let ownIndex = known.ownIndex(place)
      if place < known.inBase {
        var target = ownIndex.flatMap { list[$0]?.objectValue } ?? JSONObject([("source", entry.source ?? .null)])
        target["enabled"] = .bool(false)
        if let ownIndex { list[ownIndex] = .object(target) } else { places[k]?.own = [list.count]; list.append(.object(target)) }
      } else {
        for i in known.merges ? known.own : ownIndex.map({ [$0] }) ?? [] { list[i] = nil }
      }
    }
    return list.compactMap { $0 }
  }

  /// The file's list without its own settings for a plugin a base brings. A further instance of the
  /// file stays, and so does a bare `{ source }` before it: without one it would be the first entry
  /// and merge into the base's.
  static func withoutOwnEntry(_ own: [JSONValue], inBase: Int, inMerged: Int, matches: (JSONValue?) -> Bool) -> [JSONValue] {
    let indices = own.indices.filter { matches(own[$0].objectValue?["source"]) }
    let places = PluginPlaces(inBase: inBase, own: indices, inMerged: inMerged)
    guard indices.count > 1, !places.merges, let first = indices.first else {
      return own.enumerated().filter { !indices.contains($0.offset) }.map(\.element)
    }
    var list = own
    list[first] = .object(JSONObject([("source", own[first].objectValue?["source"] ?? .null)]))
    return list
  }
}
