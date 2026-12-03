import Foundation

/// What becomes of qc-basic's own variables (`--tpl-…`) when its `content.scss` and `callouts.scss`
/// are cut to the site's part. 1.3.0 left them alone: nothing read the callout colors, `--tpl-text-2xl`
/// and `--tpl-leading-tight` any more, a color the user had set was lost on the site, and the
/// Variables tab kept offering rows without effect (measured 2026-12-03, decisions/eigenes-theme.md,
/// „Nach 1.3.0“). Now a value the user changed goes into the theme under Obsidian's name, a variable
/// nothing reads any more goes, and the template's catalogue names Obsidian's instead.
extension ThemeMigration {
  /// One of qc-basic's variables whose rule the theme took over.
  struct Taken {
    /// Without `--`, as `VariableOverride.key`.
    var key: String
    /// The stylesheet that read it for the note; only a shipped one is cut.
    var sheet: String
    /// What QuartzHub Basis says it with; its row in the catalogue too.
    var obsidian: String
    /// The value qc-basic shipped, the same in every version (QuartzControl 1.3.0 to 2026-11-22).
    var light: String
    var dark: String?
    /// With the template's own stylesheets nothing reads it after the move.
    var vanishes: Bool { key == "tpl-text-2xl" || key == "tpl-leading-tight" || (key.hasPrefix("tpl-callout-") && key != "tpl-callout-danger") }
  }

  static let taken: [Taken] = [
    Taken(key: "tpl-callout-note", sheet: "callouts.scss", obsidian: "callout-default", light: "#1D4ED8", dark: "#93B8FF"),
    Taken(key: "tpl-callout-abstract", sheet: "callouts.scss", obsidian: "callout-summary", light: "#0369A1", dark: "#67C7EF"),
    Taken(key: "tpl-callout-info", sheet: "callouts.scss", obsidian: "callout-info", light: "#0E7490", dark: "#5AC8DE"),
    Taken(key: "tpl-callout-todo", sheet: "callouts.scss", obsidian: "callout-todo", light: "#0E7490", dark: "#5AC8DE"),
    Taken(key: "tpl-callout-tip", sheet: "callouts.scss", obsidian: "callout-tip", light: "#0F766E", dark: "#5AD3BC"),
    Taken(key: "tpl-callout-success", sheet: "callouts.scss", obsidian: "callout-success", light: "#136B34", dark: "#6DD68F"),
    Taken(key: "tpl-callout-question", sheet: "callouts.scss", obsidian: "callout-question", light: "#8A5A00", dark: "#E8C25E"),
    Taken(key: "tpl-callout-warning", sheet: "callouts.scss", obsidian: "callout-warning", light: "#9A4B06", dark: "#F0A868"),
    Taken(key: "tpl-callout-failure", sheet: "callouts.scss", obsidian: "callout-fail", light: "#B02020", dark: "#FF9C93"),
    // Stays as a variable too: the form errors read it.
    Taken(key: "tpl-callout-danger", sheet: "callouts.scss", obsidian: "callout-error", light: "#B02020", dark: "#FF9C93"),
    Taken(key: "tpl-callout-bug", sheet: "callouts.scss", obsidian: "callout-bug", light: "#A21D62", dark: "#FF9BC8"),
    Taken(key: "tpl-callout-example", sheet: "callouts.scss", obsidian: "callout-example", light: "#6D28D9", dark: "#C3A6F7"),
    Taken(key: "tpl-callout-quote", sheet: "callouts.scss", obsidian: "callout-quote", light: "var(--secondary)"),
    Taken(key: "tpl-text-3xl", sheet: "content.scss", obsidian: "h1-size", light: "2.25rem"),
    Taken(key: "tpl-text-2xl", sheet: "content.scss", obsidian: "h2-size", light: "1.75rem"),
    Taken(key: "tpl-text-xl", sheet: "content.scss", obsidian: "h3-size", light: "1.4rem"),
    Taken(key: "tpl-text-lg", sheet: "content.scss", obsidian: "h4-size", light: "1.15rem"),
    Taken(key: "tpl-leading-tight", sheet: "content.scss", obsidian: "line-height-tight", light: "1.25"),
    Taken(key: "tpl-space-lg", sheet: "content.scss", obsidian: "p-spacing", light: "1.5rem"),
    Taken(key: "tpl-space-xl", sheet: "content.scss", obsidian: "heading-spacing", light: "2.5rem"),
    Taken(key: "tpl-surface-code", sheet: "content.scss", obsidian: "code-background",
          light: "color-mix(in srgb, var(--lightgray) 40%, var(--light))", dark: "var(--lightgray)"),
  ]

  /// Variables the two stylesheets also read inside the note, where the theme has no one variable for
  /// them: a changed value keeps acting around the note only, which the sheet says. `--tpl-text-3xl`
  /// is also the page title's, and stays out of it there: the theme makes the title smaller on a phone
  /// (`--inline-title-size` on `body`), and the variables block, per mode, would win over that.
  static let outsideOnly: [(key: String, light: String)] = [
    ("tpl-space-2xs", "0.25rem"), ("tpl-space-xs", "0.5rem"), ("tpl-space-sm", "0.75rem"), ("tpl-space-md", "1rem"),
    ("tpl-radius-sm", "4px"), ("tpl-radius-md", "8px"), ("tpl-rule", "var(--lightgray)"), ("tpl-rule-strong", "var(--gray)"),
    ("tpl-rule-width", "1px"), ("tpl-surface", "var(--lightgray)"),
    ("tpl-surface-tint", "var(--highlight)"),
    ("tpl-text-sm", "0.875rem"), ("tpl-text-base", "1rem"), ("tpl-tracking-label", "0.08em"), ("tpl-tracking-caps", "0.06em"),
    ("tpl-underline-offset", "0.18em"), ("tpl-accent-bar", "3px"), ("tpl-text-3xl", "2.25rem"),
  ]

  struct TemplateMove: Equatable {
    /// The user's values under Obsidian's names.
    var carried: [VariableOverride] = []
    /// Variables nothing reads any more, whether or not the project sets them.
    var retired: [String] = []
    /// Changed variables that act only around the note from now on.
    var outside: [String] = []
  }

  static func templateMove(project: String, overrides: [VariableOverride], sheets: [Sheet]) throws -> TemplateMove {
    let cut = Set(sheets.compactMap { if case .shortened(let file) = $0 { file } else { nil } })
    let candidates = taken.filter { cut.contains($0.sheet) }
    guard !candidates.isEmpty else { return TemplateMove() }
    var move = TemplateMove()
    for rule in candidates {
      guard let own = overrides.first(where: { $0.key == rule.key }), !same(own, light: rule.light, dark: rule.dark) else { continue }
      // A value the project already sets in Obsidian's name is the more exact one.
      guard !overrides.contains(where: { $0.key == rule.obsidian }) else { continue }
      move.carried.append(VariableOverride(key: rule.obsidian, light: inObsidiansNames(own.light), dark: own.dark.map(inObsidiansNames),
                                           lightOnly: own.lightOnly))
    }
    let text = try textWithoutCutRules(project: project, overrides: overrides, cut: cut, candidates: Set(candidates.map(\.key)))
    move.retired = candidates.map(\.key).filter { !JSText.test(text, "--\(NSRegularExpression.escapedPattern(for: $0))(?![\\w-])") }
    move.outside = outsideOnly.filter { rule in
      overrides.contains { $0.key == rule.key && !same($0, light: rule.light, dark: nil) }
    }.map(\.key)
    return move
  }

  private static func same(_ own: VariableOverride, light: String, dark: String?) -> Bool {
    func plain(_ value: String?) -> String { JS.trim(value ?? "").lowercased() }
    let ownDark = plain(own.dark)
    return !own.lightOnly && plain(own.light) == plain(light)
      && (ownDark == plain(dark) || (dark == nil && ownDark == plain(light)))
  }

  /// `var(--secondary)` → `var(--text-accent)`: Obsidian has no Quartz names, and the theme goes there too.
  private static func inObsidiansNames(_ value: String) -> String {
    ThemeAuthoring.colorTargets.reduce(value) { text, target in
      JSText.replaceAll(text, "var\\([\(JSText.space)]*--\(target.quartz)(?![\\w-])", template: "var(\(target.obsidian[0])")
    }
  }

  /// Every text of the project that could read one of the variables, as it is after the move: looked
  /// for broadly (stylesheets, loaded or not, own frames, static files, own themes, the config), since
  /// a variable found here stays. Out of it are the two files' old text and the variables' own lines
  /// in the `css-vars` block.
  private static func textWithoutCutRules(project: String, overrides: [VariableOverride], cut: Set<String>,
                                          candidates: Set<String>) throws -> String {
    let custom = customFolder(project)
    let gone = Set(cut.map { NodePath.join(custom, $0) })
    var parts = overrides.filter { !candidates.contains($0.key) }.flatMap { [$0.light, $0.dark ?? ""] }
    func add(_ dir: String) throws {
      for entry in Posix.entries(dir) ?? [] {
        let path = NodePath.join(dir, entry.name)
        switch entry.kind {
        case .directory: try add(path)
        case .file:
          guard [".scss", ".css", ".md", ".html", ".svg", ".json", ".js", ".ts", ".tsx", ".yaml", ".yml"].contains(where: entry.name.hasSuffix),
                !gone.contains(path) else { continue }
          let text = try StyleSheets.readText(path)
          parts.append(NodePath.dirname(path) == StyleSheets.stylesDirectory(project) ? ManagedBlocks.strip(text, "css-vars") : text)
        default: continue
        }
      }
    }
    for dir in [StyleSheets.stylesDirectory(project), NodePath.join(project, "quartz/static"), NodePath.join(project, "themes"),
                LayoutFrames.framesDirectory(project)] { try add(dir) }
    let config = NodePath.join(project, "quartz.config.yaml")
    if Posix.kind(config) == .file { parts.append(try StyleSheets.readText(config)) }
    return try parts.joined(separator: "\n") + "\n" + cut.map(websitePart).joined(separator: "\n")
  }

  /// The template's catalogue (`quartz-variables`, `TemplateVariables`) after the move, only inside the
  /// comment; nil when nothing changes. The rows qc-basic shipped become those of the template with
  /// the theme (`website/variables.json`, the same file `scripts/template-theme-variables.mjs` writes
  /// the template with): Obsidian's names where a variable went, its row keeping group and explanation
  /// and setting the theme's value from now on, and a truer sentence where one lost half its work. A
  /// row the user changed only gets the new name. `whole`: both stylesheets were cut.
  static func catalogue(_ text: String, retired: [String], whole: Bool) throws -> String? {
    var out = text
    for match in JSText.matches(text, TemplateVariables.marker) {
      guard let body = match.groups[1] else { continue }
      var next = body
      for row in try shippedRows() where retired.contains(row.name) || (whole && !taken.contains { $0.key == row.name && $0.vanishes }) {
        next = next.replacingOccurrences(of: row.from, with: row.to.joined(separator: ",\n    "), options: .literal)
      }
      for rule in taken where retired.contains(rule.key) {
        next = JSText.replaceAll(next, "(\"name\"[\(JSText.space)]*:[\(JSText.space)]*\")\(NSRegularExpression.escapedPattern(for: rule.key))\"",
                                 template: "$1\(rule.obsidian)\"")
      }
      out = out.replacingOccurrences(of: body, with: next, options: .literal)
    }
    return out == text ? nil : out
  }

  private static func shippedRows() throws -> [(name: String, from: String, to: [String])] {
    let rows = try JSJSON.parse(Data(ThemeAuthoring.basisResource("website/variables.json").utf8)).objectValue?["rows"]?.arrayValue ?? []
    return try rows.map { row in
      guard let from = row.objectValue?["from"]?.stringValue, let name = try JSJSON.parse(Data(from.utf8)).objectValue?["name"]?.stringValue,
            let to = row.objectValue?["to"]?.arrayValue?.compactMap(\.stringValue) else { throw CocoaError(.fileReadCorruptFile) }
      return (name, from, to)
    }
  }
}
