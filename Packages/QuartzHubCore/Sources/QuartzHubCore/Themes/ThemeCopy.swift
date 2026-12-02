import Foundation

/// A community theme copied into the project as an own theme (plan-weniger-nachziehen.md, B4d):
/// its `theme.css` unchanged under a head that says where it came from and under which license,
/// `manifest.json` with Obsidian's fields, and the repository's `LICENSE` when GitHub has one.
/// QuartzHub checks no rights; it says what the repository says (decisions/eigenes-theme.md, B0.4:
/// 67 of the list's 1,017 repositories have no license GitHub recognises).
///
/// A copy has no managed blocks: Basis does not follow into it (`ThemeAuthoring.follow` writes only
/// blocks a file has), so it keeps its own colors, and its fonts (`ThemeAuthoring.themeFonts`).
public enum ThemeCopy {
  public enum License: Equatable, Sendable {
    /// GitHub's license file of the repository. `spdx` nil: a file GitHub does not recognise
    /// (`NOASSERTION`).
    case found(spdx: String?, name: String, text: String)
    /// GitHub answered that the repository has no license file.
    case none
    /// Could not be asked (no network, a limit, an odd answer): said, never taken for "none".
    case unknown(String)
  }

  static let maxLicenseBytes = 256 * 1024

  /// `GET https://api.github.com/repos/<repo>/license`, unauthenticated (60 requests an hour).
  public static func license(repo: String, session: URLSession? = nil) async -> License {
    guard JSText.test(repo, #"\A[A-Za-z0-9][A-Za-z0-9_.-]*/[A-Za-z0-9][A-Za-z0-9_.-]*\z"#),
          let url = URL(string: "https://api.github.com/repos/\(repo)/license") else { return .unknown("repo \(repo)") }
    let session = session ?? {
      let configuration = URLSessionConfiguration.ephemeral
      configuration.timeoutIntervalForRequest = 20
      configuration.timeoutIntervalForResource = 20
      Offline.apply(configuration)
      return URLSession(configuration: configuration)
    }()
    var request = URLRequest(url: url)
    request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
    request.setValue("QuartzHub", forHTTPHeaderField: "User-Agent")
    let data: Data, response: URLResponse
    do {
      (data, response) = try await session.data(for: request)
    } catch {
      return .unknown(error.localizedDescription)
    }
    guard let http = response as? HTTPURLResponse else { return .unknown("no HTTP answer") }
    if http.statusCode == 404 { return .none }
    guard http.statusCode == 200, data.count <= maxLicenseBytes else { return .unknown("HTTP \(http.statusCode)") }
    return read(data)
  }

  /// GitHub's answer: the license's SPDX id and name, the file's text in base64.
  static func read(_ data: Data) -> License {
    guard let answer = (try? JSJSON.parse(data))?.objectValue,
          let encoded = answer["content"]?.stringValue,
          let bytes = Data(base64Encoded: encoded.replacingOccurrences(of: "\n", with: "")),
          let text = String(data: bytes, encoding: .utf8), !JS.trim(text).isEmpty else { return .unknown("unreadable answer") }
    let info = answer["license"]?.objectValue
    let spdx = info?["spdx_id"]?.stringValue.flatMap { $0 == "NOASSERTION" || $0.isEmpty ? nil : $0 }
    let name = info?["name"]?.stringValue ?? "Other"
    return .found(spdx: spdx, name: name, text: text)
  }

  /// The head of a copy, in English like every comment QuartzHub writes into a project. Its first
  /// lines are what `origin` reads back.
  static func header(name: String, original: String, version: String?, author: String?, repo: String, license: License) -> String {
    let by = author.map { " by \($0)" } ?? ""
    let release = version.map { " \($0)" } ?? ""
    let licenseLine = switch license {
    case .found(let spdx, let licenseName, _): "License: \(spdx ?? licenseName) (LICENSE in this folder)."
    case .none: "License: none in the repository. Without one, the copy may not be passed on."
    case .unknown: "License: not known (GitHub could not be asked). Check the repository before passing the copy on."
    }
    return """
    /* \(name)
       A copy of the Obsidian theme "\(original)"\(release)\(by), from https://github.com/\(repo).
       \(licenseLine)
       Made with QuartzHub: the site loads it through @quartz-themes/core (theme: \(ThemeAuthoring.entry(name: name))).
       Below is the original, unchanged. */

    """
  }

  public struct Origin: Equatable, Sendable {
    public var original: String
    public var repo: String
  }

  /// Where a copy came from, read from its head; nil for a theme QuartzHub made itself.
  public static func origin(_ css: String) -> Origin? {
    guard let match = JSText.firstMatch(css, #"\A/\* [^\n]*\n   A copy of the Obsidian theme "([^"\n]*)"[^\n]*, from https://github\.com/([A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+)\.\n"#)
    else { return nil }
    return Origin(original: match.groups[1]!, repo: match.groups[2]!)
  }

  /// The copy as an own theme under `themes/<name>/`. Fails when the folder exists; nothing is
  /// overwritten.
  public static func create(project: String, name: String, from theme: ThemeFetch.Theme, author: String?, repo: String,
                            license: License) async throws {
    if let problem = ThemeAuthoring.check(name: name) { throw ThemeAuthoring.CreateError.name(problem) }
    try await ProjectLock.styles.run(project) {
      let folder = ThemeAuthoring.folder(project: project, name: name)
      if Posix.kind(folder) != nil { throw ThemeAuthoring.CreateError.exists }
      try Posix.mkdirs(folder)
      let css = header(name: name, original: theme.name, version: theme.version, author: author, repo: repo, license: license) + theme.css
      var manifest = ThemeAuthoring.manifest(name: name, author: author ?? "", version: theme.version ?? "1.0.0")
      manifest["authorUrl"] = .string("https://github.com/\(repo)")
      try JSONStore.write(.object(manifest), to: NodePath.join(folder, ThemeAuthoring.manifestFile))
      if case .found(_, _, let text) = license {
        try StyleSheets.writeText(text, to: NodePath.join(folder, ThemeAuthoring.licenseFile))
      }
      try StyleSheets.writeText(css, to: NodePath.join(folder, ThemeAuthoring.cssFile))
    }
  }
}
