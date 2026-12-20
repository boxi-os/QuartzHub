import Foundation

/// Reading and writing `quartz.config.yaml`, a port of QuartzControl's `configService.ts`. The YAML
/// itself goes through the helper `yaml-edit` (the same `yaml` 2.9.0, the same calls), because
/// keeping comments, key order and the CLI's line width is that library's document API and nothing
/// in Swift has one. What is around it is here: the file, the lock, the frame paths, the sentences.
///
/// - **An empty file is a valid config**, read as one without any key.
/// - **Three ways to be unreadable, three sentences:** a syntax error (yaml does not throw on one,
///   it collects them, and a half-read file once showed as a half-empty configuration), no mapping,
///   and `plugins:` that is not a list. A fourth here: an entry whose source names nothing, where
///   QuartzControl stopped on a raw TypeError.
/// - **A write asks the file again**, because it does not come through `read`: between the read and
///   the save the file can have become something else, a hand edit being the ordinary way there.
/// - **A snapshot before a save** (`configChange`, coalesced over 15 minutes), when the caller
///   hands one over and the file has content. Before the lock, never under it: a restore holds
///   the snapshot queue and takes the config lock at its end (QuartzControl's forty-third review,
///   finding 2). The repair of frame paths and the template parts write without one.
public enum ConfigFile {
  public static let fileName = "quartz.config.yaml"

  public enum Failure: Error, Equatable {
    case missing
    case notParseable(reason: String)
    case notAMapping
    case pluginsNotAList
    /// 1-based, as the sentence says it.
    case pluginEntryInvalid(index: Int)
    /// The file `extends` a config that could not be loaded (Quartz's sentence), or Quartz could not be asked.
    case extendsUnreadable(reason: String)
    /// The chain has a base fetched over https: QuartzHub shows it and leaves the file to the user.
    case extendsRemote(url: String)
    /// A base lists the plugin more than once, and the change is to a further one of them: only the
    /// base itself can say that.
    case extendsBaseEntry(name: String)
    /// More than one instance of a plugin, and this Quartz merges them into one (before 5.6).
    case extendsOneInstance(name: String)

    public var message: String {
      switch self {
      case .missing: L10n.t("main.configMissing")
      case .notParseable(let reason): L10n.t("main.configNotParseable", ["reason": reason])
      case .notAMapping: L10n.t("main.configNotAMapping")
      case .pluginsNotAList: L10n.t("main.configPluginsNotAList")
      case .pluginEntryInvalid(let index): L10n.t("main.configPluginEntryInvalid", ["index": String(index)])
      case .extendsUnreadable(let reason): L10n.t("config.extends.unreadable", ["reason": reason])
      case .extendsRemote(let url): L10n.t("config.extends.remote", ["url": url])
      case .extendsBaseEntry(let name): L10n.t("config.extends.baseEntry", ["name": name])
      case .extendsOneInstance(let name): L10n.t("config.extends.oneInstance", ["name": name])
      }
    }
  }

  public static func path(project: String) -> String { "\(project)/\(fileName)" }

  // MARK: read

  public static func read(project: String, runtime: RuntimeLocation = .current) async throws -> QuartzConfig {
    let (file, config) = try await readFile(project: project, runtime: runtime)
    guard let file, ConfigLayers.mentionsExtends(file) else { return config }
    return try await layered(file, plain: try shape(file), project: project, runtime: runtime)
  }

  /// The file as it is, without its `extends` applied: for what works on the file itself (paths
  /// recorded in it), which also runs before `node_modules` is there to ask Quartz (a duplicate).
  /// In a file with `extends` a missing `enabled` stays missing: it means "as inherited" there.
  public static func readOwn(project: String, runtime: RuntimeLocation = .current) async throws -> QuartzConfig {
    try await readFile(project: project, runtime: runtime).config
  }

  private static func readFile(project: String, runtime: RuntimeLocation) async throws -> (file: JSONObject?, config: QuartzConfig) {
    let text: String
    do {
      text = String(decoding: try Posix.read(path(project: project)), as: UTF8.self)
    } catch let error as NodeFileError where error.code == ENOENT {
      throw Failure.missing
    }
    let answer = try await Helper.call("yaml-edit", JSONObject([("op", .string("read")), ("text", .string(text))]),
                                       runtime: runtime)
    if let reason = firstError(answer) { throw Failure.notParseable(reason: reason) }
    switch answer["kind"]?.stringValue {
    case "empty": return (nil, QuartzConfig())
    case "mapping": break
    default: throw Failure.notAMapping
    }
    guard case .object(let file)? = answer["value"] else { throw Failure.notAMapping }
    return (file, try shape(file, normalizeEnabled: !ConfigLayers.mentionsExtends(file)))
  }

  /// The merged configuration with its layers, as the project's Quartz merges it; the file as it is
  /// when Quartz says it extends nothing or knows no `extends` (before 5.3).
  static func layered(_ file: JSONObject, plain: QuartzConfig, project: String, runtime: RuntimeLocation) async throws -> QuartzConfig {
    let sources = sourcesOf(file["plugins"])
    switch await QuartzCall.extendsConfig(project: project, data: file, sources: sources, runtime: runtime) {
    case .missing, .answered(nil): return plain
    case .failed(let reason): throw Failure.extendsUnreadable(reason: reason)
    case .answered(let extending?):
      var config = try shape(extending.effective)
      // The keys of every source in the merged list, too: a later write matches them.
      let all = sources + config.plugins.compactMap(\.source) + sourcesOf(extending.base["plugins"])
      var keys: [String: String] = [:]
      for (source, key) in zip(sources, extending.keys) { if let key { keys[ConfigLayers.sourceKey(source)] = key } }
      let unknown = all.filter { keys[ConfigLayers.sourceKey($0)] == nil }
      if !unknown.isEmpty, case .answered(let more?) = await QuartzCall.extendsConfig(project: project, data: file, sources: unknown, runtime: runtime) {
        for (source, key) in zip(unknown, more.keys) { if let key { keys[ConfigLayers.sourceKey(source)] = key } }
      }
      config.layers = ConfigLayers(own: file, effective: extending.effective, base: extending.base, matchKeys: keys,
                                   localFiles: extending.localFiles, remoteFiles: extending.remoteFiles)
      return config
    }
  }

  static func sourcesOf(_ plugins: JSONValue?) -> [JSONValue] {
    plugins?.arrayValue?.compactMap { $0.objectValue?["source"] } ?? []
  }

  /// readConfig's `{ theme, ...configuration }` and the plugin map, from the file's value.
  ///
  /// Where a key holds the wrong kind of thing QuartzControl spread it anyway and failed on the
  /// next save (`configuration: abc` became `{ 0: "a", … }`, which `setIn` cannot put under a
  /// string) or on the read itself (`layout:` empty is `null`, and `null.groups` threw). Here such
  /// a key reads as absent, and the write then leaves it where it is.
  static func shape(_ file: JSONObject, normalizeEnabled: Bool = true) throws -> QuartzConfig {
    var configuration = file["configuration"]?.objectValue ?? JSONObject()
    let theme = configuration["theme"]?.objectValue ?? JSONObject()
    configuration["theme"] = nil

    var plugins: [PluginEntry] = []
    switch file["plugins"] {
    case nil, .null?: break
    case .array(let entries)?:
      for (index, entry) in entries.enumerated() {
        guard case .object(var object) = entry, let name = PluginEntry.derivedName(object["source"]) else {
          throw Failure.pluginEntryInvalid(index: index + 1)
        }
        object["name"] = .string(name)
        if normalizeEnabled || object["enabled"] != nil { object["enabled"] = .bool(JS.truthy(object["enabled"] ?? .null)) }
        plugins.append(PluginEntry(object: object))
      }
    default:
      throw Failure.pluginsNotAList
    }
    return QuartzConfig(configuration: configuration, theme: theme, plugins: plugins,
                        layout: file["layout"]?.objectValue)
  }

  /// yaml's first message as a sentence that can stand inside one of ours: its first line (the
  /// rest is a source excerpt with a caret, for a terminal) without the colon it ends in, which
  /// came out as "at line 3, column 18:. Repariere" (QuartzControl's twenty-third review).
  static func yamlReason(_ message: String) -> String {
    var line = Substring(message.components(separatedBy: "\n").first ?? "")
    while let last = line.last, last.isWhitespace || last == ":" { line.removeLast() }
    return String(line)
  }

  private static func firstError(_ answer: JSONObject) -> String? {
    guard let first = answer["errors"]?.arrayValue?.first else { return nil }
    return yamlReason(first["message"]?.stringValue ?? "")
  }

  // MARK: write

  /// `writeConfig`, under the config lock: a repair of the frame paths at the build door reads and
  /// writes in one go, and a save waits for it instead of landing in between.
  public static func write(_ config: QuartzConfig, project: String, runtime: RuntimeLocation = .current,
                           snapshot: SnapshotStore.Take? = nil) async throws {
    var info = stat()
    if let snapshot, stat(path(project: project), &info) == 0, info.st_size > 0 {
      _ = try await snapshot(project, "configChange", "")
    }
    try await ProjectLock.config.run(project) {
      try await writeNow(config, project: project, runtime: runtime)
    }
  }

  /// The write request for a config that extends another: the file's value as it is now, with what
  /// the page changed from the merged configuration it was handed (`ConfigLayers.overlay`). Nil when
  /// the file no longer extends anything: the merged configuration is then written whole.
  static func overlayRequest(_ config: QuartzConfig, _ layers: ConfigLayers, existing: String, project: String,
                             runtime: RuntimeLocation) async throws -> JSONObject? {
    let answer = try await Helper.call("yaml-edit", JSONObject([("op", .string("read")), ("text", .string(existing))]), runtime: runtime)
    if let reason = firstError(answer) { throw Failure.notParseable(reason: reason) }
    let own = answer["value"]?.objectValue ?? JSONObject()
    guard ConfigLayers.mentionsExtends(own) else { return nil }
    // Compared with what the file gives now, not with what the page read: a page does not read again
    // after its own save, and a value set and then taken back would otherwise stay in the file.
    let read = try shape(layers.effective)
    let sources = sourcesOf(own["plugins"]) + read.plugins.compactMap(\.source) + config.plugins.compactMap(\.source)
    let extending: QuartzCall.Extending
    switch await QuartzCall.extendsConfig(project: project, data: own, sources: sources, runtime: runtime) {
    case .missing, .answered(nil): return nil
    case .failed(let reason): throw Failure.extendsUnreadable(reason: reason)
    case .answered(let answered?): extending = answered
    }
    var keys = layers.matchKeys
    for (source, key) in zip(sources, extending.keys) { if let key { keys[ConfigLayers.sourceKey(source)] = key } }
    if let url = extending.remoteFiles.first { throw Failure.extendsRemote(url: url) }
    let before = try shape(extending.effective)
    let next = try ConfigLayers.overlay(own: own, before: before, after: config, base: extending.base) { keys[ConfigLayers.sourceKey($0)] }
    // A further instance: whether this Quartz keeps it or merges it into the first (before 5.6, the
    // last winning without a word), Quartz says itself.
    func count(_ plugins: [PluginEntry]) -> [String: Int] {
      plugins.reduce(into: [:]) { counts, entry in if let key = keys[ConfigLayers.sourceKey(entry.source)] { counts[key, default: 0] += 1 } }
    }
    let had = count(before.plugins), wanted = count(config.plugins)
    if wanted.contains(where: { $0.value > max(had[$0.key] ?? 0, 1) }),
       case .answered(let answered?) = await QuartzCall.extendsConfig(project: project, data: next, sources: [], runtime: runtime) {
      let kept = count(try shape(answered.effective).plugins)
      if let lost = config.plugins.first(where: { entry in
        keys[ConfigLayers.sourceKey(entry.source)].map { kept[$0] ?? 0 < wanted[$0] ?? 0 } ?? false
      }) { throw Failure.extendsOneInstance(name: lost.name) }
    }
    return ownRequest(next, existing: existing, project: project)
  }

  /// The write request for the file's own value `next` (a config with `extends`).
  static func ownRequest(_ next: JSONObject, existing: String, project: String) -> JSONObject {
    var configuration = next["configuration"]?.objectValue ?? JSONObject()
    let theme = configuration["theme"]?.objectValue ?? JSONObject()
    configuration["theme"] = nil
    let plugins: [JSONValue] = (next["plugins"]?.arrayValue ?? []).map { entry in
      guard case .object(var object) = entry else { return entry }
      if case .string(let source)? = object["source"], let own = FramePaths.ownFramePath(project: project, source) {
        object["source"] = .string(own)
      }
      return .object(object)
    }
    var request = JSONObject([("op", .string("write")), ("text", .string(existing)), ("overlay", .bool(true)),
                              ("configuration", .object(configuration)), ("theme", .object(theme)), ("plugins", .array(plugins))])
    if let layout = next["layout"]?.objectValue { request["layout"] = .object(layout) }
    return request
  }

  /// Takes the file's own settings for a base's plugin out of a config with `extends` (matched by Quartz's
  /// key; a further instance of the file stays), so the base's settings apply again; what Quartz's `plugin remove` leaves of a base's plugin.
  public static func removeOwnEntry(_ entry: PluginEntry, of config: QuartzConfig, project: String,
                                    runtime: RuntimeLocation = .current, snapshot: SnapshotStore.Take? = nil) async throws {
    guard let layers = config.layers, let key = layers.matchKey(entry.source) else { return }
    if let snapshot { _ = try await snapshot(project, "configChange", "") }
    try await ProjectLock.config.run(project) {
      let url = path(project: project)
      let existing = String(decoding: try Posix.read(url), as: UTF8.self)
      let answer = try await Helper.call("yaml-edit", JSONObject([("op", .string("read")), ("text", .string(existing))]), runtime: runtime)
      if let reason = firstError(answer) { throw Failure.notParseable(reason: reason) }
      var own = answer["value"]?.objectValue ?? JSONObject()
      guard ConfigLayers.mentionsExtends(own) else { return }
      if let url = layers.remoteFiles.first { throw Failure.extendsRemote(url: url) }
      let sources = sourcesOf(own["plugins"])
      guard case .answered(let extending?) = await QuartzCall.extendsConfig(project: project, data: own, sources: sources, runtime: runtime)
      else { return }
      var keys = layers.matchKeys
      for (source, key) in zip(sources, extending.keys) { if let key { keys[ConfigLayers.sourceKey(source)] = key } }
      func count(_ plugins: JSONValue?) -> Int { sourcesOf(plugins).count { keys[ConfigLayers.sourceKey($0)] == key } }
      own["plugins"] = .array(ConfigLayers.withoutOwnEntry(own["plugins"]?.arrayValue ?? [], inBase: count(extending.base["plugins"]),
                                                           inMerged: count(extending.effective["plugins"])) {
        keys[ConfigLayers.sourceKey($0)] == key
      })
      var request = ownRequest(own, existing: existing, project: project)
      if case .answered(let header) = await QuartzCall.yamlHeader(project: project, runtime: runtime), !header.isEmpty {
        request["header"] = .string(header)
      }
      let written = try await Helper.call("yaml-edit", request, runtime: runtime)
      if let reason = firstError(written) { throw Failure.notParseable(reason: reason) }
      guard let text = written["text"]?.stringValue else { throw Helper.Failure.broken("no text in \(written.keys)") }
      try JSONStore.writeAtomic(Data(text.utf8), to: path(project: project))
    }
  }

  static func writeNow(_ config: QuartzConfig, project: String, runtime: RuntimeLocation) async throws {
    let url = path(project: project)
    let existing = Posix.exists(url) ? String(decoding: try Posix.read(url), as: UTF8.self) : ""

    // A page holds the config it read when it opened, and the build door may have pointed a frame
    // path at this project since; whatever a writer hands over names this project's frames
    // (QuartzControl's forty-second review, finding 6).
    let plugins: [JSONValue] = config.plugins.map { entry in
      var object = entry.object
      object["name"] = nil
      if case .string(let source)? = object["source"], let own = FramePaths.ownFramePath(project: project, source) {
        object["source"] = .string(own)
      }
      return .object(object)
    }
    var request = JSONObject([("op", .string("write")), ("text", .string(existing)),
                              ("configuration", .object(config.configuration)), ("theme", .object(config.theme)),
                              ("plugins", .array(plugins))])
    if let layout = config.layout { request["layout"] = .object(layout) }
    if let layers = config.layers, let overlay = try await overlayRequest(config, layers, existing: existing, project: project, runtime: runtime) {
      request = overlay
    }
    // Quartz's CLI puts its schema line before a config without one; QuartzHub does the same, with
    // the line the project's Quartz writes (decisions/quartz-fragen.md, A2).
    if case .answered(let header) = await QuartzCall.yamlHeader(project: project, runtime: runtime), !header.isEmpty {
      request["header"] = .string(header)
    }

    let answer = try await Helper.call("yaml-edit", request, runtime: runtime)
    if let reason = firstError(answer) { throw Failure.notParseable(reason: reason) }
    if answer["notAMapping"] == .bool(true) { throw Failure.notAMapping }
    guard let text = answer["text"]?.stringValue else { throw Helper.Failure.broken("no text in \(answer.keys)") }
    try JSONStore.writeAtomic(Data(text.utf8), to: url)
  }
}
