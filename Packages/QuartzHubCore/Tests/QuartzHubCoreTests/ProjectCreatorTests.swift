import Foundation
import Testing
@testable import QuartzHubCore

/// Against a local upstream and stand-ins for npm and npx that note their arguments; the real
/// clone from GitHub with the real wizard is a measurement in decisions/phase-3-dienste.md.
@Suite struct ProjectCreatorTests {
  let scratch: HostPathTests.Scratch
  let upstream: String
  let log: String

  init() throws {
    scratch = try HostPathTests.Scratch(umlaut: true)
    upstream = "\(scratch.path)/upstream"
    log = "\(scratch.path)/calls.log"
  }

  /// An upstream with the releases v5.0.0 (lightweight) and v5.1.0 (annotated, two commits: a
  /// shallow clone would have one), then a commit after it with a prerelease and a tag that is no
  /// version; and the stand-ins. Not in `init`, which cannot await.
  func prepare(npm: String = "exit 0", wizard: String = "touch quartz.config.yaml", build: String = "exit 0",
               releases: Bool = true) async throws -> ToolEnvironment {
    let env = ["HOME": NSHomeDirectory(), "PATH": "/usr/bin:/bin", "GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@t",
               "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@t", "GIT_CONFIG_GLOBAL": "/dev/null"]
    let tag = releases ? "git tag" : "true"
    for script in ["git init -q -b v5 upstream", "cd upstream && echo a > a && git add a && git commit -qm one && \(tag) v5.0.0",
                   "cd upstream && echo b > b && git add b && git commit -qm two && \(tag) -a v5.1.0 -m 'Quartz 5.1.0'",
                   "cd upstream && echo c > c && git add c && git commit -qm three && \(tag) v5.2.0-beta.1 && \(tag) vnext"] {
      let result = await ProcessRunner.run(Command("/bin/sh", ["-c", script], in: scratch.path, environment: env))
      try #require(result.success, "\(result.output)")
    }
    let quoted = log
    try scratch.script("bin/npm", "echo \"npm $*\" >> '\(quoted)'\n\(npm)")
    try scratch.script("bin/npx", """
      echo "npx $*" >> '\(quoted)'
      case "$2" in
        create) \(wizard) ;;
        build) \(build) ;;
      esac
      """)
    let hostPath = HostPath(entries: ["\(scratch.path)/bin", "/usr/bin", "/bin"], source: .inherited, added: [])
    return ToolEnvironment(base: env, hostPath: hostPath, nodeMode: .system, runtime: .repository,
                           git: GitRuntime(source: .host, path: "/usr/bin/git", version: "x", variables: GitRuntime.textVariables([:])),
                           bundledGitFailure: nil)
  }

  /// With an umlaut: git clone makes the folder with the bytes it is given.
  var target: String { "\(scratch.path)/Neues Projekt \u{DC}ber" }
  var calls: [String] { ((try? Posix.read(log)).map { String(decoding: $0, as: UTF8.self) } ?? "").split(separator: "\n").map(String.init) }

  func git(_ args: String...) async -> String {
    await ProcessRunner.run(Command("/usr/bin/git", ["-C", target] + args, environment: ["PATH": "/usr/bin:/bin"])).stdout
  }

  @Test func theFolderKeepsTheBytesOfItsName() async throws {
    let environment = try await prepare()
    let result = await ProjectCreator.create(ProjectCreator.Options(targetDirectory: target), environment: environment, repository: upstream)
    #expect(result.success, "\(result.output)")
    #expect((Posix.entries(scratch.path) ?? []).contains { Array($0.name.utf8) == Array("Neues Projekt \u{DC}ber".utf8) })
  }

  @Test func theWholeWayWithEveryAnswerGiven() async throws {
    let environment = try await prepare()
    var options = ProjectCreator.Options(targetDirectory: target)
    options.template = .obsidian
    options.strategy = .symlink
    options.source = "/Users/x/Vault mit Leerzeichen"
    let result = await ProjectCreator.create(options, environment: environment, repository: upstream)
    #expect(result.success, "\(result.output)")
    #expect(calls == [
      "npm install",
      "npx quartz create -t obsidian -X symlink -l shortest -b localhost -s /Users/x/Vault mit Leerzeichen",
      "npx quartz build"
    ])
    // A full clone at the newest release, on the default branch, cut loose from the upstream.
    #expect(await git("rev-list", "--count", "HEAD") == "2\n")
    #expect(await git("rev-parse", "HEAD") == (await git("rev-parse", "v5.1.0^{commit}")))
    #expect(await git("symbolic-ref", "--short", "HEAD") == "v5\n")
    #expect(await git("status", "--porcelain", "--untracked-files=no") == "")
    #expect(await git("remote") == "")
    #expect(!result.output.contains(L10n.t("main.warmupBuild")))
  }

  @Test func aFolderWithSomethingInItIsRefusedBeforeAnythingRuns() async throws {
    let environment = try await prepare()
    try Posix.mkdirs(target)
    try Posix.write("\(target)/.DS_Store", Data())
    let result = await ProjectCreator.create(.init(targetDirectory: target), environment: environment, repository: upstream)
    #expect(!result.success)
    #expect(result.output == L10n.t("main.createTargetExists", ["path": target]))
    #expect(calls.isEmpty)
    // An empty folder is fine: git clone takes it.
    try Posix.unlink("\(target)/.DS_Store")
    #expect(await ProjectCreator.create(.init(targetDirectory: target), environment: environment, repository: upstream).success)
  }

  @Test func eachFailureSaysWhichStep() async throws {
    let environment = try await prepare(npm: "echo 'ERR! network' >&2; exit 1")
    let clone = await ProjectCreator.create(.init(targetDirectory: target), environment: environment,
                                            repository: scratch.url.appendingPathComponent("nowhere").path)
    #expect(!clone.success && clone.output.hasPrefix(L10n.t("main.createCloneFailed") + "\n"))
    #expect(calls.isEmpty)

    let install = await ProjectCreator.create(.init(targetDirectory: target), environment: environment, repository: upstream)
    #expect(!install.success)
    #expect(install.output.contains("\n\n\(L10n.t("main.createInstallFailed"))\nERR! network"), "\(install.output)")
    #expect(calls == ["npm install"])
  }

  @Test func anUpstreamWithoutAReleaseIsRefused() async throws {
    let environment = try await prepare(releases: false)
    let result = await ProjectCreator.create(.init(targetDirectory: target), environment: environment, repository: upstream)
    #expect(!result.success)
    #expect(result.output.hasSuffix("\n\n\(L10n.t("main.createNoRelease"))"), "\(result.output)")
    #expect(calls.isEmpty)
  }

  @Test func aWizardThatWritesNoConfigIsNoSuccess() async throws {
    // What the real wizard does when a question has no flag: exit 0, nothing written.
    let environment = try await prepare(wizard: "exit 0")
    let result = await ProjectCreator.create(.init(targetDirectory: target), environment: environment, repository: upstream)
    #expect(!result.success)
    #expect(result.output.hasSuffix(L10n.t("main.createNoConfig")))
    #expect(!calls.contains("npx quartz build"), "built without a config")
  }

  @Test func aFailedWarmUpIsToldButNoFailure() async throws {
    let environment = try await prepare(build: "echo 'Cannot find module x'; exit 1")
    var options = ProjectCreator.Options(targetDirectory: target)
    options.baseUrl = "example.org/garten"
    let result = await ProjectCreator.create(options, environment: environment, repository: upstream)
    #expect(result.success)
    #expect(result.output.hasSuffix("\n\n\(L10n.t("main.warmupBuild"))\nCannot find module x\n"), "\(result.output)")
    #expect(calls[1].hasSuffix("-b example.org/garten"))
  }

  /// The real thing: GitHub, npm's registry, the embedded Node, the wizard. Minutes and the
  /// network, so only on request: `QH_NETWORK_TESTS=1 swift test --filter realQuartz`.
  @Test(.enabled(if: ProcessInfo.processInfo.environment["QH_NETWORK_TESTS"] == "1" && ToolEnvironmentTests.hasRuntime),
        .timeLimit(.minutes(20)))
  func realQuartzFromGitHub() async throws {
    let environment = await ToolEnvironment.resolve(runtime: .repository, nodeMode: .embedded)
    let started = ContinuousClock.now
    let result = await ProjectCreator.create(.init(targetDirectory: target), environment: environment)
    print("create took \(ContinuousClock.now - started), git \(environment.git?.source.rawValue ?? "none")")
    #expect(result.success, "\(result.output.suffix(2000))")
    #expect(Posix.exists("\(target)/quartz.config.yaml"))
    #expect(Posix.exists("\(target)/public/index.html"), "no warm-up build")
    // No origin; `upstream` is the wizard's own (`ensureUpstreamRemote` in Quartz's handlers.js).
    #expect(await git("remote") == "upstream\n")
    let commits = Int(await git("rev-list", "--count", "HEAD").trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0
    #expect(commits > 100, "\(commits) commits: shallow?")
    let release = await CoreUpdate(environment: environment, snapshot: { _, _, _ in nil }).newestTestedRelease(ProjectCreator.templateRepository)
    #expect(await git("rev-parse", "HEAD") == "\(release?.commit ?? "?")\n", "not at the newest checked release")
    #expect(!result.output.contains(L10n.t("main.warmupBuild")), "\(result.output.suffix(2000))")
  }

  @Test func aStepThatHangsEndsAtItsDeadline() async throws {
    let environment = try await prepare(npm: "sleep 30")
    var deadlines = ProjectCreator.Deadlines()
    deadlines.install = .milliseconds(300)
    let started = ContinuousClock.now
    let result = await ProjectCreator.create(.init(targetDirectory: target), environment: environment,
                                             repository: upstream, deadlines: deadlines)
    #expect(!result.success)
    #expect(ContinuousClock.now - started < .seconds(10))
    #expect(result.output.contains(L10n.t("main.commandTimeout", ["ms": "300", "command": "npm install"])), "\(result.output)")
  }
}
