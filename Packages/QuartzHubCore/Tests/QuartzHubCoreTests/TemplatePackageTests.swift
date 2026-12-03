import CryptoKit
import Foundation
import Synchronization
import Testing
@testable import QuartzHubCore

/// Against QuartzControl's own templatePackage/ with the real services underneath:
/// `scripts/templates-golden.mjs` built twelve projects (recorded in `initial.json`, binary files
/// once in `blobs.json`), exported the source, and planned and imported four packages into the
/// others with both strategies: the source's export, qc-basic.qtpl, a folder of the format before
/// 1 and a hostile one. Each step's answer, the files it changed, the commands and the snapshots
/// are compared. Here the packages imported are QuartzHub's own exports, so the round trip counts.
@Suite(.serialized, .enabled(if: HelperRuntime.available && FileManager.default.fileExists(atPath: "\(HelperRuntime.runtime.helpers)/locale-edit.cjs"),
                             "Runtime/ oder Helpers/dist fehlt: scripts/fetch-runtime.sh, scripts/build-helpers.sh"))
struct TemplatePackageTests {
  static let fixtures = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures/templates")
  /// QuartzControl 1.3.0's qc-basic.qtpl, the package `scripts/templates-golden.mjs` imported (from
  /// QuartzControl's `resources/templates`). The shipped copy moves on (Quartz 5.1); this one is the
  /// input the recorded steps belong to.
  static let basic = NodePath.normalize("\(NodePath.dirname(#filePath))/Fixtures/templates/qc-basic-1.3.0.qtpl")

  final class Recorder: Sendable {
    struct State {
      var commands: [[String]] = []
      var snapshots: [[JSONValue]] = []
    }
    let state = Mutex(State())
    func command(_ words: [String]) { state.withLock { $0.commands.append(words) } }
  }

  static func sha(_ data: Data) -> String { SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined() }

  /// The golden's `describeFile` and `brief` in one: short UTF-8 text as text, else sha and length.
  static func brief(_ data: Data, mask: (String) -> String) -> JSONValue {
    if let text = String(data: data, encoding: .utf8), !text.contains("\0"), data.count <= 200_000 {
      let masked = mask(text)
      if masked.utf16.count > 4000 { return .object(JSONObject([("sha256", .string(sha(Data(masked.utf8)))), ("length", .number(Double(masked.utf8.count)))])) }
      return .object(JSONObject([("text", .string(masked))]))
    }
    return .object(JSONObject([("sha256", .string(sha(data))), ("length", .number(Double(data.count)))]))
  }

  static func tree(_ root: String, mask: (String) -> String) -> [String: JSONValue] {
    var out: [String: JSONValue] = [:]
    func walk(_ dir: String, _ prefix: String) {
      for entry in LayoutFrames.directoryEntriesWithKind(dir) where entry.name != ".git" {
        let full = "\(dir)/\(entry.name)"
        let rel = prefix + entry.name
        switch entry.kind {
        case .link: out[rel] = .object(JSONObject([("link", .string(mask((try? FileManager.default.destinationOfSymbolicLink(atPath: full)) ?? "")))]))
        case .directory:
          out[rel] = .object(JSONObject([("dir", .bool(true))]))
          walk(full, rel + "/")
        default:
          if let data = LayoutFramesTests.quartzControlsForm(rel, FileManager.default.contents(atPath: full) ?? Data()) { out[rel] = brief(data, mask: mask) }
        }
      }
    }
    walk(root, "")
    return out
  }

  static func build(_ root: String, _ files: JSONObject, blobs: JSONObject, work: String) throws {
    try Posix.mkdirs(root)
    for path in files.keys {
      let spec = files[path]!
      let url = "\(root)/\(path)"
      if spec["dir"] != nil {
        try Posix.mkdirs(url)
      } else if let link = spec["link"]?.stringValue {
        try Posix.mkdirs(NodePath.dirname(url))
        try Posix.symlink(link.replacingOccurrences(of: "@W@", with: work, options: .literal), url)
      } else {
        try Posix.mkdirs(NodePath.dirname(url))
        let data = if let text = spec["text"]?.stringValue { Data(text.replacingOccurrences(of: "@W@", with: work, options: .literal).utf8) }
          else { Data(base64Encoded: blobs[spec["blob"]!.stringValue!]!.stringValue!)! }
        try Posix.write(url, data)
      }
    }
  }

  /// Every string with QuartzControl's `mainT` stand-ins as the sentences they stand for.
  static func rendered(_ value: JSONValue) -> JSONValue { FontServiceTests.rendered(value) }

  /// QuartzControl's answer as QuartzHub gives it since core 3 (docs/plan-themes-core-3.md, step 5):
  /// the theme part needs and installs no `@quartz-themes/<id>`, and installs no core either (the
  /// project's own is core 3, `core3Stub`). The manifest of a package QuartzControl made stays as
  /// written. Every other line of the golden stays QuartzControl's.
  static func asCore3(_ value: JSONValue) -> JSONValue {
    func themePackage(_ name: String?) -> Bool { name?.hasPrefix("@quartz-themes/") ?? false }
    switch value {
    case .array(let items): return .array(items.map(asCore3))
    case .object(let object):
      var out = JSONObject()
      for key in object.keys {
        // A package QuartzControl made is read as it was written; one this run exported is QuartzHub's.
        let foreign = key == "manifest" && object[key]?["createdBy"]?["app"] == .string("QuartzControl")
        var item = foreign ? object[key]! : asCore3(object[key]!)
        if key == "requires", case .array(let list) = item {
          item = .array(list.filter { !themePackage($0["name"]?.stringValue) || $0["name"]?.stringValue == "@quartz-themes/core" })
        }
        if key == "missingPackages", case .array(let list) = item { item = .array(list.filter { !themePackage($0["name"]?.stringValue) }) }
        out[key] = item
      }
      return .object(out)
    default: return value
    }
  }

  static func commandsAsCore3(_ value: JSONValue?) -> JSONValue? {
    guard case .array(let commands)? = value else { return value }
    return .array(commands.compactMap { command in
      guard case .array(let parts) = command, parts.first == .string("npm"), parts.count > 1, parts[1] == .string("install") else { return command }
      let kept = parts.filter { !($0.stringValue?.hasPrefix("@quartz-themes/") ?? false) }
      return kept.count > 2 ? .array(kept) : nil
    })
  }

  /// What `QuartzFeatures.themesCore3` reads: core 3 declares `resolveTheme`.
  static func core3Stub(_ root: String) throws {
    let dir = "\(root)/node_modules/@quartz-themes/core/dist"
    try Posix.mkdirs(dir)
    try Posix.write("\(dir)/index.d.ts", Data("declare function resolveTheme(spec: string): Promise<unknown>;\n".utf8))
  }

  static func masked(_ value: JSONValue, _ work: String) -> JSONValue {
    switch value {
    case .string(let text): .string(text.replacingOccurrences(of: work, with: "@W@", options: .literal))
    case .array(let items): .array(items.map { masked($0, work) })
    case .object(let object): .object(JSONObject(object.keys.map { ($0, masked(object[$0]!, work)) }))
    default: value
    }
  }

  static func unpacked(_ file: String, mask: (String) -> String) throws -> JSONValue {
    let files = try ZipArchive.read(contentsOf: file)
    var out = JSONObject()
    for name in files.names {
      let data = files[name]!
      if JSText.endsWith(name, ".json") {
        var value = try JSJSON.parse(data)
        if name == "manifest.json", case .object(var manifest) = value {
          manifest["createdAt"] = .string("@DATE@")
          manifest["createdBy"] = .string("@APP@")
          value = .object(manifest)
        }
        out[name] = name == "manifest.json" ? .object(JSONObject([("json", value)])) : .object(JSONObject([("json", value), ("raw", brief(data, mask: mask))]))
      } else {
        out[name] = brief(data, mask: mask)
      }
    }
    return .object(JSONObject([("names", .array(files.names.map(JSONValue.string))), ("files", .object(out))]))
  }

  @Test func replaysQuartzControlsSteps() async throws {
    let scratch = try HostPathTests.Scratch(umlaut: true)
    // The golden's work folder was a realpath; links and config entries carry it.
    let work = Self.realpath(scratch.path)
    let mask = { (text: String) in text.replacingOccurrences(of: work, with: "@W@", options: .literal) }
    let initial = try JSJSON.parse(Data(contentsOf: Self.fixtures.appendingPathComponent("initial.json"))).objectValue!
    let blobs = try JSJSON.parse(Data(contentsOf: Self.fixtures.appendingPathComponent("blobs.json"))).objectValue!
    var roots: [String: String] = [:]
    for name in initial.keys {
      let root = "\(work)/\(name)"
      try Self.build(root, initial[name]!.objectValue!, blobs: blobs, work: work)
      try Self.core3Stub(root)
      roots[name] = root
    }

    let recorder = Recorder()
    let environment = await ToolEnvironment.resolve(runtime: .repository, nodeMode: .embedded)
    let read: LayoutFrames.ReadConfig = { try await ConfigFile.read(project: $0, runtime: .repository) }
    let plugins = LayoutFrames.Plugins(add: { source, _, _ in
      recorder.command(["quartz", "plugin", "add", source])
      return PluginCommands.Result(success: true, output: "")
    }, remove: { name, _ in
      recorder.command(["quartz", "plugin", "remove", name])
      return PluginCommands.Result(success: true, output: "")
    })
    let templates = TemplatePackage(
      runtime: .repository, locales: LocaleFiles(environment: environment), frames: LayoutFrames(readConfig: read, plugins: plugins),
      fonts: FontService(readConfig: read),
      npm: { arguments, project in
        recorder.command(["npm"] + arguments)
        for name in arguments.dropFirst() {
          let dir = "\(project)/node_modules/\(name)"
          try? Posix.mkdirs(dir)
          try? Posix.write("\(dir)/package.json", Data((JSJSON.compact(.object(JSONObject([("name", .string(name)), ("version", .string("0.0.0-stub"))]))) + "\n").utf8))
        }
        return PluginCommands.Result(success: true, output: "added \(arguments.count - 1) packages")
      },
      addPlugin: { source, project in
        recorder.command(["quartz", "plugin", "add", source])
        // The real CLI appends a bare entry of its own, as the golden's does.
        if var config = try? await ConfigFile.read(project: project, runtime: .repository) {
          config.plugins.append(PluginEntry(object: JSONObject([("source", .string(source)), ("enabled", .bool(true))])))
          try? await ConfigFile.write(config, project: project, runtime: .repository)
        }
        return PluginCommands.Result(success: true, output: "")
      },
      head: { project in
        let result = await ProcessRunner.run(environment.command("git", ["rev-parse", "--short", "HEAD"], in: project, timeout: .seconds(30)))
        return result.success ? JS.trim(result.output) : nil
      },
      snapshot: { _, kind, label in recorder.state.withLock { $0.snapshots.append([.string(kind), .string(label)]) } },
      app: ("QuartzHub", "0.0.0-test"))

    var before: [String: [String: JSONValue]] = [:]
    for (name, root) in roots { before[name] = Self.tree(root, mask: mask) }
    let steps = try JSJSON.parse(Data(contentsOf: Self.fixtures.appendingPathComponent("steps.json"))).arrayValue ?? []
    #expect(steps.count == 31)
    for (index, step) in steps.enumerated() {
      let on = step["on"]!.stringValue!, call = step["call"]!.stringValue!
      let args = step["args"]?.arrayValue ?? []
      let label = "\(index) \(on) \(call) \(args.first.map { JSJSON.compact($0) } ?? "")"
      let root = roots[on]!
      recorder.state.withLock { $0 = Recorder.State() }
      func packagePath(_ value: JSONValue) -> String {
        let text = value.stringValue!
        if text == "@BASIC@" { return Self.basic }
        if text.hasPrefix("@W@") { return text.replacingOccurrences(of: "@W@", with: work, options: .literal) }
        return "\(roots["packages"]!)/\(text)"
      }
      var got: JSONValue = .null
      do {
        switch call {
        case "inspectProject": got = .array(await templates.inspect(project: root).map(\.json))
        case "exportPackage":
          let options = args[2]
          let file = "\(roots["packages"]!)/\(args[1].stringValue!)"
          let exported = try await templates.export(project: roots[args[0].stringValue!]!, to: file, name: options["name"]!.stringValue!,
                                                    description: options["description"]?.stringValue, parts: options["parts"]!.arrayValue!.compactMap(\.stringValue),
                                                    scope: TemplatePackage.TranslationScope(rawValue: options["translationScope"]!.stringValue!)!)
          got = .object(JSONObject([("parts", .array(exported.parts.map(\.json))), ("unpacked", try Self.unpacked(file, mask: mask))]))
        case "planImport":
          if let plan = try await templates.plan(project: root, package: packagePath(args[0])) {
            var manifest = plan.manifest
            let name = args[0].stringValue!
            if !name.hasPrefix("@"), case .object(var object) = manifest, ["Quelle", "Teil", "Leer"].contains(object["name"]?.stringValue ?? "") {
              object["createdAt"] = .string("@DATE@")
              object["createdBy"] = .string("@APP@")
              manifest = .object(object)
            }
            got = .object(JSONObject([("manifest", manifest), ("parts", .array(plan.parts.map(\.json))), ("unknownParts", .array(plan.unknownParts)),
                                      ("legacy", .bool(plan.legacy))]))
          }
        case "importPackage":
          let result = try await templates.importPackage(project: root, package: packagePath(args[0]), parts: args[1].arrayValue!.compactMap(\.stringValue),
                                                         strategy: TemplatePackage.Strategy(rawValue: args[2].stringValue!)!)
          got = .object(JSONObject([("success", .bool(result.success)), ("warnings", .array(result.warnings.map(JSONValue.string)))]))
        case "slugifyFileName":
          got = .array([" Mein Paket: Ä/ö ", "", "---", "Basis-Template 2", "ÄÖÜ"].map { .string(TemplatePackage.slugifyFileName($0)) })
        default: Issue.record("\(label): unbekannter Schritt")
        }
      } catch {
        got = .object(JSONObject([("threw", .string(TemplatePackage.message(error)))]))
      }
      got = Self.masked(got, work)
      let expected = Self.asCore3(Self.rendered(step["result"] ?? .null))
      #expect(JSJSON.compact(got) == JSJSON.compact(expected), "\(label): \(firstDifference(JSJSON.compact(got), JSJSON.compact(expected)))")

      let after = Self.tree(root, mask: mask)
      var changed: [String: JSONValue] = [:]
      for path in Set(before[on]!.keys).union(after.keys) where before[on]![path] != after[path] {
        changed[path] = JSText.endsWith(path, ".qtpl") && after[path] != nil ? .object(JSONObject([("package", .bool(true))])) : (after[path] ?? .null)
      }
      before[on] = after
      var wanted: [String: JSONValue] = [:]
      if case .object(let files)? = step["changed"] {
        // The stub made node_modules/@quartz-themes before the first step; QuartzControl's npm made it here.
        for key in files.keys where !["node_modules", "node_modules/@quartz-themes"].contains(key) && !key.hasPrefix("node_modules/@quartz-themes/") {
          wanted[key] = Self.rendered(files[key]!)
        }
      }
      for path in Set(changed.keys).union(wanted.keys).sorted() where changed[path] != wanted[path] {
        Issue.record("\(label): \(path): \(changed[path].map { JSJSON.compact($0) }?.prefix(300) ?? "fehlt") statt \(wanted[path].map { JSJSON.compact($0) }?.prefix(300) ?? "fehlt")")
      }
      let commands = recorder.state.withLock { $0.commands }.map { $0.map(mask) }
      #expect(JSONValue.array(commands.map { .array($0.map(JSONValue.string)) }) == Self.commandsAsCore3(step["commands"]), "\(label): Befehle \(commands)")
      let snapshots = recorder.state.withLock { $0.snapshots }
      #expect(JSONValue.array(snapshots.map(JSONValue.array)) == step["snapshots"], "\(label): Snapshots")
    }
  }

  static func realpath(_ path: String) -> String {
    guard let resolved = Darwin.realpath(path, nil) else { return path }
    defer { free(resolved) }
    return String(cString: resolved)
  }

  /// The live import takes its snapshot from the store, and one that cannot be taken (no git
  /// here) stops it before it writes anything: only the store's own folder is there afterwards.
  @Test func anImportWhoseSnapshotFailsWritesNothing() async throws {
    let scratch = try HostPathTests.Scratch(umlaut: true)
    var environment = await ToolEnvironment.resolve(runtime: .repository, nodeMode: .embedded)
    environment.git = nil
    environment.hostPath = HostPath(entries: ["/nonexistent"], source: .inherited, added: [])
    let templates = TemplatePackage.live(environment: environment, locales: LocaleFiles(environment: environment), frames: LayoutFrames(), fonts: FontService(),
                                         snapshots: .live(environment: environment), appVersion: "0")
    await #expect(throws: SnapshotStore.Failure.self) {
      _ = try await templates.importPackage(project: scratch.path, package: Self.basic, parts: TemplatePackage.partIds, strategy: .packageWins)
    }
    #expect(try FileManager.default.contentsOfDirectory(atPath: scratch.path) == [".quartz-gui"])
  }

  /// Review 2026-11-11 (2), N1: what the package names replaces, Quartz 5.1's `sidebars` it does not
  /// name stays; a package that names it wins.
  @Test func aPackageLayoutKeepsWhatItDoesNotName() throws {
    let project = try JSJSON.parse(Data(#"{"sidebars":{"left":"static"},"groups":{"a":1},"byPageType":{}}"#.utf8)).objectValue!
    let package = try JSJSON.parse(Data(#"{"groups":{"b":2},"byPageType":{"tag":{}}}"#.utf8)).objectValue!
    #expect(JSJSON.compact(.object(TemplatePackage.mergedLayout(project, package))) == #"{"groups":{"b":2},"byPageType":{"tag":{}},"sidebars":{"left":"static"}}"#)
    var naming = package
    naming["sidebars"] = .object(JSONObject([("right", .string("fixed"))]))
    #expect(TemplatePackage.mergedLayout(project, naming)["sidebars"] == naming["sidebars"])
    #expect(TemplatePackage.mergedLayout(nil, package) == package)
  }

  /// `quartz create -t docs` (Quartz 5.1.0's `quartz/cli/templates/docs.yaml`), then the wizard's
  /// default, the basic template: the site keeps its static sidebars. Before, the template's layout
  /// replaced the whole `layout` and the result was the default template (measured by the reviewer).
  @Test func docsWithTheBasicTemplateKeepsItsSidebars() async throws {
    let package = try #require(BuiltinTemplate.developmentCopy)
    let scratch = try HostPathTests.Scratch(umlaut: true)
    let profile = ProfileDirectory("\(scratch.path)/Profil")
    let environment = await ToolEnvironment.resolve(runtime: .repository, nodeMode: .embedded)
    let list = ProjectList(store: ProjectStore(profile: profile), builds: BuildService(logs: LogBuffer(), environment: { environment }),
                           connections: Connections(profile: profile, secrets: MemorySecrets()), runtime: .repository)
    let read: LayoutFrames.ReadConfig = { try await ConfigFile.read(project: $0, runtime: .repository) }
    let stub = PluginCommands.Result(success: true, output: "")
    let templates = TemplatePackage(
      runtime: .repository, locales: LocaleFiles(environment: environment), frames: LayoutFrames(readConfig: read),
      fonts: FontService(readConfig: read), npm: { _, _ in stub }, addPlugin: { _, _ in stub }, head: { _ in nil },
      snapshot: { _, _, _ in }, app: ("QuartzHub", "0.0.0-test"))
    let docs = try Posix.read(NodePath.normalize("\(NodePath.dirname(#filePath))/Fixtures/templates/quartz-5.1.0-docs.yaml"))
    var options = ProjectCreator.Options(targetDirectory: "\(scratch.path)/Docs-\u{DC}")
    options.template = .docs
    let outcome = await ProjectCreation.run(
      options, template: .init(path: package, withContent: false), appLanguage: "de",
      environment: environment, list: list, templates: templates,
      create: { options, _ in
        try? Posix.mkdirs("\(options.targetDirectory)/content")
        try? Posix.write(ConfigFile.path(project: options.targetDirectory), docs)
        return ProjectCreator.Result(success: true, output: "")
      })
    #expect(outcome.projectId != nil, "\(outcome.failure ?? "")")
    let config = try await ConfigFile.read(project: options.targetDirectory, runtime: .repository)
    #expect(config.layout?["sidebars"].map { JSJSON.compact($0) } == #"{"left":"static","right":"static"}"#)
    #expect(config.layout?["groups"] != nil)
  }

  /// The basic package (quartz-fonts off, fonts "local" in theme.fontOrigin only) into a project
  /// whose Quartz has the fonts built in (5.2): the built-in loads locally too, and the absorbed
  /// plugin is not installed. Into the same project without fonts.ts: neither (the replay above).
  @Test func onQuartz52TheBasicPackageKeepsTheFontsLocal() async throws {
    let scratch = try HostPathTests.Scratch(umlaut: true)
    let work = Self.realpath(scratch.path)
    let initial = try JSJSON.parse(Data(contentsOf: Self.fixtures.appendingPathComponent("initial.json"))).objectValue!
    let blobs = try JSJSON.parse(Data(contentsOf: Self.fixtures.appendingPathComponent("blobs.json"))).objectValue!
    let environment = await ToolEnvironment.resolve(runtime: .repository, nodeMode: .embedded)
    let read: LayoutFrames.ReadConfig = { try await ConfigFile.read(project: $0, runtime: .repository) }
    let stub = PluginCommands.Result(success: true, output: "")
    let installed = Mutex<[[String]]>([])
    let templates = TemplatePackage(
      runtime: .repository, locales: LocaleFiles(environment: environment), frames: LayoutFrames(readConfig: read),
      fonts: FontService(readConfig: read), npm: { arguments, _ in installed.withLock { $0.append(arguments) }; return stub },
      addPlugin: { _, _ in stub }, head: { _ in nil }, snapshot: { _, _, _ in }, app: ("QuartzHub", "0.0.0-test"))
    for (name, quartz52) in [("p52", true), ("p51", false)] {
      let project = "\(work)/\(name)"
      try Self.build(project, initial["own"]!.objectValue!, blobs: blobs, work: work)
      try Posix.mkdirs("\(project)/quartz/plugins/builtins")
      try Posix.write("\(project)/quartz/plugins/builtins/index.ts", Data())
      if quartz52 { try Posix.write("\(project)/quartz/plugins/builtins/fonts.ts", Data()) }
      installed.withLock { $0 = [] }
      _ = try await templates.importPackage(project: project, package: Self.basic, parts: ["appearance", "plugins"], strategy: .packageWins)
      let config = try await ConfigFile.read(project: project, runtime: .repository)
      #expect(config.theme["fontOrigin"] == .string("local"))
      let calls = installed.withLock { $0 }.flatMap { $0 }
      if quartz52 {
        #expect(config.configuration["fonts"] == .object(JSONObject([("fontOrigin", .string("local"))])))
        #expect(!calls.contains("@quartz-community/quartz-fonts"), "\(calls)")
        // The old package left its quartz-fonts entry, off: Quartz's fonts are off by it alone.
        #expect(FontDelivery.fontsOffOnlyByOldEntry(config, .quartz52))
        // Today's package brings Quartz's fonts: its appearance turns them on (00_test, 2026-11-22).
        let today = try #require(BuiltinTemplate.developmentCopy)
        _ = try await templates.importPackage(project: project, package: today, parts: ["appearance"], strategy: .packageWins)
        let after = try await ConfigFile.read(project: project, runtime: .repository)
        #expect(after.configuration["fonts"] == .object(JSONObject([("fontOrigin", .string("local")), ("interface", .string("Noto Sans")),
                                                                    ("enabled", .bool(true))])))
        #expect(FontDelivery.fontsBuiltin(after, .quartz52)?.enabled == true)
      } else {
        #expect(config.configuration["fonts"] == nil)
        #expect(calls.contains("@quartz-community/quartz-fonts"), "the counter-check: on 5.1 it is a plugin, \(calls)")
      }
    }
  }

  /// The theme part since core 3: the entry alone, nothing installed; a project without core 3 gets
  /// neither entry nor package, and the choice and the import say why.
  @Test func theThemePartNeedsCore3AndInstallsNothing() async throws {
    let scratch = try HostPathTests.Scratch(umlaut: true)
    let work = Self.realpath(scratch.path)
    let initial = try JSJSON.parse(Data(contentsOf: Self.fixtures.appendingPathComponent("initial.json"))).objectValue!
    let blobs = try JSJSON.parse(Data(contentsOf: Self.fixtures.appendingPathComponent("blobs.json"))).objectValue!
    let environment = await ToolEnvironment.resolve(runtime: .repository, nodeMode: .embedded)
    let read: LayoutFrames.ReadConfig = { try await ConfigFile.read(project: $0, runtime: .repository) }
    let stub = PluginCommands.Result(success: true, output: "")
    let installed = Mutex<[[String]]>([])
    let templates = TemplatePackage(
      runtime: .repository, locales: LocaleFiles(environment: environment), frames: LayoutFrames(readConfig: read),
      fonts: FontService(readConfig: read), npm: { arguments, _ in installed.withLock { $0.append(arguments) }; return stub },
      addPlugin: { _, _ in stub }, head: { _ in nil }, snapshot: { _, _, _ in }, app: ("QuartzHub", "0.0.0-test"))
    for core3 in [true, false] {
      let project = "\(work)/\(core3 ? "drei" : "zwei")"
      try Self.build(project, initial["fresh"]!.objectValue!, blobs: blobs, work: work)
      if core3 { try Self.core3Stub(project) }
      installed.withLock { $0 = [] }
      let plan = try #require(try await templates.plan(project: project, package: Self.basic))
      let part = try #require(plan.parts.first { $0.id == "theme" })
      let result = try await templates.importPackage(project: project, package: Self.basic, parts: ["theme"], strategy: .packageWins)
      let config = try await ConfigFile.read(project: project, runtime: .repository)
      #expect(installed.withLock { $0 }.isEmpty)
      #expect(part.missingPackages.isEmpty)
      if core3 {
        #expect(part.notes.isEmpty && part.additions == [.string("minimal")])
        #expect(result.warnings.isEmpty)
        #expect(config.plugins.contains { $0.source == .string("@quartz-themes/core") && $0.object["options"]?["theme"] == .string("minimal") })
      } else {
        #expect(part.notes == ["themeNeedsCore3"] && part.additions.isEmpty && part.conflicts.isEmpty)
        #expect(result.warnings == ["themeNeedsCore3"])
        #expect(!config.plugins.contains(where: FontDelivery.isThemePlugin))
      }
    }
  }

  /// An own theme (B6) goes with its folder: the entry alone would load nothing. The import writes
  /// the folder before the entry; "Projekt gewinnt" keeps a folder of the name, "Vorlage gewinnt"
  /// changes only the theme's files.
  @Test func anOwnThemeTravelsWithItsFolder() async throws {
    let scratch = try HostPathTests.Scratch(umlaut: true)
    let work = Self.realpath(scratch.path)
    let initial = try JSJSON.parse(Data(contentsOf: Self.fixtures.appendingPathComponent("initial.json"))).objectValue!
    let blobs = try JSJSON.parse(Data(contentsOf: Self.fixtures.appendingPathComponent("blobs.json"))).objectValue!
    let environment = await ToolEnvironment.resolve(runtime: .repository, nodeMode: .embedded)
    let read: LayoutFrames.ReadConfig = { try await ConfigFile.read(project: $0, runtime: .repository) }
    let stub = PluginCommands.Result(success: true, output: "")
    let templates = TemplatePackage(
      runtime: .repository, locales: LocaleFiles(environment: environment), frames: LayoutFrames(readConfig: read),
      fonts: FontService(readConfig: read), npm: { _, _ in stub }, addPlugin: { _, _ in stub }, head: { _ in nil },
      snapshot: { _, _, _ in }, app: ("QuartzHub", "0.0.0-test"))
    let source = "\(work)/quelle", target = "\(work)/ziel"
    for project in [source, target] {
      try Self.build(project, initial["fresh"]!.objectValue!, blobs: blobs, work: work)
      try Self.core3Stub(project)
    }
    try await ThemeAuthoring.create(project: source, name: "Grün", start: .basis)
    let config = try await ConfigFile.read(project: source, runtime: .repository)
    try await ConfigFile.write(ThemeAuthoring.using(config, name: "Grün", copies: []), project: source, runtime: .repository)
    let package = "\(work)/grün.qtpl"
    let exported = try await templates.export(project: source, to: package, name: "Grün", parts: ["theme"], scope: .changed)
    #expect(exported.parts.first?.stats["files"] == .number(3))

    let plan = try #require(try await templates.plan(project: target, package: package)?.parts.first { $0.id == "theme" })
    #expect(plan.additions == [.string("./themes/Grün"), .string("themes/Grün/theme.css"), .string("themes/Grün/manifest.json"), .string("themes/Grün/LICENSE")])
    _ = try await templates.importPackage(project: target, package: package, parts: ["theme"], strategy: .packageWins)
    let folder = ThemeAuthoring.folder(project: target, name: "Grün")
    for file in ["theme.css", "manifest.json", "LICENSE"] {
      #expect(try Posix.read(NodePath.join(folder, file)) == Posix.read(NodePath.join(ThemeAuthoring.folder(project: source, name: "Grün"), file)), "\(file)")
    }
    #expect(ThemeAuthoring.active(try await ConfigFile.read(project: target, runtime: .repository)) == "Grün")
    let again = try #require(try await templates.plan(project: target, package: package)?.parts.first { $0.id == "theme" })
    #expect(again.notes.filter { $0.hasPrefix("identical:") }.count == 3 && again.conflicts == [.string("./themes/Grün")])

    // The project's own changes: kept under projectWins, replaced under packageWins.
    let css = NodePath.join(folder, "theme.css")
    try Posix.write(css, Data("/* meins */\n".utf8))
    let kept = try await templates.importPackage(project: target, package: package, parts: ["theme"], strategy: .projectWins)
    #expect(kept.warnings == ["themeFolderKept:Grün", "themeSkipped"])
    #expect(String(decoding: try Posix.read(css), as: UTF8.self) == "/* meins */\n")
    _ = try await templates.importPackage(project: target, package: package, parts: ["theme"], strategy: .packageWins)
    #expect(try Posix.read(css) == Posix.read(NodePath.join(ThemeAuthoring.folder(project: source, name: "Grün"), "theme.css")))

    // A name that leaves themes/, or a link on the way, is not written.
    #expect(TemplatePackage.ownThemeTarget(target, "../x") == nil && TemplatePackage.ownThemeTarget(target, "..") == nil)
    try Posix.symlink(work, "\(source)/themes/Link")
    #expect(TemplatePackage.ownThemeTarget(source, "Link") == nil)
  }

  /// The Basis-Template since B6d: a new project gets QuartzHub Basis as its own theme, made from the
  /// template's own colors, and the site's part of content.scss and callouts.scss, so there is
  /// nothing left to move (`ThemeMigration`).
  @Test func theBasisTemplateBringsQuartzHubBasis() async throws {
    let package = try #require(BuiltinTemplate.developmentCopy)
    let scratch = try HostPathTests.Scratch(umlaut: true)
    let work = Self.realpath(scratch.path)
    let initial = try JSJSON.parse(Data(contentsOf: Self.fixtures.appendingPathComponent("initial.json"))).objectValue!
    let blobs = try JSJSON.parse(Data(contentsOf: Self.fixtures.appendingPathComponent("blobs.json"))).objectValue!
    let environment = await ToolEnvironment.resolve(runtime: .repository, nodeMode: .embedded)
    let read: LayoutFrames.ReadConfig = { try await ConfigFile.read(project: $0, runtime: .repository) }
    let stub = PluginCommands.Result(success: true, output: "")
    let templates = TemplatePackage(
      runtime: .repository, locales: LocaleFiles(environment: environment), frames: LayoutFrames(readConfig: read),
      fonts: FontService(readConfig: read), npm: { _, _ in stub }, addPlugin: { _, _ in stub }, head: { _ in nil },
      snapshot: { _, _, _ in }, app: ("QuartzHub", "0.0.0-test"))
    let project = "\(work)/neu"
    try Self.build(project, initial["fresh"]!.objectValue!, blobs: blobs, work: work)
    try Self.core3Stub(project)
    let result = try await templates.importPackage(project: project, package: package, parts: ["appearance", "theme", "styles"], strategy: .packageWins)
    #expect(result.warnings.isEmpty)
    let config = try await ConfigFile.read(project: project, runtime: .repository)
    #expect(ThemeAuthoring.active(config) == "QuartzHub Basis")
    let css = try ThemeAuthoring.readCss(project: project, name: "QuartzHub Basis")
    // The rules are today's, not the ones of an earlier release (scripts/template-theme-rules.mjs).
    #expect(css.hasSuffix(try ThemeAuthoring.basisRules()))
    // The blocks say the template's colors: following them changes nothing.
    #expect(ThemeAuthoring.declarations(css, block: "colors") == ThemeAuthoring.blocks(from: config).colors)
    #expect(try await ThemeAuthoring.follow(project: project, name: "QuartzHub Basis", config: config) == [])
    #expect(ThemeAuthoring.licenseTitle(project: project, name: "QuartzHub Basis") == "MIT License")
    let plan = try ThemeMigration.plan(project: project, config: config)
    #expect(plan.themeExists && plan.sheets == [.current("content.scss"), .current("callouts.scss")])
  }

  /// One run with a strategy per part (user, 2026-11-22) writes what two runs wrote before, one per
  /// strategy, the parts in the same order: "own" has frames, presets, styles and variables of its
  /// own, so both strategies change something.
  @Test func aRunWithAStrategyPerPartWritesWhatTwoRunsWrote() async throws {
    let scratch = try HostPathTests.Scratch(umlaut: true)
    let work = Self.realpath(scratch.path)
    let mask = { (text: String) in text.replacingOccurrences(of: work, with: "@W@", options: .literal) }
    let initial = try JSJSON.parse(Data(contentsOf: Self.fixtures.appendingPathComponent("initial.json"))).objectValue!
    let blobs = try JSJSON.parse(Data(contentsOf: Self.fixtures.appendingPathComponent("blobs.json"))).objectValue!
    let one = "\(work)/one", two = "\(work)/two"
    try Self.build(one, initial["own"]!.objectValue!, blobs: blobs, work: work)
    try Self.build(two, initial["own"]!.objectValue!, blobs: blobs, work: work)
    let environment = await ToolEnvironment.resolve(runtime: .repository, nodeMode: .embedded)
    let read: LayoutFrames.ReadConfig = { try await ConfigFile.read(project: $0, runtime: .repository) }
    let stub = PluginCommands.Result(success: true, output: "")
    let templates = TemplatePackage(
      runtime: .repository, locales: LocaleFiles(environment: environment), frames: LayoutFrames(readConfig: read),
      fonts: FontService(readConfig: read), npm: { _, _ in stub }, addPlugin: { _, _ in stub }, head: { _ in nil },
      snapshot: { _, _, _ in }, app: ("QuartzHub", "0.0.0-test"))
    // In TemplatePackage.partIds order, the first strategy's parts all before the second's.
    let package = ["frames", "theme", "appearance"], project = ["presets", "styles", "cssVariables"]
    var choices: [String: TemplatePackage.Strategy] = [:]
    for id in package { choices[id] = .packageWins }
    for id in project { choices[id] = .projectWins }
    let mixed = try await templates.importPackage(project: one, package: Self.basic, choices: choices)
    let first = try await templates.importPackage(project: two, package: Self.basic, parts: package, strategy: .packageWins)
    let second = try await templates.importPackage(project: two, package: Self.basic, parts: project, strategy: .projectWins)
    #expect(mixed.warnings == first.warnings + second.warnings)
    let a = Self.tree(one, mask: mask), b = Self.tree(two, mask: mask)
    #expect(a.count > 0)
    for path in Set(a.keys).union(b.keys).sorted() where a[path] != b[path] {
      Issue.record("\(path): \(a[path].map { JSJSON.compact($0) }?.prefix(200) ?? "fehlt") statt \(b[path].map { JSJSON.compact($0) }?.prefix(200) ?? "fehlt")")
    }
    // The counter-check: all of them under "Vorlage gewinnt" writes something else, so the second
    // strategy did reach its parts.
    let three = "\(work)/three"
    try Self.build(three, initial["own"]!.objectValue!, blobs: blobs, work: work)
    _ = try await templates.importPackage(project: three, package: Self.basic, parts: package + project, strategy: .packageWins)
    let c = Self.tree(three, mask: mask)
    #expect(a.keys.contains { a[$0] != c[$0] })
  }
}
