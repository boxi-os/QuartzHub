import Darwin
import Foundation
import Synchronization
import Testing
@testable import QuartzHubCore

/// Against QuartzControl's own updateService.ts with real git (`scripts/core-update-golden.mjs`):
/// 30 scenes over a local upstream with six branches, npm as `Fixtures/core-update/npm-stub.cjs`
/// (the same file, the same Node), npx as the same script. After each step the answer, the calls of
/// npm, npx and the snapshot, and the state of the project, all compared as QuartzControl left them.
@Suite(.serialized) struct CoreUpdateTests {
  static let fixtures = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("Fixtures/core-update")
  static let file: JSONValue = try! JSJSON.parse(Data(contentsOf: fixtures.appendingPathComponent("steps.json")))

  final class Harness: @unchecked Sendable {
    let scratch: HostPathTests.Scratch
    let work: String
    let environment: ToolEnvironment
    let snapshots = Mutex<[[String]]>([])

    init() throws {
      scratch = try HostPathTests.Scratch()
      work = TemplatePackageTests.realpath(scratch.url.path)
      try SnapshotStoreTests.Harness.write("\(work)/gitconfig", "")
      try Posix.mkdirs("\(work)/bin")
      try Posix.write("\(work)/npm-stub.cjs", try Posix.read(CoreUpdateTests.fixtures.appendingPathComponent("npm-stub.cjs").path))
      let node = "\(RuntimeLocation.repository.nodeBin)/node"
      try SnapshotStoreTests.Harness.write("\(work)/bin/npm", "#!/bin/sh\nexec '\(node)' '\(work)/npm-stub.cjs' \"$@\"\n")
      try SnapshotStoreTests.Harness.write("\(work)/bin/npx", JS.string(CoreUpdateTests.file["npx"]).replacingOccurrences(of: "@W@", with: work, options: .literal))
      chmod("\(work)/bin/npm", 0o755)
      chmod("\(work)/bin/npx", 0o755)
      let when = "2026-11-06T12:00:00+01:00"
      environment = ToolEnvironment(
        base: ["HOME": NSHomeDirectory(), "PATH": "/usr/bin:/bin", "GIT_CONFIG_GLOBAL": "\(work)/gitconfig", "GIT_CONFIG_NOSYSTEM": "1",
               "GIT_EDITOR": "true", "GIT_AUTHOR_NAME": "Jörg Prüfer", "GIT_AUTHOR_EMAIL": "test@example.com",
               "GIT_COMMITTER_NAME": "Jörg Prüfer", "GIT_COMMITTER_EMAIL": "test@example.com", "GIT_AUTHOR_DATE": when, "GIT_COMMITTER_DATE": when],
        hostPath: HostPath(entries: ["\(work)/bin", "/usr/bin", "/bin"], source: .inherited, added: []), nodeMode: .system,
        runtime: .repository, git: nil, bundledGitFailure: nil)
    }

    func path(_ relative: String) -> String { relative.isEmpty ? work : "\(work)/\(relative)" }
    func sub(_ text: String) -> String { text.replacingOccurrences(of: "@W@", with: work, options: .literal) }

    func service() -> CoreUpdate {
      CoreUpdate(environment: environment, snapshot: { [self] _, kind, label in
        self.snapshots.withLock { $0.append([kind, label]) }
        return "snap-1"
      }, templateRepository: path("upstream.git"), target: .branchHead)
    }

    func git(_ args: [String], _ dir: String) async -> CommandResult {
      await ProcessRunner.run(environment.command("git", args, in: dir))
    }

    func act(_ action: JSONValue) async throws {
      let path = action["path"].map { self.path($0.stringValue!) }
      switch action["do"]!.stringValue! {
      case "write": try SnapshotStoreTests.Harness.write(path!, sub(action["text"]!.stringValue!))
      case "mkdir": try Posix.mkdirs(path!)
      case "remove": try? FileManager.default.removeItem(atPath: path!)
      case "symlink":
        try? FileManager.default.removeItem(atPath: path!)
        try Posix.symlink(sub(action["target"]!.stringValue!), path!)
      case "git":
        let result = await git(action["args"]!.arrayValue!.map { sub($0.stringValue!) }, path!)
        if !result.success && action["mayFail"] != .bool(true) { Issue.record("git \(JSJSON.compact(action["args"]!)): \(result.output)") }
      default: Issue.record("unknown action")
      }
    }

    func text(_ path: String) -> JSONValue {
      (try? Posix.read(path)).map { .string(String(decoding: $0, as: UTF8.self)) } ?? .null
    }

    func state(_ dir: String) async -> JSONValue {
      let p = path(dir)
      func out(_ args: [String]) async -> String { JS.trim(await git(args, p).stdout) }
      var content: JSONValue = .null
      if let kind = Posix.kind("\(p)/content") {
        content = kind == .link ? .string("link:\((try? Posix.readlink("\(p)/content")) ?? "")") : .string("folder")
      }
      let status = await git(["status", "--porcelain=v1", "-z", "--untracked-files=all"], p).stdout
      let stash = await git(["stash", "list", "--format=%gd %s"], p).stdout
      return JSONValue.object(JSONObject([
        ("head", .string(await out(["rev-parse", "-q", "--verify", "HEAD"]))), ("parents", .string(await out(["log", "-1", "--format=%P"]))),
        ("subject", .string(await out(["log", "-1", "--format=%s"]))), ("reflog", .string(await out(["reflog", "-1", "--format=%gs"]))),
        ("status", .array(status.components(separatedBy: "\0").filter { !$0.isEmpty }.map(JSONValue.string))),
        ("stash", .array(stash.components(separatedBy: "\n").filter { !$0.isEmpty }.map(JSONValue.string))),
        ("mergeHead", .string(await out(["rev-parse", "-q", "--verify", "MERGE_HEAD"]))),
        ("packageJson", text("\(p)/package.json")), ("lockfile", text("\(p)/package-lock.json")),
        ("note", text("\(p)/.quartz-gui/core-update.json")), ("content", content)
      ])).masked(work)
    }
  }

  static func json(_ result: CoreUpdate.Result) -> JSONValue {
    var fields: [(String, JSONValue)] = [("success", .bool(result.success)), ("output", .string(result.output))]
    if let id = result.snapshotId { fields.append(("snapshotId", .string(id))) }
    if let conflicts = result.conflicts { fields.append(("conflicts", .array(conflicts.map(JSONValue.string)))) }
    return .object(JSONObject(fields))
  }

  static func json(_ status: CoreUpdate.Status) -> JSONValue {
    var fields: [(String, JSONValue)] = [("currentCommit", .string(status.currentCommit)), ("latestCommit", .string(status.latestCommit)),
                                         ("state", .string(status.state.rawValue))]
    if let missing = status.missingCommits { fields.append(("missingCommits", .number(Double(missing)))) }
    if let packages = status.pendingPackages { fields.append(("pendingPackages", .array(packages.map(JSONValue.string)))) }
    return .object(JSONObject(fields))
  }

  /// QuartzControl's sentences are `mainT` stand-ins; rendered here in QuartzHub's catalog.
  static func rendered(_ value: JSONValue) -> JSONValue {
    switch value {
    case .string(let text): .string(QC.render(text, mask: "@W@"))
    case .array(let items): .array(items.map(rendered))
    case .object(let object): .object(JSONObject(object.keys.map { ($0, rendered(object[$0]!)) }))
    default: value
    }
  }

  @Test func replaysQuartzControlsSteps() async throws {
    let harness = try Harness()
    let service = harness.service()
    let steps = Self.file["steps"]!.arrayValue!
    #expect(steps.count == 85)
    for step in steps {
      let name = step["name"]!.stringValue!
      for action in step["setup"]!.arrayValue! { try await harness.act(action) }
      unlink(harness.path("npm-calls.log"))
      unlink(harness.path("npx-calls.log"))
      harness.snapshots.withLock { $0 = [] }
      let dir = step["dir"]!.stringValue!
      let project = URL(fileURLWithPath: harness.path(dir))
      var result: JSONValue = .null
      switch step["op"]!.stringValue! {
      case "update": result = Self.json(try await service.run(project: project.path))
      case "abort":
        let answer = try await service.abort(project: project.path)
        result = .object(JSONObject([("success", .bool(answer.success)), ("output", .string(answer.output)),
                                     ("sentences", .array(answer.sentences.map(JSONValue.string)))]))
      case "status": result = Self.json(await service.status(project: project.path, resolveInstalled: step["args"]?["resolveInstalled"] == .bool(true)))
      case "noteSucceeded": try service.noteInstallSucceeded(project: project.path)
      case "none": break
      default: Issue.record("unknown op")
      }
      var expected = Self.rendered(step["result"]!)
      // QuartzControl splits a refused abort's sentences at "\n\n" and trims them. Its `mainT`
      // stand-in answered JSON, which has no "\n\n", so the split happens here, on the sentences
      // as the catalog says them.
      if step["op"] == .string("abort"), expected["success"] == .bool(false), case .array(let sentences)? = expected["sentences"] {
        let split = sentences.flatMap { JSText.split($0.stringValue!, "\n\n").map(JS.trim).filter { !$0.isEmpty } }
        expected = expected.setting("sentences", .array(split.map(JSONValue.string)))
      }
      #expect(result.masked(harness.work) == expected, "\(name)\n\(JSJSON.compact(result.masked(harness.work)))\n\(JSJSON.compact(expected))")
      let npm = (harness.text(harness.path("npm-calls.log")).stringValue ?? "").components(separatedBy: "\n").filter { !$0.isEmpty }
        .map { try! JSJSON.parse(Data($0.utf8)) }
      #expect(JSONValue.array(npm) == step["npm"], "\(name): npm")
      #expect((harness.text(harness.path("npx-calls.log")).stringValue ?? "").replacingOccurrences(of: harness.work, with: "@W@", options: .literal) == step["npx"]!.stringValue!,
              "\(name): npx")
      #expect(JSONValue.array(harness.snapshots.withLock { $0 }.map { .array($0.map(JSONValue.string)) }) == step["snapshots"], "\(name): snapshots")
      let state = await harness.state(dir)
      #expect(state == step["state"], "\(name): state\n\(JSJSON.compact(state))\n\(JSJSON.compact(step["state"]!))")
    }
  }

  /// `explainGitFailure` over git's texts and the lists the abort hands in.
  @Test func explainsAsQuartzControl() {
    let texts = Self.file["texts"]!
    let cases = Self.file["explained"]!.arrayValue!
    #expect(cases.count == 84)
    for item in cases {
      let lists = item["args"]!.arrayValue!.map { $0.arrayValue!.map { $0.stringValue! } }
      func list(_ i: Int) -> [String] { i < lists.count ? lists[i] : [] }
      let text = texts[item["text"]!.stringValue!]!.stringValue!
      let actual = CoreUpdate.explain(text, editedSinceMerge: list(0), ownStaged: list(1), untrackedInTheWay: list(2),
                                      ownStagedOnMerge: list(3), declaredToAdd: list(4))
      #expect(actual == QC.render(item["result"]!.stringValue!, mask: "@W@"), "\(item["text"]!.stringValue!) \(JSJSON.compact(item["args"]!))")
    }
  }

  /// A second run or abort for the same project while one runs is answered at once, also by
  /// another instance (the Updates page makes a new one when it is opened again).
  @Test func aSecondRunIsTurnedAway() async throws {
    let harness = try Harness()
    final class Flags: @unchecked Sendable {
      let started = Mutex(false)
      let release = Mutex(false)
    }
    let flags = Flags()
    let service = CoreUpdate(environment: harness.environment, snapshot: { _, _, _ in
      flags.started.withLock { $0 = true }
      while !flags.release.withLock({ $0 }) { try await Task.sleep(for: .milliseconds(10)) }
      return nil
    }, templateRepository: harness.path("nowhere.git"), target: .branchHead)
    let project = URL(fileURLWithPath: harness.path("p"))
    try Posix.mkdirs(project.path)
    _ = await harness.git(["init", "-q"], project.path)
    let first = Task { try await service.run(project: project.path) }
    while !flags.started.withLock({ $0 }) { try await Task.sleep(for: .milliseconds(10)) }
    let second = try await service.run(project: project.path)
    let abort = try await service.abort(project: project.path)
    let other = CoreUpdate(environment: harness.environment, snapshot: { _, _, _ in nil }, templateRepository: harness.path("nowhere.git"),
                           target: .branchHead)
    let fromOther = try await other.run(project: project.path)
    let abortFromOther = try await other.abort(project: project.path)
    flags.release.withLock { $0 = true }
    _ = try await first.value
    #expect(second == CoreUpdate.Result(success: false, output: L10n.t("main.updateAlreadyRunning")))
    #expect(abort.sentences == [L10n.t("main.updateAlreadyRunning")])
    #expect(fromOther == second)
    #expect(abortFromOther.sentences == [L10n.t("main.updateAlreadyRunning")])
    #expect(try await service.abort(project: project.path).sentences != [L10n.t("main.updateAlreadyRunning")])
  }

  /// The hint on the Updates page: a quartz-upstream that is not the repository the status asks,
  /// read from the project's git config alone (decision of the user, 2026-11-13).
  @Test func aDivergingUpstreamIsNamed() async throws {
    let harness = try Harness()
    let service = CoreUpdate(environment: harness.environment, snapshot: { _, _, _ in nil },
                             templateRepository: "https://github.com/jackyzha0/quartz.git")
    let project = harness.path("p")
    try Posix.mkdirs(project)
    _ = await harness.git(["init", "-q"], project)
    #expect(await service.divergingUpstream(project: project) == nil, "no remote yet: the run adds it")
    _ = await harness.git(["remote", "add", "quartz-upstream", "https://github.com/jackyzha0/Quartz/"], project)
    #expect(await service.divergingUpstream(project: project) == nil, "the same repository written otherwise")
    _ = await harness.git(["remote", "set-url", "quartz-upstream", "https://github.com/someone/quartz-fork.git"], project)
    #expect(await service.divergingUpstream(project: project) == "https://github.com/someone/quartz-fork.git")
  }

  // MARK: Releases (decisions/phase-5-gleichstand.md, "Kern aus Releases")

  @Test func releasesAreTheVersionTagsWithTheirCommits() {
    let refs: [(commit: String, ref: String)] = [
      ("t51", "refs/tags/v5.1.0"), ("c51", "refs/tags/v5.1.0^{}"),
      ("c50", "refs/tags/v5.0.0"),
      ("c52b", "refs/tags/v5.2.0-beta.1"), ("cx", "refs/tags/vnext"), ("cy", "refs/tags/5.3.0"),
      ("t60", "refs/tags/v6.0.0"), ("c60", "refs/tags/v6.0.0^{}"),
      ("h", "HEAD")
    ]
    let releases = CoreUpdate.releases(refs)
    #expect(Set(releases.map(\.tag)) == ["v5.0.0", "v5.1.0", "v6.0.0"])
    #expect(releases.first { $0.tag == "v5.1.0" }?.commit == "c51", "the peeled line names the commit")
    #expect(CoreUpdate.newest(releases, major: 5) == CoreUpdate.Release(tag: "v5.1.0", commit: "c51", version: "5.1.0"))
    #expect(CoreUpdate.newest(releases, major: nil)?.version == "6.0.0")
    #expect(CoreUpdate.newest(releases, major: 4) == nil)
    // The other order: the peeled line before the tag's own.
    #expect(CoreUpdate.releases([("c", "refs/tags/v1.0.0^{}"), ("t", "refs/tags/v1.0.0")]).first?.commit == "c")
  }

  /// An upstream with v5.0.0 (lightweight), v5.1.0 (annotated), a commit with a prerelease after
  /// it, then v6.0.0; package.json carries the version as Quartz's does.
  func releaseUpstream(_ harness: Harness) async throws -> [String: String] {
    let up = harness.path("up")
    try Posix.mkdirs(up)
    _ = await harness.git(["init", "-q", "-b", "v5"], up)
    var commits: [String: String] = [:]
    for (name, version, tag) in [("c50", "5.0.0", ["v5.0.0"]), ("c51", "5.1.0", ["-a", "v5.1.0", "-m", "Quartz 5.1.0"]),
                                 ("c52", "5.2.0-beta.1", ["v5.2.0-beta.1"]), ("c60", "6.0.0", ["-a", "v6.0.0", "-m", "Quartz 6"])] {
      try SnapshotStoreTests.Harness.write("\(up)/package.json", "{\n  \"name\": \"@jackyzha0/quartz\",\n  \"version\": \"\(version)\"\n}\n")
      try SnapshotStoreTests.Harness.write("\(up)/\(name).txt", name)
      _ = await harness.git(["add", "-A"], up)
      _ = await harness.git(["commit", "-qm", name], up)
      _ = await harness.git(["tag"] + tag, up)
      commits[name] = JS.trim(await harness.git(["rev-parse", "HEAD"], up).stdout)
    }
    return commits
  }

  func project(_ harness: Harness, at commit: String, _ name: String) async throws -> String {
    let project = harness.path(name)
    _ = await harness.git(["clone", "-q", harness.path("up"), project], harness.path(""))
    _ = await harness.git(["reset", "-q", "--hard", commit], project)
    _ = await harness.git(["remote", "remove", "origin"], project)
    _ = await harness.git(["tag", "-d"] + ["v5.0.0", "v5.1.0", "v5.2.0-beta.1", "v6.0.0"], project)
    return project
  }

  @Test func statusAndRunGoToTheNewestReleaseOfTheMajorVersion() async throws {
    let harness = try Harness()
    let commits = try await releaseUpstream(harness)
    let service = CoreUpdate(environment: harness.environment, snapshot: { _, _, _ in "snap" }, templateRepository: harness.path("up"))
    let project = try await project(harness, at: commits["c50"]!, "p")

    let before = await service.status(project: project, resolveInstalled: true)
    #expect(before.state == .behind)
    #expect(before.latestCommit == commits["c51"], "the release, not the branch's head and not 6.0.0")
    #expect(before.release == "5.1.0")
    #expect(before.newerMajor == "6.0.0")
    #expect(before.currentCommit == commits["c50"])
    #expect(before.missingCommits == 1)

    let result = try await service.run(project: project)
    #expect(result.success, "\(result.output)")
    #expect(JS.trim(await harness.git(["rev-parse", "HEAD"], project).stdout) == commits["c51"], "a fast-forward onto the tag's commit")
    #expect(JS.trim(await harness.git(["tag"], project).stdout) == "", "no tags fetched")
    let after = await service.status(project: project)
    #expect(after.state == .upToDate)
    #expect(after.release == "5.1.0")
  }

  /// Checked against 5.0.0: the update stays there, 5.1.0 is named and taken only on request; after
  /// that the project is above the checked release (docs/plan-weniger-nachziehen.md, C).
  @Test func theUpdateStopsAtTheCheckedReleaseUnlessAskedBeyond() async throws {
    let harness = try Harness()
    let commits = try await releaseUpstream(harness)
    let service = CoreUpdate(environment: harness.environment, snapshot: { _, _, _ in "snap" }, templateRepository: harness.path("up"),
                             tested: "5.0.0")
    let project = try await project(harness, at: commits["c50"]!, "p")

    let before = await service.status(project: project)
    #expect(before.state == .upToDate, "at the checked release")
    #expect(before.release == "5.0.0")
    #expect(before.untestedRelease == "5.1.0")
    #expect(before.aboveTested == nil)

    let plain = try await service.run(project: project)
    #expect(plain.success, "\(plain.output)")
    #expect(JS.trim(await harness.git(["rev-parse", "HEAD"], project).stdout) == commits["c50"], "not past the checked release")

    let beyond = try await service.run(project: project, beyondTested: true)
    #expect(beyond.success, "\(beyond.output)")
    #expect(JS.trim(await harness.git(["rev-parse", "HEAD"], project).stdout) == commits["c51"])
    let after = await service.status(project: project)
    #expect(after.state == .upToDate)
    #expect(after.untestedRelease == nil, "the project has it")
    #expect(after.aboveTested == "5.1.0")
  }

  @Test func aProjectNewerThanTheReleaseIsNotTakenBack() async throws {
    let harness = try Harness()
    let commits = try await releaseUpstream(harness)
    let service = CoreUpdate(environment: harness.environment, snapshot: { _, _, _ in "snap" }, templateRepository: harness.path("up"))
    // Made from the branch, after 5.1.0; its package.json still says 5.2.0-beta.1, major 5.
    let project = try await project(harness, at: commits["c52"]!, "p")
    let status = await service.status(project: project)
    #expect(status.state == .upToDate)
    #expect(status.latestCommit == commits["c51"])
  }

  @Test func withoutAReleaseTheStateIsUnknownAndTheRunStopsFirst() async throws {
    let harness = try Harness()
    _ = try await releaseUpstream(harness)
    let snapshots = Mutex(0)
    let service = CoreUpdate(environment: harness.environment, snapshot: { _, _, _ in snapshots.withLock { $0 += 1 }; return "snap" },
                             templateRepository: harness.path("nowhere.git"))
    let project = try await project(harness, at: "HEAD", "p")
    #expect(await service.status(project: project).state == .unknown)
    let result = try await service.run(project: project)
    #expect(result == CoreUpdate.Result(success: false, output: L10n.t("updates.core.noRelease")))
    #expect(snapshots.withLock { $0 } == 0, "nothing written before the release is known")
  }

  @Test func aForkWithoutTheTagIsNamed() async throws {
    let harness = try Harness()
    let commits = try await releaseUpstream(harness)
    let service = CoreUpdate(environment: harness.environment, snapshot: { _, _, _ in "snap" }, templateRepository: harness.path("up"))
    let project = try await project(harness, at: commits["c50"]!, "p")
    // quartz-upstream points to a copy without tags.
    _ = await harness.git(["clone", "-q", "--no-tags", harness.path("up"), harness.path("fork")], harness.path(""))
    _ = await harness.git(["tag", "-d", "v5.0.0", "v5.1.0", "v5.2.0-beta.1", "v6.0.0"], harness.path("fork"))
    _ = await harness.git(["remote", "add", "quartz-upstream", harness.path("fork")], project)
    let result = try await service.run(project: project)
    #expect(!result.success)
    #expect(result.output.hasSuffix("\n\n" + L10n.t("updates.core.releaseMissing", ["tag": "v5.1.0"])), "\(result.output)")
    #expect(JS.trim(await harness.git(["rev-parse", "HEAD"], project).stdout) == commits["c50"])
  }

  @Test func deadlines() {
    #expect(CoreUpdate.Deadlines().fetch == .seconds(60))
    #expect(CoreUpdate.Deadlines().lsRemote == .seconds(20))
  }

  /// QuartzHub's names since 1.1; QuartzControl's are still its own, and only `.branchHead` writes them.
  @Test func namesAreQuartzHubsAndQuartzControlsAreKnown() {
    let release = CoreUpdate.Release(tag: "v5.2.0", commit: "5680044", version: "5.2.0")
    #expect(CoreUpdate.mergeMessage(release) == "Merge Quartz 5.2.0 (via QuartzHub)")
    #expect(CoreUpdate.mergeMessage(nil) == "Merge quartz-upstream (via QuartzControl)")
    #expect(CoreUpdate.stashName == "QuartzHub: core update")
    #expect(CoreUpdate.isOwnMergeSubject("Merge Quartz 5.2.0 (via QuartzHub)"))
    #expect(CoreUpdate.isOwnMergeSubject("Merge quartz-upstream (via QuartzControl)"))
    #expect(!CoreUpdate.isOwnMergeSubject("Merge branch 'v5' of github.com:jackyzha0/quartz"))
    #expect(!CoreUpdate.isOwnMergeSubject("Merge quartz-upstream"))
    #expect(CoreUpdate.isOwnStash("On v5: QuartzHub: core update 5680044"))
    #expect(CoreUpdate.isOwnStash("On v5: QuartzControl: core update 7cfb079"))
    #expect(!CoreUpdate.isOwnStash("WIP on v5: 7cfb079 Notes"))
  }

  /// A release that does not fast-forward is merged under its own name; a stash entry QuartzControl
  /// left behind is still found as the app's, one of the user's is not.
  @Test func aReleaseIsMergedUnderItsNameAndBothStashNamesAreKnown() async throws {
    let harness = try Harness()
    let commits = try await releaseUpstream(harness)
    let service = CoreUpdate(environment: harness.environment, snapshot: { _, _, _ in "snap" }, templateRepository: harness.path("up"))
    let project = try await project(harness, at: commits["c50"]!, "p")
    try SnapshotStoreTests.Harness.write("\(project)/own.txt", "own")
    _ = await harness.git(["add", "own.txt"], project)
    _ = await harness.git(["commit", "-qm", "own"], project)

    let result = try await service.run(project: project)
    #expect(result.success, "\(result.output)")
    #expect(JS.trim(await harness.git(["log", "-1", "--format=%s"], project).stdout) == "Merge Quartz 5.1.0 (via QuartzHub)")
    #expect(JS.trim(await harness.git(["log", "-1", "--format=%P"], project).stdout).contains(commits["c51"]!))

    try SnapshotStoreTests.Harness.write("\(project)/own.txt", "changed")
    _ = await harness.git(["stash", "push", "-m", "QuartzControl: core update \(commits["c51"]!)", "--", "own.txt"], project)
    #expect(await service.stashEntry(project) == "stash@{0}")
    try SnapshotStoreTests.Harness.write("\(project)/own.txt", "foreign")
    _ = await harness.git(["stash", "push", "-m", "something of the user's", "--", "own.txt"], project)
    #expect(await service.stashEntry(project) == "stash@{1}", "the user's entry is not the app's")
  }
}
