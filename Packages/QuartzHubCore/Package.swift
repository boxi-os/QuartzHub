// swift-tools-version: 6.0
// The whole logic of QuartzHub, without UI. The app (App/, via project.yml) and qh-check both load
// it, so a check never re-implements what the app does (docs/conventions.md, "lädt statt
// abschreiben").
import PackageDescription

let package = Package(
  name: "QuartzHubCore",
  defaultLocalization: "de",
  platforms: [.macOS("26.0")],
  products: [
    .library(name: "QuartzHubCore", targets: ["QuartzHubCore"]),
    .executable(name: "qh-check", targets: ["qh-check"])
  ],
  targets: [
    .target(
      name: "QuartzHubCore",
      // .copy, not .process: the catalog is read as JSON by L10n (see there for why), so it must
      // arrive in the bundle as the file that is versioned, not compiled to .strings.
      // quartz-icon.png: Quartz's own icon.png (MIT, Resources/licenses/quartz-LICENSE.txt), for
      // ProjectIcon.reset. theme-basis: the rules and the LICENSE of QuartzHub Basis (ThemeAuthoring).
      resources: [.copy("Resources/Localizable.xcstrings"), .copy("Resources/quartz-icon.png"), .copy("Resources/theme-basis"), .copy("Resources/obsidian-variables.json")],
      swiftSettings: [.swiftLanguageMode(.v6)],
      // libxml2 of the SDK, for InlineSvg: the XML parser Chrome's DOMParser uses, with its
      // whitespace (XMLDocument drops whitespace-only text) and attribute order (XMLParser loses it).
      linkerSettings: [.linkedLibrary("xml2")]
    ),
    .executableTarget(
      name: "qh-check",
      dependencies: ["QuartzHubCore"],
      swiftSettings: [.swiftLanguageMode(.v6)]
    ),
    .testTarget(
      name: "QuartzHubCoreTests",
      dependencies: ["QuartzHubCore"],
      // Golden files are read from the source tree by path (#filePath), not from a bundle.
      exclude: ["Fixtures"],
      swiftSettings: [.swiftLanguageMode(.v6)]
    )
  ]
)
