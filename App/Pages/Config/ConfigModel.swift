import Foundation
import QuartzHubCore

/// quartz.config.yaml as the Konfiguration page holds it (QuartzControl's `ConfigEditor/index.tsx`):
/// read when the page appears, edited in memory, written by "Speichern" (⌘S), read again after
/// every write of its own. "Unsaved" is a comparison with what was read, so an edit typed and
/// undone is no edit.
@MainActor @Observable
final class ConfigModel {
  enum Status { case idle, saving, saved, failed }

  let project: ProjectContext
  var config: QuartzConfig?
  private(set) var saved: QuartzConfig?
  private(set) var loadError: String?
  private(set) var status = Status.idle
  private(set) var saveError: String?
  /// The locale files the project ships; nil while reading, empty when there are none.
  private(set) var locales: [String]?
  /// What the project's Quartz can do (5.1: built-ins, prefetch, publishAssets).
  private(set) var features = QuartzFeatures()
  /// `quartz.capabilities.provides` per plugin entry name, read once per load: a plugin that
  /// provides what a built-in does replaces it.
  private var provides: [String: [String: [String]]] = [:]
  /// What Quartz's own schema describes under `configuration` that no field here edits
  /// (`QuartzConfigSchema`); nil without the schema file.
  private(set) var moreSettings: NormalizedOptionSchema?

  init(project: ProjectContext) {
    self.project = project
  }

  var dirty: Bool { config != nil && config != saved }
  var saving: Bool { status == .saving }

  func load() async {
    let environment = await AppServices.current()
    do {
      let read = try await ConfigFile.read(project: project.path, runtime: environment.runtime)
      config = read
      saved = read
      loadError = nil
    } catch {
      loadError = Self.message(error)
    }
    let path = project.path
    let entries = config?.plugins ?? []
    let directories = await PluginDirectories.ask(project: path, sources: entries.filter(\.enabled).compactMap { PluginSource($0.source) },
                                                  runtime: environment.runtime)
    (features, provides) = await Task.detached {
      var provides: [String: [String: [String]]] = [:]
      for entry in entries where entry.enabled {
        if let declared = BuiltinProcessing.providedCapabilities(project: path, entry: entry, directories: directories) { provides[entry.name] = declared }
      }
      return (QuartzFeatures.read(project: path), provides)
    }.value
    // The defaults the toggles show when the file says nothing: the project's Quartz's (5.3 marks
    // broken links unless told not to).
    features.facts = await QuartzFacts.readOrFallback(project: path, runtime: environment.runtime)
    moreSettings = await Task.detached { QuartzConfigSchema.moreSettings(project: path) }.value
    locales = await Task.detached { (try? LocaleFiles(environment: environment).list(project: path)) ?? [] }.value
  }

  /// Whether it worked: the leave question goes on only then, and the error stays on the page.
  @discardableResult
  func save() async -> Bool {
    guard let config, !saving else { return false }
    status = .saving
    saveError = nil
    let environment = await AppServices.current()
    do {
      // Turning Quartz 5.2's fonts on in a project QuartzHub serves fonts for: local, not Google.
      try await ConfigFile.write(FontDelivery.withLocalBuiltinOrigin(config, features) ?? config, project: project.path, runtime: environment.runtime,
                                 snapshot: SnapshotStore.live(environment: environment).take)
    } catch {
      status = .failed
      saveError = Self.message(error)
      return false
    }
    // Read again: what is on disk is what the page shows now. Edits typed meanwhile stay.
    let written = config
    if let read = try? await ConfigFile.read(project: project.path, runtime: environment.runtime) {
      saved = read
      if self.config == written { self.config = read }
    } else {
      saved = written
    }
    status = .saved
    Announce.post(L10n.t("common.saved"))
    Task {
      try? await Task.sleep(for: .seconds(2))
      if status == .saved { status = .idle }
    }
    return true
  }

  /// After someone else wrote the file (`quartz plugin add`): the draft is what is on disk.
  func reread() async throws -> QuartzConfig {
    let environment = await AppServices.current()
    let read = try await ConfigFile.read(project: project.path, runtime: environment.runtime)
    config = read
    saved = read
    return read
  }

  /// Where a value under `configuration` comes from, nil without `extends` or when neither the file
  /// nor a base sets it.
  func origin(_ path: [String]) -> FieldOrigin? {
    guard let layers = config?.layers else { return nil }
    switch layers.origin(path) {
    case .own: return .own(reset: { [weak self] in self?.resetToInherited(path) })
    case .inherited: return .inherited
    case .unset: return nil
    }
  }

  /// The inherited value back in the draft; Speichern takes the file's own value out
  /// (`ConfigLayers.resets`).
  func resetToInherited(_ path: [String]) {
    guard var next = config, var layers = next.layers, let key = path.first else { return }
    let inherited = layers.inheritedValue(path)
    if key == "theme" {
      var theme = JSONValue.object(next.theme)
      theme = ConfigLayers.setting(Array(path.dropFirst()), to: inherited, in: theme)
      next.theme = theme.objectValue ?? JSONObject()
    } else {
      let configuration = ConfigLayers.setting(path, to: inherited, in: .object(next.configuration))
      next.configuration = configuration.objectValue ?? JSONObject()
    }
    if !layers.resets.contains(path) { layers.resets.append(path) }
    next.layers = layers
    config = next
  }

  static func message(_ error: Error) -> String {
    if let failure = error as? ConfigFile.Failure { return failure.message }
    return String(describing: error)
  }

  // MARK: configuration

  func string(_ key: String) -> String { config?.configuration[key]?.stringValue ?? "" }

  func setString(_ key: String, _ value: String) {
    config?.configuration[key] = .string(value)
  }

  func bool(_ key: String) -> Bool { config?.configuration[key]?.boolValue ?? false }

  func setBool(_ key: String, _ value: Bool) {
    config?.configuration[key] = .bool(value)
  }

  var ignorePatterns: [String] {
    config?.configuration["ignorePatterns"]?.arrayValue?.compactMap(\.stringValue) ?? []
  }

  func setIgnorePatterns(_ patterns: [String]) {
    config?.configuration["ignorePatterns"] = .array(patterns.map(JSONValue.string))
  }

  var plugins: [PluginEntry] { config?.plugins ?? [] }

  /// The keys „Weitere Einstellungen“ edits, Quartz's and any nobody describes.
  var moreValues: JSONObject { QuartzConfigSchema.values(config?.configuration ?? JSONObject()) }

  func setMore(_ next: JSONObject?) {
    guard let configuration = config?.configuration else { return }
    config?.configuration = QuartzConfigSchema.applying(next, to: configuration)
  }

  // MARK: Quartz's built-ins (5.1, fonts since 5.2)

  /// What the build will do with the draft as it stands, old plugin entries included.
  var builtins: BuiltinProcessing.Plan? {
    guard let config, features.builtins else { return nil }
    return BuiltinProcessing.plan(configuration: config.configuration, plugins: config.plugins, features: features) { self.provides[$0.name] }
  }

  /// The entries `plugin doctor --fix` would move, by name.
  var pendingMigrations: [String] {
    let plugins = plugins
    return BuiltinProcessing.pendingMigrations(plugins, features: features).map { plugins[$0].name }
  }

  func builtinValue(_ builtin: BuiltinProcessing.Builtin, _ key: String) -> JSONValue? {
    builtins?.planned(builtin)?.options[key]
  }

  /// Writes `configuration.<key>.<option>`; `<key>: false` becomes `{ enabled: false, … }`.
  func setBuiltin(_ builtin: BuiltinProcessing.Builtin, _ key: String, _ value: JSONValue?) {
    var object = JSONObject()
    switch config?.configuration[builtin.configKey] {
    case .object(let existing)?: object = existing
    case .bool(let flag)?: object["enabled"] = .bool(flag)
    default: break
    }
    object[key] = value
    config?.configuration[builtin.configKey] = .object(object)
  }

  func setPlugins(_ plugins: [PluginEntry]) {
    config?.plugins = plugins
  }
}
