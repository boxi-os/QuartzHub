import Darwin
import Foundation

/// The absolute paths into a project that the project itself records, and pointing them at where
/// the project is now. A port of `projectPaths.ts`.
///
/// An authored frame is a plugin whose source is an absolute path into the project it was authored
/// in, and three places record that path: the plugin entry's `source` in quartz.config.yaml,
/// `source` and `resolved` in quartz.lock.json, and the symlink `.quartz/plugins/<id>` that
/// `quartz plugin add` laid down. Duplicating copies them verbatim (the copy built from the
/// original's frames), and renaming or moving left all three naming a folder that is gone
/// (QuartzControl's BEFUNDE 8). Every path inside the old folder is rewritten, not only the
/// frames; a plugin installed from elsewhere on disk means the same in both places.
public enum ProjectPaths {
  /// After a duplicate or a relocate: every recorded path inside `from` moves to `to`.
  ///
  /// Inside means by bytes, as Node's `relative` compares: a path in the other Unicode form is
  /// another folder to QuartzControl.
  public static func repointProjectPaths(from: String, to: String, runtime: RuntimeLocation = .current) async throws {
    let base = FramePaths.resolve(from)
    let prefix = Array((base == "/" ? "/" : base + "/").utf8)
    try await rewriteRecordedPaths(project: to, runtime: runtime) { path in
      guard path.hasPrefix("/") else { return nil }
      let absolute = FramePaths.resolve(path)
      let relative: String
      if Array(absolute.utf8) == Array(base.utf8) {
        relative = ""
      } else if absolute.utf8.starts(with: prefix) {
        relative = String(decoding: absolute.utf8.dropFirst(prefix.count), as: UTF8.self)
        // Node's `relative(...).startsWith('..')`, which also takes a child named `..x` as outside.
        if relative.hasPrefix("..") { return nil }
      } else {
        return nil
      }
      return FramePaths.resolve(to + "/" + relative)
    }
  }

  /// The same three places, driven by the frame pattern instead of a prefix, for when there is no
  /// `from`: a restored snapshot (its config and lockfile hold the path of the moment they were
  /// recorded; QuartzControl found it in 8 of 8 and 6 of 7 snapshots of two projects), a folder
  /// copied outside the app, the build door. The rule and its limit are `FramePaths.ownFramePath`.
  public static func repointAuthoredFrames(project: String, runtime: RuntimeLocation = .current) async throws {
    try await rewriteRecordedPaths(project: project, runtime: runtime) { FramePaths.ownFramePath(project: project, $0) }
  }

  static func rewriteRecordedPaths(project: String, runtime: RuntimeLocation,
                                   _ rewrite: (String) -> String?) async throws {
    // A folder with no config is not a Quartz project (yet): nothing here to repair.
    guard Posix.exists(ConfigFile.path(project: project)) else { return }

    // Read and write under the config's lock, or a save in between is undone by this write. The
    // CLI's own writes are not under it; they rewrite the file themselves. No snapshot: this is a
    // repair, and a duplicate has no store to write into yet.
    try await ProjectLock.config.run(project) {
      // The file's own entries: a path is recorded in the file, and a duplicate gets here before its
      // node_modules, without which a config with `extends` could not be merged.
      var config = try await ConfigFile.readOwn(project: project, runtime: runtime)
      var changed = false
      for index in config.plugins.indices {
        guard case .string(let source)? = config.plugins[index].source, let next = rewrite(source) else { continue }
        config.plugins[index].object["source"] = .string(next)
        changed = true
      }
      if changed { try await ConfigFile.write(config, project: project, runtime: runtime) }
    }

    try rewriteLockfile(project: project, rewrite)
    try relinkInstalledPlugins(project: project, rewrite)
  }

  /// `source` and `resolved` per entry. A lockfile that cannot be read is not this operation's
  /// problem: the project is no worse off, and `quartz plugin install` is what reports it. Not a
  /// JSONStore file either; it is Quartz's, and nothing here moves it aside.
  static func rewriteLockfile(project: String, _ rewrite: (String) -> String?) throws {
    let url = "\(project)/quartz.lock.json"
    guard case .object(var lock)? = try? PluginCommands.readLockfile(project: project) else { return }
    var changed = false
    func fix(_ entry: JSONValue) -> JSONValue {
      guard case .object(var object) = entry else { return entry }
      for key in ["source", "resolved"] {
        guard case .string(let value)? = object[key], let next = rewrite(value) else { continue }
        object[key] = .string(next)
        changed = true
      }
      return .object(object)
    }
    // `Object.values` of whatever `plugins` is: an object's values or a list's items.
    switch lock["plugins"] {
    case .object(let entries)?:
      // Sorted by key as `writeLockfile` does (`Object.keys(…).sort()`, UTF-16 code units; Quartz 5.3.1
      // and 5.4.2): a lockfile written by hand in another order would otherwise change again on Quartz's next write.
      let keys = entries.keys.sorted { $0.utf16.lexicographicallyPrecedes($1.utf16) }
      lock["plugins"] = .object(JSONObject(keys.map { ($0, fix(entries[$0]!)) }))
    case .array(let entries)?:
      lock["plugins"] = .array(entries.map(fix))
    default:
      return
    }
    // In the CLI's own form (writeLockfile in quartz/cli/plugin-data.js), trailing newline included:
    // without it the next CLI write shows up as a change to a file nobody edited.
    guard changed else { return }
    try JSONStore.writeAtomic(Data((JSJSON.stringify(.object(lock)) + "\n").utf8), to: url)
  }

  /// The links under `.quartz/plugins/`, resolved against their own folder (a link may be
  /// relative, and a dangling one still has a target, which is exactly the case repaired here).
  static func relinkInstalledPlugins(project: String, _ rewrite: (String) -> String?) throws {
    let plugins = "\(project)/.quartz/plugins"
    guard let names = try? FileManager.default.contentsOfDirectory(atPath: plugins) else { return }
    for name in names.sorted() {
      let link = "\(plugins)/\(name)"
      var info = stat()
      guard lstat(link, &info) == 0, (info.st_mode & S_IFMT) == S_IFLNK,
            let target = try? Posix.readlink(link) else { continue }
      let absolute = target.hasPrefix("/") ? FramePaths.resolve(target) : FramePaths.resolve(plugins + "/" + target)
      guard let next = rewrite(absolute) else { continue }
      try Posix.unlink(link)
      // symlink(2): createSymbolicLink decomposed the new target.
      try Posix.symlink(next, link)
    }
  }
}
