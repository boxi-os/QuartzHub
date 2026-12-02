// qh-check: the checks of QuartzHub, each a subcommand, each loading its logic from QuartzHubCore
// instead of copying it. Successor of QuartzControl's `npm run check:*` scripts.
//
//   swift run --package-path Packages/QuartzHubCore qh-check i18n [--root <repo>] [--unused]
//   swift run --package-path Packages/QuartzHubCore qh-check handbook [vault] [--root <repo>]
//   swift run --package-path Packages/QuartzHubCore qh-check option-schema <projekt> [--plugin <name>] [--dump]
//   swift run --package-path Packages/QuartzHubCore qh-check inline-svg [projekt]
//   swift run --package-path Packages/QuartzHubCore qh-check quartz-facts <projekt>
//   swift run --package-path Packages/QuartzHubCore qh-check export-window
//   swift run --package-path Packages/QuartzHubCore qh-check export-pages <build> <chrome.json>
//   swift run --package-path Packages/QuartzHubCore qh-check export-book <build> <ordner>
//   swift run --package-path Packages/QuartzHubCore qh-check export-document <build> <ordner> --config <yaml>
//
// Exit codes: 0 all good, 1 findings, 2 wrong call, 3 could not check everything.
import Foundation
import QuartzHubCore

func usage() -> Never {
  print("""
  Aufruf: qh-check <befehl> [optionen]

    i18n [--root <repo>] [--unused]   Schlüssel der Aufrufe gegen den Katalog, Parität de/en,
                                      Platzhalter; --unused listet ungenutzte Schlüssel
    handbook [vault] [--root <repo>]  Zitate („…“, “…”) und Menüpfade (**A ▸ B**) des Handbuchs
                                      gegen den Katalog, je Sprache; fette Namen, die einem Text
                                      fast gleichen oder früher einer waren; Ausnahmen in <vault>/private/zitat-ausnahmen.txt
                                      (ohne Angabe ~/Documents/Obsidian/QuartzHub-Handbuch)
    option-schema <projekt> [--plugin <name>] [--dump]
                                      wie viele Optionen je Plugin QuartzHub darstellen kann
                                      (Feld, nur Text, unsichtbar); --dump das Schema als JSON
    export-window                     das Exportfenster gegen QuartzControls Regel in WebKit:
                                      was ein zweiter Server erreicht, was gezählt wird, Frist,
                                      Abbruch, Seitenskripte (braucht Helpers/dist/page-scripts.js)
    export-pages <build> <chrome.json> [--out <webkit.json>]
                                      die Seitenskripte des Exports in WebKit gegen ihre Aufnahme
                                      in Chrome (scripts/export-pages-golden.mjs), ohne Netz
    export-book <build> <ordner> [--language <code>] [--offline]
                [--pdf [--paper <A4|A5|Letter|…>] [--landscape]]
                                      einen Build durch den Export: Reihenfolge, Seiten, Kapitel,
                                      Formeln und Diagramme als Bilder; schreibt content.json,
                                      pictures/, book.epub und book.html, mit --pdf auch book.pdf
    export-document <build> <ordner> --config <quartz.config.yaml> [--formats pdf,epub,html]
                [--cancel-after <s>]
                                      der Export wie „Jetzt veröffentlichen“: Wegwerf-Projekt,
                                      Buch über die ganze Website, Ziel „Dokument“, Deploy.run
    quartz-facts <projekt>            was QuartzHub aus dem Quartz des Projekts liest: Standardwerte
                                      der eingebauten Verarbeitung, Layout-Bedingungen; Exit 3,
                                      wenn etwas davon nicht lesbar war (dann gelten QuartzHubs eigene);
                                      dazu QuartzHubs Abschriften von fontOriginOf und dem Lesen der
                                      Plugin-Quellen gegen Quartz' eigene (Exit 1 bei Abweichung)
    inline-svg [projekt]              der SVG-Bereiniger gegen WebKit: jedes Ergebnis als HTML
                                      und, mit einem Projekt mit quartz-layout-box, durch dessen
                                      Markdown-Kette; Exit 3, wenn Lagen ausgelassen wurden
  """)
  exit(2)
}

let allArguments = Array(CommandLine.arguments.dropFirst())
guard let command = allArguments.first else { usage() }
let arguments = Array(allArguments.dropFirst())

func option(_ name: String) -> String? {
  guard let index = arguments.firstIndex(of: name), index + 1 < arguments.count else { return nil }
  return arguments[index + 1]
}

/// The repository root: --root, else the nearest parent of the working directory with project.yml.
func repositoryRoot() -> String {
  if let given = option("--root") {
    let absolute = NodePath.normalize(given.hasPrefix("/") ? given : FileManager.default.currentDirectoryPath + "/" + given)
    return absolute.count > 1 && absolute.hasSuffix("/") ? String(absolute.dropLast()) : absolute
  }
  var dir = FileManager.default.currentDirectoryPath
  while dir != "/" {
    if FileManager.default.fileExists(atPath: "\(dir)/project.yml") { return dir }
    dir = NodePath.dirname(dir)
  }
  FileHandle.standardError.write(Data("project.yml nicht gefunden; --root <repo> angeben\n".utf8))
  exit(2)
}

/// The top level stays synchronous, so the main run loop can turn while an async command runs:
/// WebKit needs it (`inline-svg`), and an async top level neither turns it nor lets it be turned
/// (measured 2026-11-06: with `await` at the top, the first page never finished loading, and with a
/// loop turned inside, the main actor's work never ran).
func runAndExit(_ body: @escaping @MainActor () async -> Int32) -> Never {
  Task { @MainActor in exit(await body()) }
  RunLoop.main.run()
  exit(0)
}

switch command {
case "i18n":
  let root = repositoryRoot()
  let catalogURL = "\(root)/Packages/QuartzHubCore/Sources/QuartzHubCore/Resources/Localizable.xcstrings"
  let catalog: StringCatalog
  do {
    catalog = try StringCatalog.load(from: catalogURL)
  } catch {
    print("Katalog nicht lesbar (\(catalogURL)): \(error)")
    exit(3)
  }
  let sources = I18nCheck.swiftSources(in: [
    "\(root)/App",
    "\(root)/Packages/QuartzHubCore/Sources"
  ])
  let report: I18nCheck.Report
  do {
    report = try I18nCheck.run(catalog: catalog, sources: sources, relativeTo: root)
  } catch {
    print("Quelltext nicht lesbar: \(error)")
    exit(3)
  }
  func section(_ title: String, _ lines: [String]) {
    guard !lines.isEmpty else { return }
    print("\n\(title) (\(lines.count)):")
    lines.prefix(200).forEach { print("  \($0)") }
    if lines.count > 200 { print("  … und \(lines.count - 200) weitere") }
  }
  print("\(catalog.entries.count) Schlüssel im Katalog, \(report.scannedFiles) Swift-Dateien, \(report.usedKeyCount) Schlüssel benutzt")
  section("Fehlen im Katalog", report.missingKeys.map { "\($0.key)  (\($0.location))" })
  section("Lücken zwischen de und en", report.languageGaps)
  section("Platzhalter unterscheiden sich", report.placeholderMismatches)
  section("Nicht prüfbar (Schlüssel ist kein Literal)", report.dynamicCalls)
  if arguments.contains("--unused") {
    section("Ungenutzt", report.unusedKeys)
  } else {
    print("\(report.unusedKeys.count) Schlüssel ungenutzt (--unused listet sie)")
  }
  if report.hasErrors { exit(1) }
  // Dynamic keys are not an error, but they are not "checked" either.
  if !report.dynamicCalls.isEmpty {
    print("\nNicht alles geprüft: \(report.dynamicCalls.count) Aufrufe mit berechnetem Schlüssel")
    exit(3)
  }
  print("\nAlles geprüft, keine Befunde.")
case "handbook":
  let root = repositoryRoot()
  let given = arguments.first { !$0.hasPrefix("--") && $0 != option("--root") }
  let vault = given ?? NSHomeDirectory() + "/Documents/Obsidian/QuartzHub-Handbuch"
  guard FileManager.default.fileExists(atPath: vault) else {
    print("Handbuch-Vault nicht gefunden: \(vault)")
    exit(3)
  }
  let catalogPath = "\(root)/Packages/QuartzHubCore/Sources/QuartzHubCore/Resources/Localizable.xcstrings"
  runAndExit {
  // What the catalog said once, from its git history; without it, only near misses are found.
  let history = await ProcessRunner.run(Command("/usr/bin/git", ["log", "-p", "-U0", "--format=", "--", catalogPath],
                                                in: root, timeout: .seconds(60)))
  let removed = history.success ? HandbookQuoteCheck.removedTexts(history.stdout) : []
  let report: HandbookQuoteCheck.Report
  do {
    let catalog = try StringCatalog.load(from: catalogPath)
    let sources = I18nCheck.swiftSources(in: ["\(root)/App", "\(root)/Packages/QuartzHubCore/Sources"])
    let unused = Set(try I18nCheck.run(catalog: catalog, sources: sources, relativeTo: root).unusedKeys)
    report = try HandbookQuoteCheck.run(catalog: catalog, vault: vault, unused: unused, removed: removed)
  } catch {
    print("Nicht lesbar: \(error)")
    return 3
  }
  print("\(report.files) Seiten: \(report.quotes) Zitate, \(report.paths) Menüpfade, \(report.bold) fette Namen gegen heutige und \(report.formerTexts) frühere Texte, \(report.appLinks) Verweise aus der App")
  let titles: [(HandbookQuoteCheck.Kind, String)] = [
    (.quote, "Zitate, die QuartzHub so nicht sagt"),
    (.path, "Menüpfade mit einem Schritt, den QuartzHub so nicht nennt"),
    (.nearMiss, "Fett, und fast ein Text von QuartzHub"),
    (.former, "Fett, und früher ein Text von QuartzHub, heute nicht mehr"),
    (.staleException, "Ausnahmen, die nichts mehr betreffen"),
    (.appLink, "Verweise aus der App (Handbook.pages) auf Seiten, die es nicht gibt"),
  ]
  for (kind, title) in titles {
    let found = report.findings.filter { $0.kind == kind }
    guard !found.isEmpty else { continue }
    print("\n\(title) (\(found.count)):")
    for f in found {
      let near = f.resembles.map { "  ≈ „\($0)“" } ?? ""
      print("  \(f.file):\(f.line) [\(f.language)] \(f.text)\(near)")
    }
  }
  if !report.findings.isEmpty { return 1 }
  if removed.isEmpty {
    print("\nNicht alles geprüft: Die Geschichte des Katalogs war nicht lesbar (git), frühere Texte fehlen.")
    return 3
  }
  print("\nAlles geprüft, keine Befunde.")
  return 0
  }

case "option-schema":
  // Report only, as QuartzControl's check:option-schema: an invisible option is a number in the
  // table, not an exit code. What could not be read is (3).
  let project = arguments.first { !$0.hasPrefix("--") && $0 != option("--plugin") }
  guard let project else { usage() }
  runAndExit {
    do {
      let report = try await OptionSchemaCheck.run(project: project, only: option("--plugin"), dump: arguments.contains("--dump"))
      print(report.text, terminator: "")
      return report.unreadable > 0 ? 3 : 0
    } catch {
      print(String(describing: error))
      return 2
    }
  }
case "quartz-facts":
  let positional = arguments.filter { !$0.hasPrefix("--") }
  guard positional.count == 1 else { usage() }
  runAndExit {
    let facts: QuartzFacts
    do {
      facts = try await QuartzFacts.read(project: positional[0])
    } catch {
      print(String(describing: error))
      return 2
    }
    print(QuartzFactsReport.text(facts), terminator: "")
    let fonts = await QuartzFactsReport.fontOrigin(project: positional[0])
    print(fonts.lines.joined(separator: "\n"))
    let sources = await QuartzFactsReport.sources(project: positional[0])
    print(sources.lines.joined(separator: "\n"))
    if fonts.mismatches > 0 || sources.mismatches > 0 || QuartzFactsReport.absorbsBehind(facts) > 0 { return 1 }
    return facts.problems.isEmpty && !fonts.unreadable && !sources.unreadable ? 0 : 3
  }
case "export-window":
  // WebKit wants the main run loop turning (see runAndExit).
  setvbuf(stdout, nil, _IOLBF, 0)
  let root = repositoryRoot()
  runAndExit { await runExportWindowCheck(root: root) }
case "export-pages":
  setvbuf(stdout, nil, _IOLBF, 0)
  let positional = arguments.filter { !$0.hasPrefix("--") && $0 != option("--root") && $0 != option("--out") }
  guard positional.count == 2 else { usage() }
  let root = repositoryRoot()
  runAndExit { await runExportPagesCheck(root: root, build: positional[0], golden: positional[1], out: option("--out")) }
case "export-book":
  setvbuf(stdout, nil, _IOLBF, 0)
  let positional = arguments.filter { !$0.hasPrefix("--") && $0 != option("--root") && $0 != option("--language") && $0 != option("--paper") }
  guard positional.count == 2 else { usage() }
  let root = repositoryRoot()
  let out = positional[1].hasPrefix("/") ? positional[1] : FileManager.default.currentDirectoryPath + "/" + positional[1]
  runAndExit {
    await runExportBookCheck(root: root, build: positional[0], out: out, language: option("--language") ?? "", offline: arguments.contains("--offline"), pdf: arguments.contains("--pdf"),
                             paper: option("--paper") ?? "A4", landscape: arguments.contains("--landscape"))
  }
case "export-document":
  setvbuf(stdout, nil, _IOLBF, 0)
  let positional = arguments.filter { !$0.hasPrefix("--") && $0 != option("--config") && $0 != option("--formats") && $0 != option("--cancel-after") }
  guard positional.count == 2, let config = option("--config") else { usage() }
  let cwd = FileManager.default.currentDirectoryPath
  let absolute = { (path: String) in path.hasPrefix("/") ? path : "\(cwd)/\(path)" }
  let formats = (option("--formats") ?? "pdf,epub,html").split(separator: ",").map { String($0) }
  runAndExit { await runExportDocumentCheck(build: absolute(positional[0]), out: absolute(positional[1]), config: absolute(config), formats: formats,
                                                 cancelAfter: option("--cancel-after").flatMap(Double.init)) }
case "inline-svg":
  // WebKit wants the main run loop turning (see runAndExit).
  setvbuf(stdout, nil, _IOLBF, 0)
  let project = arguments.first { !$0.hasPrefix("--") && $0 != option("--root") }
  let root = repositoryRoot()
  runAndExit { await runInlineSvgCheck(project: project, root: root) }
default:
  usage()
}
