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
///   plugin (the last one, as Quartz), which is created as `{ source }` when needed; `options` and
///   `layout` as above. A plugin new to the merged list is appended whole. A plugin a base brings
///   cannot be removed, only switched off; one only the file has is removed from it.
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

  /// The entry of the merged list that the file has an entry for (its own options, state or layout).
  public func hasOwnEntry(_ entry: PluginEntry) -> Bool {
    guard let key = matchKey(entry.source) else { return false }
    return ownPlugins.contains { matchKey($0["source"]) == key }
  }

  /// Whether a base brings this plugin (it can then only be switched off).
  public func isInherited(_ entry: PluginEntry) -> Bool {
    guard let key = matchKey(entry.source) else { return false }
    return basePlugins.contains { matchKey($0["source"]) == key }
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
                      key: (JSONValue?) -> String?) -> JSONObject {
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
    let plugins = pluginsOverlay(own: own["plugins"]?.arrayValue ?? [], before: before.plugins, after: after.plugins,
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

  static func pluginsOverlay(own: [JSONValue], before: [PluginEntry], after: [PluginEntry], base: [JSONObject],
                             key: (JSONValue?) -> String?) -> [JSONValue] {
    var list = own
    func ownIndex(_ k: String) -> Int? {
      list.lastIndex { item in item.objectValue.map { key($0["source"]) == k } ?? false }
    }
    func baseEntry(_ k: String) -> JSONObject? { base.last { key($0["source"]) == k } }
    let beforeByKey = Dictionary(before.compactMap { e in key(e.source).map { ($0, e) } }, uniquingKeysWith: { _, last in last })
    var seen = Set<String>()
    for entry in after {
      guard let k = key(entry.source) else { continue }
      seen.insert(k)
      var written = entry.object
      written["name"] = nil
      guard let previous = beforeByKey[k] else {
        // New to the merged list: the whole entry, as a full config would hold it.
        if let i = ownIndex(k) { list[i] = .object(written) } else { list.append(.object(written)) }
        continue
      }
      var old = previous.object
      old["name"] = nil
      let fromBase = baseEntry(k)
      var target = ownIndex(k).flatMap { list[$0].objectValue } ?? JSONObject([("source", previous.source ?? .null)])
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
      if let i = ownIndex(k) { list[i] = .object(target) } else { list.append(.object(target)) }
    }
    // Removed from the merged list: a base's plugin is switched off, the file's own entry goes.
    for entry in before {
      guard let k = key(entry.source), !seen.contains(k) else { continue }
      if baseEntry(k) != nil {
        var target = ownIndex(k).flatMap { list[$0].objectValue } ?? JSONObject([("source", entry.source ?? .null)])
        target["enabled"] = .bool(false)
        if let i = ownIndex(k) { list[i] = .object(target) } else { list.append(.object(target)) }
      } else {
        list.removeAll { item in item.objectValue.map { key($0["source"]) == k } ?? false }
      }
    }
    return list
  }
}
