import Foundation

/// `qh-check quartz-facts`: what QuartzHub reads from a project's Quartz, and where it keeps its
/// own constants instead. In German, like the other reports.
public enum QuartzFactsReport {
  /// Built-ins whose absorbed plugins Quartz names differently from QuartzHub's fallback list.
  public static func absorbsBehind(_ facts: QuartzFacts) -> Int {
    guard case .read(let entries) = facts.builtins else { return 0 }
    return entries.filter { entry in
      guard let absorbs = entry.absorbs, let builtin = BuiltinProcessing.Builtin.allCases.first(where: { $0.configKey == entry.configKey })
      else { return false }
      return Set(absorbs) != Set(builtin.absorbs)
    }.count
  }

  public static func text(_ facts: QuartzFacts) -> String {
    var lines: [String] = []
    switch facts.builtins {
    case .read(let entries):
      lines.append("Eingebaute Verarbeitung (aus quartz/plugins/builtins):")
      for entry in entries {
        let defaults = (entry.defaults ?? JSONObject()).keys.map { "\($0)=\(JSJSON.stringify(entry.defaults![$0]!))" }
        var line = "  \(entry.configKey)"
        if let order = entry.order { line += " (order \(JSJSON.stringify(.number(order))))" }
        line += ": " + (defaults.isEmpty ? "–" : defaults.joined(separator: ", "))
        if !entry.unresolved.isEmpty { line += "; nicht lesbar, QuartzHubs Wert: \(entry.unresolved.joined(separator: ", "))" }
        lines.append(line)
        if let absorbs = entry.absorbs, let builtin = BuiltinProcessing.Builtin.allCases.first(where: { $0.configKey == entry.configKey }),
           Set(absorbs) != Set(builtin.absorbs) {
          lines.append("    übernimmt laut Quartz \(absorbs.joined(separator: ", ")), QuartzHubs Rückfall \(builtin.absorbs.joined(separator: ", ")) (Exit 1)")
        }
      }
    case .missing: lines.append("Eingebaute Verarbeitung: keine (älteres Quartz), QuartzHubs eigene Werte")
    case .unknown: lines.append("Eingebaute Verarbeitung: nicht lesbar, QuartzHubs eigene Werte")
    }
    switch facts.conditions {
    case .read(let conditions):
      lines.append("Layout-Bedingungen: \(conditions.names.joined(separator: ", "))" + (conditions.negation ? "; not-<name> kehrt jede um" : ""))
    case .missing: lines.append("Layout-Bedingungen: keine Datei, QuartzHubs eigene (\(LayoutBoard.builtinConditions.joined(separator: ", ")))")
    case .unknown: lines.append("Layout-Bedingungen: nicht lesbar, QuartzHubs eigene (\(LayoutBoard.builtinConditions.joined(separator: ", ")))")
    }
    if !facts.problems.isEmpty {
      lines.append("")
      lines.append("Nicht gelesen (Exit 3):")
      lines += facts.problems.map { "  \($0)" }
    }
    return lines.joined(separator: "\n") + "\n"
  }
}

extension QuartzFactsReport {
  /// `FontDelivery.builtinOrigin`, QuartzHub's copy of Quartz 5.4.2's `fontOriginOf`, against the
  /// project's own function over every combination the copy distinguishes.
  public struct FontOriginCheck: Sendable {
    public var lines: [String]
    public var mismatches: Int
    public var unreadable: Bool
  }

  static let fontOriginCases: [(options: JSONObject, theme: JSONObject)] = {
    let options: [JSONObject] = [JSONObject()] + ["googleFonts", "selfHosted", "local"].map { JSONObject([("fontOrigin", .string($0))]) }
    let origins: [JSONValue?] = [nil, .string("googleFonts"), .string("local")]
    let caching: [JSONValue?] = [nil, .bool(true), .bool(false)]
    var cases: [(JSONObject, JSONObject)] = []
    for option in options {
      for origin in origins {
        for cdn in caching {
          var theme = JSONObject()
          if let origin { theme["fontOrigin"] = origin }
          if let cdn { theme["cdnCaching"] = cdn }
          cases.append((option, theme))
        }
      }
    }
    return cases
  }()

  public static func fontOrigin(project: String, runtime: RuntimeLocation = .current) async -> FontOriginCheck {
    let features = QuartzFeatures.read(project: project)
    guard features.fontsFollowTheme else {
      return FontOriginCheck(lines: ["Schriftquelle der eingebauten Schriften: kein fontOriginOf (vor Quartz 5.4.2), eigene Option, sonst Google"],
                             mismatches: 0, unreadable: false)
    }
    switch await QuartzCall.fontOrigins(project: project, cases: fontOriginCases, runtime: runtime) {
    case .answered(let origins):
      var lines: [String] = []
      for (index, (options, theme)) in fontOriginCases.enumerated() {
        let copy = FontDelivery.builtinOrigin(options: options, theme: theme, features: features)
        if copy != origins[index] {
          lines.append("  abweichend: options \(JSJSON.stringify(.object(options))), theme \(JSJSON.stringify(.object(theme))): Quartz \(origins[index]), QuartzHub \(copy)")
        }
      }
      let head = "Schriftquelle der eingebauten Schriften (fontOriginOf): \(fontOriginCases.count) Fälle, "
        + (lines.isEmpty ? "alle wie Quartz" : "\(lines.count) abweichend (Exit 1)")
      return FontOriginCheck(lines: [head] + lines, mismatches: lines.count, unreadable: false)
    case .missing:
      return FontOriginCheck(lines: ["Schriftquelle der eingebauten Schriften: fontOriginOf deklariert, aber nicht gefunden (Exit 3)"],
                             mismatches: 0, unreadable: true)
    case .failed(let error):
      return FontOriginCheck(lines: ["Schriftquelle der eingebauten Schriften: nicht gefragt (Exit 3): \(error)"], mismatches: 0, unreadable: true)
    }
  }
}

extension QuartzFactsReport {
  /// The plugin sources `PluginSource` must read as Quartz does: every form Quartz names in its
  /// `SOURCE_FORMATS_HELP`, with and without a ref, and the edges of each.
  static let sourceCases: [JSONValue] = [
    "@quartz-community/explorer", "@scope/name", "github:boxi-os/quartz-forms", "github:boxi-os/quartz-forms#v0.6.1",
    "boxi-os/quartz-forms", "boxi-os/quartz-forms#v0.6.1", "a.b/c_d-e", "https://github.com/a/b.git",
    "https://github.com/a/b.git#v2", "https://gitlab.com/a/b", "git+https://github.com/a/b.git#main", "./frames/x",
    "../up/plugin/", "/abs/plugin", ".\\plugin", "..\\plugin", "C:\\plugins\\x", "c:/plugins/x", "plain", ".hidden/x",
  ].map(JSONValue.string) + [
    .object(JSONObject([("repo", .string("github:a/b")), ("name", .string("own"))])),
    .object(JSONObject([("repo", .string("a/b"))])),
    .object(JSONObject([("repo", .string("./x")), ("name", .string("y"))])),
  ]

  public struct SourceCheck: Sendable {
    public var lines: [String]
    public var mismatches: Int
    public var unreadable: Bool
  }

  /// `PluginSource.quartzName`, `isNpm` and `isLocal` against the project's `extractPluginName` and
  /// `parseGitSource`; a source Quartz cannot parse is not compared (Quartz refuses it anyway).
  public static func sources(project: String, runtime: RuntimeLocation = .current) async -> SourceCheck {
    switch await QuartzCall.sources(project: project, sourceCases, runtime: runtime) {
    case .answered(let readings):
      var lines: [String] = []
      var compared = 0
      for (value, reading) in zip(sourceCases, readings) {
        guard let reading, let source = PluginSource(value) else { continue }
        compared += 1
        let ours = (source.quartzName, source.isNpm, PluginSource.isLocal(source.repo))
        if ours != (reading.name, reading.npm, reading.local) {
          lines.append("  abweichend: \(JSJSON.compact(value)): Quartz \(reading.name), npm \(reading.npm), lokal \(reading.local); "
                       + "QuartzHub \(ours.0), npm \(ours.1), lokal \(ours.2)")
        }
      }
      let head = "Plugin-Quellen (extractPluginName, parseGitSource): \(compared) von \(sourceCases.count) Fällen von Quartz gelesen, "
        + (lines.isEmpty ? "alle wie Quartz" : "\(lines.count) abweichend (Exit 1)")
      return SourceCheck(lines: [head] + lines, mismatches: lines.count, unreadable: false)
    case .missing:
      return SourceCheck(lines: ["Plugin-Quellen: kein extractPluginName (vor Quartz 5.1)"], mismatches: 0, unreadable: false)
    case .failed(let error):
      return SourceCheck(lines: ["Plugin-Quellen: nicht gefragt (Exit 3): \(error)"], mismatches: 0, unreadable: true)
    }
  }
}
