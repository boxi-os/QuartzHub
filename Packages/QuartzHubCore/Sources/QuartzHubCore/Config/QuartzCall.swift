import Foundation
import Synchronization

/// Questions to the project's own Quartz, answered by running its code (helper `quartz-call`):
/// what QuartzHub used to answer with copies of Quartz's rules, which went wrong when Quartz changed
/// them (Quartz 5.4: npm plugins under `.quartz/plugins/@scope/name`, npm pins in the lockfile).
/// Measured in decisions/quartz-fragen.md: `quartz/cli/*.js` loads in some 30 ms, a `.ts` file is
/// bundled in memory with the project's esbuild, nothing is written into the project.
///
/// Each answer is one of three (`Reply`): Quartz answered; this Quartz has no such function (an older
/// release, and QuartzHub's own rule, right for it, applies); or it has one and did not answer (no
/// `node_modules`, a throw), which the caller treats like the old rule too but can say.
public enum QuartzCall {
  public enum Reply<Value: Sendable & Equatable>: Sendable, Equatable {
    case answered(Value)
    case missing
    case failed(String)

    public var value: Value? {
      if case .answered(let value) = self { return value }
      return nil
    }
  }

  /// One run of the helper for several questions; nil when the helper itself did not answer.
  static func ask(project: String, _ questions: [(String, JSONObject)], offline: Bool = Offline.isOn,
                  runtime: RuntimeLocation = .current, pathPrefix: String? = nil,
                  timeout: Duration = .seconds(30)) async -> Result<JSONObject, Helper.Failure> {
    let request = JSONObject([("project", .string(project)), ("offline", .bool(offline)),
                              ("ask", .object(JSONObject(questions.map { ($0.0, JSONValue.object($0.1)) })))])
    do {
      let answer = try await Helper.call("quartz-call", request, runtime: runtime, timeout: timeout, pathPrefix: pathPrefix)
      return .success(answer["answers"]?.objectValue ?? JSONObject())
    } catch {
      return .failure(error)
    }
  }

  static func reply<Value>(_ result: Result<JSONObject, Helper.Failure>, _ question: String,
                           _ read: (JSONObject) -> Value?) -> Reply<Value> {
    switch result {
    case .failure(let error): return .failed(error.description)
    case .success(let answers):
      guard let answer = answers[question]?.objectValue else { return .failed("no answer") }
      switch answer["state"]?.stringValue {
      case "missing": return .missing
      case "answered": return read(answer).map(Reply.answered) ?? .failed("unreadable answer")
      default: return .failed(answer["error"]?.stringValue ?? "failed")
      }
    }
  }

  /// `resolvePluginDir(source)` for each source, in order (Quartz 5.1+); nil where Quartz has none.
  public static func pluginDirs(project: String, sources: [JSONValue], runtime: RuntimeLocation = .current) async -> Reply<[String?]> {
    let result = await ask(project: project, [("pluginDirs", JSONObject([("sources", .array(sources))]))], runtime: runtime)
    return reply(result, "pluginDirs") { answer in
      guard case .array(let dirs)? = answer["dirs"], dirs.count == sources.count else { return nil }
      return dirs.map(\.stringValue)
    }
  }

  public struct LockEntries: Sendable, Equatable {
    /// Where Quartz reads `quartz.lock.json` (`getLockfilePath`).
    public var lockfile: String
    /// Per entry name, `npm` (`isNpmLockEntry`) or `git` (everything else: Git and local plugins).
    public var kinds: [String: String]
  }

  /// The lockfile as Quartz 5.4+ reads it.
  public static func lockEntries(project: String, runtime: RuntimeLocation = .current) async -> Reply<LockEntries> {
    let result = await ask(project: project, [("lockEntries", JSONObject())], runtime: runtime)
    return reply(result, "lockEntries") { answer in
      guard let lockfile = answer["lockfile"]?.stringValue, case .object(let entries)? = answer["entries"] else { return nil }
      return LockEntries(lockfile: lockfile, kinds: Dictionary(uniqueKeysWithValues: entries.keys.compactMap { key in
        entries[key]?.stringValue.map { (key, $0) }
      }))
    }
  }

  /// The version npm's `latest` tag names for each package, as Quartz 5.4+'s `plugin install --latest`
  /// asks (`latestNpmVersionAsync`, `npm view`); nil where npm did not answer. Runs npm from the
  /// project's environment, so it asks the registry Quartz's own commands use.
  public static func npmLatest(project: String, names: [String], environment: ToolEnvironment) async -> Reply<[String?]> {
    let result = await ask(project: project, [("npmLatest", JSONObject([("names", .array(names.map(JSONValue.string)))]))],
                           runtime: environment.runtime, pathPrefix: environment.path.joined(separator: ":"), timeout: .seconds(90))
    return reply(result, "npmLatest") { answer in
      guard case .array(let versions)? = answer["versions"], versions.count == names.count else { return nil }
      return versions.map(\.stringValue)
    }
  }

  /// Each content file's address as the project's Quartz gives it: `slugifyFilePath` (NFC, lower
  /// case, `configuration.slugs`), and a frontmatter `permalink` where Quartz takes it
  /// (`collectPermalinks`, `slugForFile`; since 5.3). `permalinks[i]` is the file's raw value.
  public static func slugs(project: String, files: [String], permalinks: [JSONValue?], slugOptions: JSONValue?,
                           runtime: RuntimeLocation = .current) async -> Reply<[String]> {
    let input = JSONObject([("files", .array(files.map(JSONValue.string))), ("permalinks", .array(permalinks.map { $0 ?? .null })),
                            ("slugOptions", slugOptions ?? .null)])
    let result = await ask(project: project, [("slugs", input)], runtime: runtime, timeout: .seconds(60))
    return reply(result, "slugs") { answer in
      guard case .array(let slugs)? = answer["slugs"], slugs.count == files.count else { return nil }
      let strings = slugs.compactMap(\.stringValue)
      return strings.count == files.count ? strings : nil
    }
  }

  /// Each font role's default weights and italic in the project's Quartz 5.2.1+ built-in, read off
  /// its `googleFontHref(resolveFontSpecs(…))`; roles `title`, `header`, `body`, `code`, `interface`,
  /// `heading` (h1–h6).
  public static func fontRoles(project: String, runtime: RuntimeLocation = .current) async -> Reply<[String: GoogleFontRequest.RoleDefault]> {
    let result = await ask(project: project, [("fontRoles", JSONObject())], runtime: runtime)
    return reply(result, "fontRoles") { answer in
      guard case .object(let roles)? = answer["roles"] else { return nil }
      var out: [String: GoogleFontRequest.RoleDefault] = [:]
      for role in roles.keys {
        guard case .array(let weights)? = roles[role]?["weights"], case .bool(let italic)? = roles[role]?["italic"] else { return nil }
        out[role] = .init(weights: weights.compactMap(\.numberValue), italic: italic)
      }
      return out
    }
  }

  /// What the project's Quartz CLI writes before a config that has no `yaml-language-server` line
  /// (`stringifyConfigYaml`, Quartz 5.1+); "" for nothing. Kept per project while `plugin-data.js` stays.
  public static func yamlHeader(project: String, runtime: RuntimeLocation = .current) async -> Reply<String> {
    let stamp = PluginSchemaReader.stamp(NodePath.join(project, "quartz/cli/plugin-data.js"))
    if let cached = headerCache.withLock({ $0[project] }), cached.stamp == stamp { return cached.reply }
    let result = await ask(project: project, [("yamlHeader", JSONObject())], runtime: runtime)
    let answer: Reply<String> = reply(result, "yamlHeader") { $0["header"]?.stringValue }
    if case .failed = answer {} else { headerCache.withLock { $0[project] = (stamp, answer) } }
    return answer
  }

  private static let headerCache = Mutex<[String: (stamp: String, reply: Reply<String>)]>([:])

  public struct Extending: Sendable, Equatable {
    public var effective: JSONObject
    public var base: JSONObject
    /// Quartz's match key per source asked, in order; nil where it named none.
    public var keys: [String?]
    public var localFiles: [String]
    public var remoteFiles: [String]
  }

  /// A config file's value with its `extends` applied as the build does (Quartz 5.3+): nil inside
  /// `.answered` when Quartz says the file extends nothing. `sources` are matched with Quartz's
  /// `pluginMatchKey`. A base that cannot be loaded is `.failed` with Quartz's sentence.
  public static func extendsConfig(project: String, data: JSONObject, sources: [JSONValue],
                                   runtime: RuntimeLocation = .current) async -> Reply<Extending?> {
    let input = JSONObject([("data", .object(data)), ("sources", .array(sources))])
    let result = await ask(project: project, [("extendsConfig", input)], runtime: runtime, timeout: .seconds(60))
    return reply(result, "extendsConfig") { answer -> Extending?? in
      guard answer["extending"] == .bool(true) else { return .some(nil) }
      guard case .object(let effective)? = answer["effective"], case .object(let base)? = answer["base"],
            case .array(let keys)? = answer["keys"], keys.count == sources.count else { return nil }
      return .some(Extending(effective: effective, base: base, keys: keys.map(\.stringValue),
                             localFiles: answer["localFiles"]?.arrayValue?.compactMap(\.stringValue) ?? [],
                             remoteFiles: answer["remoteFiles"]?.arrayValue?.compactMap(\.stringValue) ?? []))
    }
  }

  public struct SourceReading: Sendable, Equatable {
    public var name: String
    public var npm: Bool
    public var local: Bool
  }

  /// `extractPluginName` and `parseGitSource` for each source (Quartz 5.1+); nil where Quartz
  /// cannot parse it. Used by `qh-check quartz-facts` to compare `PluginSource`'s copy with Quartz.
  public static func sources(project: String, _ sources: [JSONValue], runtime: RuntimeLocation = .current) async -> Reply<[SourceReading?]> {
    let result = await ask(project: project, [("sources", JSONObject([("sources", .array(sources))]))], runtime: runtime)
    return reply(result, "sources") { answer in
      guard case .array(let read)? = answer["read"], read.count == sources.count else { return nil }
      return read.map { item in
        guard let name = item["name"]?.stringValue else { return nil }
        return SourceReading(name: name, npm: item["npm"] == .bool(true), local: item["local"] == .bool(true))
      }
    }
  }

  /// Quartz 5.4.2's `fontOriginOf(options, theme)` for each case: where the Fonts built-in loads
  /// fonts from. Used by `qh-check quartz-facts` to compare `FontDelivery`'s copy with Quartz.
  public static func fontOrigins(project: String, cases: [(options: JSONObject, theme: JSONObject)],
                                 runtime: RuntimeLocation = .current) async -> Reply<[String]> {
    let list = JSONValue.array(cases.map { .object(JSONObject([("options", .object($0.options)), ("theme", .object($0.theme))])) })
    let result = await ask(project: project, [("fontOrigin", JSONObject([("cases", list)]))], runtime: runtime)
    return reply(result, "fontOrigin") { answer in
      guard case .array(let origins)? = answer["origins"], origins.count == cases.count else { return nil }
      let strings = origins.compactMap(\.stringValue)
      return strings.count == cases.count ? strings : nil
    }
  }
}

/// Where Quartz puts each plugin, asked of the project's Quartz once for a set of sources
/// (`QuartzCall.pluginDirs`) and kept while `package.json` and the sources stay the same: Quartz
/// 5.4's rule depends on whether `package.json` lists an npm plugin. Without an answer (Quartz
/// unreadable, no `node_modules`) `PluginSchemaReader.packageDirectory` keeps its own rule, Quartz
/// 5.1 to 5.3's.
public struct PluginDirectories: Sendable, Equatable {
  let byKey: [String: String]

  public static let none = PluginDirectories(byKey: [:])

  static func key(_ source: PluginSource) -> String { JSJSON.stringify(source.jsonValue) }

  /// Quartz's folder for `source`, if it was asked and answered.
  public func directory(for source: PluginSource) -> String? { byKey[Self.key(source)] }

  private static let cache = Mutex<[String: (stamp: String, directories: PluginDirectories)]>([:])

  /// Asked of the project's Quartz; `.none` when it did not answer.
  public static func ask(project: String, sources: [PluginSource], runtime: RuntimeLocation = .current) async -> PluginDirectories {
    let keys = Array(Set(sources.map(key))).sorted()
    guard !keys.isEmpty else { return .none }
    let stamp = ([PluginSchemaReader.stamp(NodePath.join(project, "package.json"))] + keys).joined(separator: "\n")
    if let cached = cache.withLock({ $0[project] }), cached.stamp == stamp { return cached.directories }
    let unique = keys.compactMap { key in sources.first { Self.key($0) == key } }
    guard case .answered(let dirs) = await QuartzCall.pluginDirs(project: project, sources: unique.map(\.jsonValue), runtime: runtime) else {
      return .none
    }
    // Quartz answers from its working folder, the project with symlinks resolved; QuartzHub goes on
    // with the project's path as it has it.
    let real = ContentFolder.realPath(project)
    func local(_ dir: String) -> String {
      guard let real, real != project, dir == real || dir.hasPrefix(real + "/") else { return dir }
      return project + dir.dropFirst(real.count)
    }
    var byKey: [String: String] = [:]
    for (source, dir) in zip(unique, dirs) { if let dir { byKey[key(source)] = local(dir) } }
    let directories = PluginDirectories(byKey: byKey)
    cache.withLock { $0[project] = (stamp, directories) }
    return directories
  }
}
