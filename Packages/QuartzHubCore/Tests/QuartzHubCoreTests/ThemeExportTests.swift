import Foundation
import Testing
@testable import QuartzHubCore

/// An own theme out as an Obsidian theme (B5).
struct ThemeExportTests {
  static func project(_ scratch: HostPathTests.Scratch) async throws -> String {
    let project = NodePath.join(scratch.path, "Gärten-Ü")
    try Posix.mkdirs(project)
    let fonts = ThemeAuthoring.fonts(typography: JSONObject([("body", .string("Noto Sans")), ("code", .string("Noto Sans Mono"))]))
    try await ThemeAuthoring.create(project: project, name: "Grün", fonts: fonts, start: .basis)
    try await ThemeAuthoring.create(project: project, name: "Leer", start: .empty)
    return project
  }

  @Test func aFolderAndAZipHoldTheThemesFiles() async throws {
    let scratch = try HostPathTests.Scratch(umlaut: true)
    let project = try await Self.project(scratch)
    let out = NodePath.join(scratch.path, "aus")
    try Posix.mkdirs(out)
    let target = try ThemeExport.toFolder(project: project, name: "Grün", parent: out)
    let source = ThemeAuthoring.folder(project: project, name: "Grün")
    for file in ["theme.css", "manifest.json", "LICENSE"] {
      #expect(try Posix.read(NodePath.join(target, file)) == Posix.read(NodePath.join(source, file)), "\(file)")
    }
    // A second time only with replace; a theme without LICENSE takes the old one away, and a file
    // that is not the theme's stays.
    #expect(throws: ThemeExport.Failure.exists(target)) { try ThemeExport.toFolder(project: project, name: "Grün", parent: out) }
    try JSONStore.writeAtomic(Data("meins".utf8), to: NodePath.join(target, "notiz.txt"))
    try Posix.unlink(NodePath.join(source, "LICENSE"))
    try ThemeExport.toFolder(project: project, name: "Grün", parent: out, replace: true)
    #expect(Posix.kind(NodePath.join(target, "LICENSE")) == nil)
    #expect(Posix.kind(NodePath.join(target, "notiz.txt")) == .file)
    // A link where the folder would be is not written through.
    try Posix.symlink(out, NodePath.join(out, "Leer"))
    #expect(throws: ThemeExport.Failure.notAFolder(NodePath.join(out, "Leer"))) {
      try ThemeExport.toFolder(project: project, name: "Leer", parent: out, replace: true)
    }

    let zip = NodePath.join(scratch.path, "Grün.zip")
    try ThemeExport.zip(project: project, name: "Grün", to: zip)
    let files = try ZipArchive.read(contentsOf: zip)
    #expect(files.names == ["Grün/theme.css", "Grün/manifest.json"])
    #expect(files["Grün/theme.css"] == (try Posix.read(NodePath.join(source, "theme.css"))))
  }

  @Test func aVaultGetsTheThemeAndUsesItOnlyWhenAsked() async throws {
    let scratch = try HostPathTests.Scratch(umlaut: true)
    let project = try await Self.project(scratch)
    let vault = NodePath.join(scratch.path, "Tresor")
    try Posix.mkdirs(vault)
    #expect(throws: ThemeExport.Failure.notAVault(vault)) { try ThemeExport.toVault(project: project, name: "Grün", vault: vault) }
    try Posix.mkdirs(NodePath.join(vault, ".obsidian"))
    let appearance = NodePath.join(vault, ".obsidian", "appearance.json")
    try JSONStore.writeAtomic(Data(##"{"accentColor":"#aa0000","cssTheme":"Minimal","baseFontSize":16}"##.utf8), to: appearance)

    try ThemeExport.toVault(project: project, name: "Grün", vault: vault)
    #expect(Posix.kind(NodePath.join(vault, ".obsidian", "themes", "Grün", "theme.css")) == .file)
    #expect(ThemeExport.vaultHas(vault, name: "Grün"))
    #expect(try ThemeExport.appearance(vault: vault)["cssTheme"] == .string("Minimal"), "not used unless asked")

    try ThemeExport.toVault(project: project, name: "Grün", vault: vault, replace: true, use: true)
    let after = try ThemeExport.appearance(vault: vault)
    #expect(after.keys == ["accentColor", "cssTheme", "baseFontSize"])
    #expect(after["cssTheme"] == .string("Grün") && after["accentColor"] == .string("#aa0000"))

    // An appearance.json that is no JSON object stays, and nothing is written.
    try JSONStore.writeAtomic(Data("{kaputt".utf8), to: appearance)
    #expect(throws: ThemeExport.Failure.appearanceUnreadable(appearance)) {
      try ThemeExport.toVault(project: project, name: "Leer", vault: vault, use: true)
    }
    #expect(!ThemeExport.vaultHas(vault, name: "Leer"))
    #expect(String(decoding: try Posix.read(appearance), as: UTF8.self) == "{kaputt")
  }

  @Test func whatStaysOnTheWebsiteIsNamed() async throws {
    let scratch = try HostPathTests.Scratch(umlaut: true)
    let project = try await Self.project(scratch)
    var config = ThemeAuthoring.using(QuartzConfig(), name: "Grün", copies: [])
    #expect(ThemeExport.websiteOnly(project: project, config: config, name: "Leer") == [])
    #expect(ThemeExport.websiteOnly(project: project, config: config, name: "Grün") == [.fonts(["Noto Sans", "Noto Sans Mono"])])

    var options = config.plugins[0].object["options"]!.objectValue!
    options["styleSettings"] = .object(JSONObject([("quartzhub-basis@@qh-line-width", .string("640"))]))
    options["snippets"] = .array([.string("./snippets/eigen.css")])
    config.plugins[0].object["options"] = .object(options)
    try Posix.mkdirs(StyleSheets.stylesDirectory(project))
    try await StyleSheets.saveVariableOverrides([VariableOverride(key: "quartz-nav-width", light: "12rem", dark: nil)], project: project)
    // Next to the line that loads the variables: comments are no rules.
    let custom = try StyleSheets.readText(StyleSheets.customScss(project))
    try StyleSheets.writeText(custom + "// nur ein Kommentar\n/* noch einer */\n", to: StyleSheets.customScss(project))
    #expect(ThemeExport.websiteOnly(project: project, config: config, name: "Leer")
      == [.variables(count: 1), .styleSettings(count: 1), .snippets(["./snippets/eigen.css"])])
    try StyleSheets.writeText(custom + "// Eigenes\n.page { gap: 1rem; }\n", to: StyleSheets.customScss(project))
    #expect(ThemeExport.websiteOnly(project: project, config: config, name: "Leer").contains(.customCss))
  }
}
