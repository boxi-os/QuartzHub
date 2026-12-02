import Foundation
import Synchronization
import Testing
@testable import QuartzHubCore

/// GitHub's license answer, per address: status and body.
final class LicenseNet: URLProtocol, @unchecked Sendable {
  static let answers = Mutex<[String: (Int, String)]>([:])

  static var session: URLSession {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [LicenseNet.self]
    return URLSession(configuration: configuration)
  }

  override class func canInit(with request: URLRequest) -> Bool { true }
  override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

  override func startLoading() {
    let url = request.url!
    guard let (status, body) = Self.answers.withLock({ $0[url.absoluteString] }) else {
      client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
      return
    }
    client?.urlProtocol(self, didReceive: HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)!,
                        cacheStoragePolicy: .notAllowed)
    client?.urlProtocol(self, didLoad: Data(body.utf8))
    client?.urlProtocolDidFinishLoading(self)
  }

  override func stopLoading() {}
}

/// A community theme copied as an own theme (B4d).
struct ThemeCopyTests {
  static func answer(spdx: String, name: String, text: String) -> String {
    JSJSON.compact(.object(JSONObject([
      ("content", .string(Data(text.utf8).base64EncodedString(options: .lineLength76Characters))),
      ("license", .object(JSONObject([("spdx_id", .string(spdx)), ("name", .string(name))]))),
    ])))
  }

  @Test func licenseAsGitHubSaysIt() async {
    let base = "https://api.github.com/repos"
    LicenseNet.answers.withLock {
      $0["\(base)/a/mit/license"] = (200, Self.answer(spdx: "MIT", name: "MIT License", text: "MIT License\n\nCopyright (c) 2024 A\n"))
      $0["\(base)/a/odd/license"] = (200, Self.answer(spdx: "NOASSERTION", name: "Other", text: "Do what you like.\n"))
      $0["\(base)/a/none/license"] = (404, #"{"message":"Not Found"}"#)
      $0["\(base)/a/limit/license"] = (403, #"{"message":"API rate limit exceeded"}"#)
    }
    let session = LicenseNet.session
    #expect(await ThemeCopy.license(repo: "a/mit", session: session) == .found(spdx: "MIT", name: "MIT License", text: "MIT License\n\nCopyright (c) 2024 A\n"))
    #expect(await ThemeCopy.license(repo: "a/odd", session: session) == .found(spdx: nil, name: "Other", text: "Do what you like.\n"))
    #expect(await ThemeCopy.license(repo: "a/none", session: session) == .none)
    // A limit or no network is not "no license".
    #expect(await ThemeCopy.license(repo: "a/limit", session: session) == .unknown("HTTP 403"))
    guard case .unknown = await ThemeCopy.license(repo: "a/offline", session: session) else {
      Issue.record("no network must be unknown")
      return
    }
    #expect(await ThemeCopy.license(repo: "../x", session: session) == .unknown("repo ../x"))
  }

  @Test func theCopyKeepsTheOriginalAndSaysWhereItCameFrom() async throws {
    let scratch = try HostPathTests.Scratch(umlaut: true)
    let project = scratch.path
    let original = "/* @settings\nname: Minimal\nid: minimal-style\nsettings: []\n*/\nbody { --h1-size: 2em; }\n"
    let theme = ThemeFetch.Theme(name: "Minimal", version: "9.1.4", source: "https://example.invalid", css: original)
    try await ThemeCopy.create(project: project, name: "Minimal-Kopie", from: theme, author: "kepano", repo: "kepano/obsidian-minimal",
                               license: .found(spdx: "MIT", name: "MIT License", text: "MIT License\n"))
    let css = try ThemeAuthoring.readCss(project: project, name: "Minimal-Kopie")
    #expect(css.hasSuffix(original), "the original, unchanged")
    #expect(css.contains("License: MIT (LICENSE in this folder)."))
    #expect(ThemeCopy.origin(css) == ThemeCopy.Origin(original: "Minimal", repo: "kepano/obsidian-minimal"))
    #expect(ThemeAuthoring.licenseTitle(project: project, name: "Minimal-Kopie") == "MIT License")
    let manifest = try #require(ThemeAuthoring.readManifest(folder: ThemeAuthoring.folder(project: project, name: "Minimal-Kopie")))
    #expect(manifest["name"] == .string("Minimal-Kopie") && manifest["version"] == .string("9.1.4") && manifest["author"] == .string("kepano"))
    // No blocks: Basis does not follow into a copy.
    #expect(ManagedBlocks.body(css, "colors", marker: ThemeAuthoring.marker) == nil)

    try await ThemeCopy.create(project: project, name: "Ohne", from: theme, author: nil, repo: "a/none", license: .none)
    let bare = try ThemeAuthoring.readCss(project: project, name: "Ohne")
    #expect(bare.contains("License: none in the repository."))
    #expect(ThemeAuthoring.licenseTitle(project: project, name: "Ohne") == nil)
    // A theme QuartzHub made is no copy.
    try await ThemeAuthoring.create(project: project, name: "Eigen", start: .basis)
    #expect(ThemeCopy.origin(try ThemeAuthoring.readCss(project: project, name: "Eigen")) == nil)
    await #expect(throws: ThemeAuthoring.CreateError.exists) {
      try await ThemeCopy.create(project: project, name: "Ohne", from: theme, author: nil, repo: "a/none", license: .none)
    }
  }
}
