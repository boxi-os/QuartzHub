import Foundation
import Testing
@testable import QuartzHubCore

/// Against QuartzControl's shared/quartzPluginName.ts: `scripts/option-schema-golden.mjs` wrote
/// what it answers for each source.
@Suite struct PluginSourceTests {
  static let fixture = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
    .appendingPathComponent("Fixtures/option-schema/plugin-names.json")

  @Test func sameNameAsQuartzControl() throws {
    let cases = try JSJSON.parse(Data(contentsOf: Self.fixture)).arrayValue ?? []
    #expect(cases.count >= 40, "scripts/option-schema-golden.mjs")
    for entry in cases {
      // Quartz reads `owner/repo` as GitHub since 2026-11-07 (QuartzControl did not): `githubShorthand` below.
      if case .string(let source)? = entry["source"], PluginSource.isGithubShorthand(source) { continue }
      let expected = entry["name"]?.stringValue
      // Built directly, not through init?: QuartzControl's function answers for sources its
      // channel would have refused ("", "-x", a name of ""), and so does this one.
      let name: String = switch entry["source"]! {
      case .string(let source): PluginSource.quartzName(source)
      case let source: PluginSource.object(repo: source["repo"]!.stringValue!, name: source["name"]?.stringValue).quartzName
      }
      #expect(name == expected, "\(JSJSON.stringify(entry["source"]!))")
    }
  }

  @Test func acceptsWhatTheChannelAccepted() {
    #expect(PluginSource(.string("github:a/b")) == .string("github:a/b"))
    #expect(PluginSource(.string(String(repeating: "a", count: 2048))) != nil)
    #expect(PluginSource(.object(JSONObject([("repo", .string("r")), ("name", .string("n")), ("other", .number(1))]))) == .object(repo: "r", name: "n"))
    #expect(PluginSource(.object(JSONObject([("repo", .string("r")), ("ref", .string("v1"))]))) == .object(repo: "r", name: nil))
    // Counter-checks: what zod refused.
    for refused: JSONValue? in [nil, .null, .number(1), .array([]), .string(""), .string("-x"),
                                .string(String(repeating: "a", count: 2049)),
                                .object(JSONObject()), .object(JSONObject([("repo", .string(""))])),
                                .object(JSONObject([("repo", .number(1))])),
                                .object(JSONObject([("repo", .string("r")), ("name", .string(""))])),
                                .object(JSONObject([("repo", .string("r")), ("name", .number(1))])),
                                .object(JSONObject([("repo", .string("r")), ("ref", .string(String(repeating: "a", count: 256)))])),
                                .object(JSONObject([("repo", .string("r")), ("subdir", .bool(true))]))] {
      #expect(PluginSource(refused) == nil, "\(String(describing: refused))")
    }
  }

  /// Quartz's `isGithubShorthand` (cli/plugin-data.js, since 2026-11-07): `owner/repo[#ref]` is a
  /// GitHub plugin named after its repo; QuartzControl took it for an npm package.
  @Test func githubShorthand() {
    #expect(PluginSource.quartzName("a/b") == "b")
    #expect(PluginSource.quartzName("boxi-os/quartz-forms#v0.6.1") == "quartz-forms")
    #expect(!PluginSource.string("boxi-os/quartz-forms").isNpm)
    #expect(PluginSource.string("@scope/name").isNpm, "a scope is no owner")
    #expect(PluginSource.string("./a/b").isNpm == false)
    #expect(PluginSource.isLocal(".\\plugin") && PluginSource.isLocal("..\\plugin"))
  }

  @Test func npmOrNot() {
    #expect(PluginSource.string("@quartz-community/explorer").isNpm)
    #expect(PluginSource.object(repo: "plain", name: "x").isNpm)
    for source in ["github:a/b", "git+https://h/b", "https://h/b", "/abs", "./rel", "../up", "C:\\x", "c:/x"] {
      #expect(!PluginSource.string(source).isNpm, "\(source)")
    }
  }
}
