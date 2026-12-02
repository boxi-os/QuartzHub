import QuartzHubCore
import SwiftUI

/// Basis, the bottom layer of the cascade (QuartzControl's `Styles/Basics.tsx`): the classic colours
/// and the three font slots Quartz writes straight into `:root` from the config. Everything the
/// other three tabs do sits on top of this.
struct BasicsTab: View {
  let model: StylesModel
  let goTo: (StylesModel.Tab) -> Void
  /// Bumped by the page after a save: saving may have fetched the Google fonts into the project.
  let savedRound: Int
  /// The page's save, as the toolbar runs it.
  let save: () async -> Void

  @Environment(\.unsavedGuard) private var unsaved
  @Environment(\.openPage) private var openPage
  @State private var headingsOpen = false
  @State private var faces: [SiteFonts.Face] = []
  @State private var built: Bool?
  @State private var unused: [FontService.Unused] = []
  @State private var removing: String?
  @State private var unusedError: String?
  @State private var fixBusy: String?
  @State private var fixError: String?
  @State private var fetching = false
  @State private var pendingFont: String?
  @State private var importFamily = ""
  @State private var importSlot = ""
  @State private var importing = false
  @State private var importMessage: String?
  @State private var held = FontService.Held()

  static let slots = ["header", "body", "code"]
  static let fontVariable = ["header": "headerFont", "body": "bodyFont", "code": "codeFont"]

  private var config: QuartzConfig { model.config ?? QuartzConfig() }
  private var theme: JSONObject { config.theme }
  private var fontOrigin: String { theme["fontOrigin"]?.stringValue ?? "googleFonts" }
  private var themeId: String? { FontDelivery.activeThemeId(config) }

  var body: some View {
    SettingsForm {
      themeBanner
      fontsSection
      themeFontsSection
      heldSection
      fixesSection
      colorSections
    }
    .task(id: "\(themeId ?? "")|\(FontDelivery.themeFontsEnabled(config))|\(savedRound)") { await reloadFaces() }
    .task(id: "\(draftFamilies.joined(separator: "|"))|\(faces.count)|\(savedRound)") { await reloadUnused() }

  }

  // MARK: The theme above

  /// Which of these values the active theme takes over, asked per variable of the installed theme:
  /// a theme that declares no `--textHighlight` leaves that field working. Nothing is disabled.
  private func overriddenByTheme(_ variable: String) -> Bool {
    // An own theme takes these values from here (B4): nothing is overridden. A copy brings its own.
    (ownTheme == nil || ownIsCopy) && model.graph?.vars[variable]?["origin"] == .string("theme")
  }

  /// The own theme the draft loads (`themes/<Name>/`).
  private var ownTheme: String? { ThemeAuthoring.active(config) }
  /// A copied community theme has no blocks: Basis does not write into it (ThemeCopy).
  private var ownIsCopy: Bool { model.isCopy(ownTheme) }

  private var colorKeys: [String] {
    var keys: [String] = []
    if case .object(let colors)? = theme["colors"] {
      for mode in colors.keys {
        guard case .object(let palette)? = colors[mode] else { continue }
        for key in palette.keys where !keys.contains(key) { keys.append(key) }
      }
    }
    return keys
  }

  @ViewBuilder private var themeBanner: some View {
    if let own = ownTheme, ownIsCopy {
      Callout(.info) {
        Text(L10n.t("themeEditor.ownThemeCopy", ["name": own]))
        Button(L10n.t("themeEditor.goToThemeTab")) { goTo(.theme) }.buttonStyle(.link)
      }
      .padding(.horizontal, Spacing.page)
      .padding(.top, Spacing.s)
    } else if let own = ownTheme {
      Callout(.info) {
        Text(L10n.t("themeEditor.ownThemeFollows", ["name": own]))
        Button(L10n.t("themeEditor.goToThemeTab")) { goTo(.theme) }.buttonStyle(.link)
      }
      .padding(.horizontal, Spacing.page)
      .padding(.top, Spacing.s)
    } else if let plugin = config.plugins.first(where: { FontDelivery.enabled($0) && FontDelivery.isThemePlugin($0) }) {
      Callout(.warning) {
        Group {
          if model.graphLoading {
            Text(L10n.t("themeEditor.overrideChecking"))
          } else {
            Text(L10n.t("themeEditor.overrideCounted", [
              "themeId": themeId ?? (plugin.source?.stringValue ?? ""),
              "colors": String(colorKeys.filter(overriddenByTheme).count), "totalColors": String(colorKeys.count),
              "fonts": String(Self.slots.filter { overriddenByTheme(Self.fontVariable[$0]!) }.count), "totalFonts": String(Self.slots.count)
            ]))
          }
        }
        Text(L10n.t("themeEditor.overrideStillEditable")).foregroundStyle(.secondary)
        Button(L10n.t("themeEditor.goToThemeTab")) { goTo(.theme) }.buttonStyle(.link)
      }
      .padding(.horizontal, Spacing.page)
      .padding(.top, Spacing.s)
    }
  }

  // MARK: Fonts

  /// One choice, three ways, over two settings underneath: Quartz's `fontOrigin` (Google or the
  /// project's own files) and whether QuartzHub fetches Google's files into the project (the draft's
  /// `cdnCaching: false`, with the Fonts plugin's and the built-in's origins to match). Two
  /// controls for it read as if fetched fonts were not the project's own files (user, 2026-11-22).
  private var fontWay: String {
    switch fontOrigin {
    case "local": "project"
    case "googleFonts": theme["cdnCaching"] == .bool(false) ? "fetched" : "google"
    default: fontOrigin
    }
  }

  private func setFontWay(_ way: String) {
    switch way {
    case "fetched", "google":
      model.setConfig(FontDelivery.withSelfHostedFonts(FontDelivery.withCoreFontOrigin(config, "googleFonts"), way == "fetched", model.features))
    case "project":
      model.setConfig(FontDelivery.withCoreFontOrigin(config, "local"))
    default:
      break
    }
  }

  private var fontWayNote: String? {
    let count = String(GoogleFontList.families.count)
    switch fontWay {
    case "fetched": return L10n.t("themeEditor.fontWay.fetchedNote", ["count": count])
    case "google": return L10n.t("themeEditor.fontWay.googleNote", ["count": count])
    case "project": return L10n.t("themeEditor.fontWay.projectNote")
    default: return nil
    }
  }

  /// What else loads fonts besides the chosen way: an old Fonts plugin or a built-in origin someone
  /// wrote by hand. The theme has its own section.
  private var otherLoaders: [FontDelivery.Loader] {
    FontDelivery.loaders(config, model.features).filter { loader in
      guard loader.via != "theme" else { return false }
      switch fontWay {
      case "fetched": return !(loader.via == "core" && loader.mode == "selfHosted")
      case "google": return !((loader.via == "core" || loader.via == "builtin") && loader.mode == "google")
      default: return true
      }
    }
  }

  private var fontsSection: some View {
    SettingsSection(L10n.t("themeEditor.fonts"), note: fontWayNote) {
      Picker(L10n.t("themeEditor.fontWay.label"), selection: Binding(get: { fontWay }, set: setFontWay)) {
        Text(L10n.t("themeEditor.fontWay.fetched")).tag("fetched")
        Text(L10n.t("themeEditor.fontWay.google")).tag("google")
        Text(L10n.t("themeEditor.fontWay.project")).tag("project")
        if !["fetched", "google", "project"].contains(fontWay) { Text(verbatim: fontWay).tag(fontWay) }
      }
      .pickerStyle(.radioGroup)
      .accessibilityIdentifier("styles.fontSource")
      ForEach(otherLoaders, id: \.self) { loader in
        Text(Self.loaderText(loader)).font(.callout)
          .foregroundStyle(loader.mode == "google" ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary))
      }
      ForEach(Self.slots, id: \.self) { slot in fontField(slot) }
      if model.features.fontsBuiltin { builtinFields }
      fontStateWarnings
    }
  }

  // MARK: Quartz 5.2's own font fields

  /// The interface font and one per heading level, written under `configuration.fonts` (Quartz
  /// 5.2's built-in). Quartz 5.2.0 loads none of them from Google, 5.2.1 loads them like the
  /// others (`QuartzFeatures.fontsLoadsAll`); QuartzHub fetches them when it holds the fonts
  /// (`FontDelivery.fetchedTypography`).
  @ViewBuilder private var builtinFields: some View {
    if FontDelivery.fontsBuiltin(config, model.features)?.enabled == true {
      fontField("interface", label: L10n.t("themeEditor.fontFor", ["slot": Self.slotTitle("interface")]),
                variable: FontDelivery.builtinVariable("interface"), name: builtinFamily("interface"),
                placeholder: L10n.t("themeEditor.interfaceFontDefault"),
                // core 3 sets `--font-interface` on body as `var(--font-interface-override), …`, and Quartz
                // fills the override from a font set here: the theme wins only while the field is empty
                // (measured in WebKit, decisions/phase-5-gleichstand.md, „Schriften und Variablen aus dem Build“).
                checkTheme: !model.features.themesCore3 || builtinFamily("interface").isEmpty) { setBuiltinFamily("interface", $0) }
      let levels = FontDelivery.builtinSlots.filter { $0 != "interface" }
      let named = levels.filter { !builtinFamily($0).isEmpty }
      Fold(isExpanded: $headingsOpen) {
        // As in `OptionsForm`: rows of their own inside the disclosure group lost the first
        // field's top border under the label (seen in dark, 2026-11-22).
        VStack(alignment: .leading, spacing: 12) {
          ForEach(levels, id: \.self) { level in
            fontField(level, label: L10n.t("themeEditor.fontFor", ["slot": Self.slotTitle(level)]),
                      variable: FontDelivery.builtinVariable(level), name: builtinFamily(level),
                      placeholder: L10n.t("themeEditor.headingFontsDefault"), checkTheme: false) { setBuiltinFamily(level, $0) }
          }
        }
        .padding(.top, 6)
      } label: {
        HStack {
          Text(L10n.t("themeEditor.headingFonts"))
          Spacer()
          Text(named.map { "\(Self.slotTitle($0)): \(builtinFamily($0))" }.joined(separator: " · "))
            .font(.callout).foregroundStyle(.secondary).lineLimit(1).truncationMode(.tail)
        }
      }
      .accessibilityIdentifier("styles.headingFonts")
      if fontOrigin != "local" && !FontDelivery.fetchesGoogleFonts(config) && !model.features.fontsLoadsAll {
        Note(L10n.t("themeEditor.builtinFonts.notFromGoogle"))
      }
    } else {
      HStack(alignment: .firstTextBaseline) {
        Note(L10n.t("themeEditor.builtinFonts.off"))
        Spacer()
        Button(L10n.t("themeEditor.builtinFonts.goToProcessing")) { openPage(.config, tab: ConfigPage.Tab.site.rawValue) }
          .buttonStyle(.link)
      }
    }
  }

  private func builtinFamily(_ slot: String) -> String {
    FontDelivery.familyOf(FontDelivery.builtinFont(config, model.features, slot))
  }

  private func setBuiltinFamily(_ slot: String, _ name: String) {
    model.setConfig(FontDelivery.withBuiltinFont(config, slot, name))
  }

  private func family(_ slot: String) -> String {
    FontDelivery.familyOf(theme["typography"]?[slot])
  }

  private var draftFamilies: [String] {
    let builtin = model.features.fontsBuiltin ? FontDelivery.builtinSlots.map(builtinFamily) : []
    return (Self.slots.map(family) + builtin).filter { !$0.isEmpty }
  }

  /// The field edits the name and leaves the weights of an object entry alone.
  private func setFamily(_ slot: String, _ name: String) {
    var typography = theme["typography"]?.objectValue ?? JSONObject()
    if case .object(var entry)? = typography[slot] {
      entry["name"] = .string(name)
      typography[slot] = .object(entry)
    } else {
      typography[slot] = .string(name)
    }
    setTheme("typography", .object(typography))
  }

  private func setTheme(_ key: String, _ value: JSONValue) {
    var next = config
    next.theme[key] = value
    model.setConfig(next)
  }

  /// The suggestions: under "local" the families the project declares, else Google's list.
  private func suggestions(_ text: String) -> [(name: String, meta: String)] {
    let query = StylesModel.trim(text)
    if fontOrigin == "local" {
      var seen: [String: String] = [:]
      var order: [String] = []
      for face in faces {
        if seen[face.family] == nil { order.append(face.family) }
        seen[face.family] = face.origin == "theme" ? L10n.t("themeEditor.fontFromTheme") : face.source
      }
      return order.filter { query.isEmpty || $0.localizedCaseInsensitiveContains(query) }.prefix(40).map { ($0, seen[$0] ?? "") }
    }
    return GoogleFontList.families.lazy.filter { query.isEmpty || $0.name.localizedCaseInsensitiveContains(query) }
      .prefix(40).map { ($0.name, Self.categoryLabel($0.category)) }
  }

  static func categoryLabel(_ category: GoogleFontList.Category) -> String {
    switch category {
    case .sansSerif: L10n.t("themeEditor.fontCategory.sansSerif")
    case .serif: L10n.t("themeEditor.fontCategory.serif")
    case .monospace: L10n.t("themeEditor.fontCategory.monospace")
    case .display: L10n.t("themeEditor.fontCategory.display")
    case .handwriting: L10n.t("themeEditor.fontCategory.handwriting")
    }
  }

  private func fontField(_ slot: String) -> some View {
    fontField(slot, label: L10n.t("themeEditor.fontFor", ["slot": Self.slotTitle(slot)]), variable: Self.fontVariable[slot]!,
              name: family(slot), placeholder: nil, checkTheme: true) { setFamily(slot, $0) }
  }

  /// `checkTheme`: whether a theme's value for `variable` can win. Not for a heading level: Quartz
  /// writes a level set here as an unlayered `hN { font-family }` (`buildUnlayeredCSS`), which beats
  /// the theme's layers; the interface font is only a variable in Quartz's layer.
  @ViewBuilder private func fontField(_ slot: String, label: String, variable: String, name: String, placeholder: String?,
                                      checkTheme: Bool, set: @escaping @MainActor @Sendable (String) -> Void) -> some View {
    let overridden = checkTheme && overriddenByTheme(variable)
    let ownVariable = model.overrides.contains { $0.key == variable }
    let trimmed = StylesModel.trim(name)
    // Google's CSS2 API is case-sensitive and leaves an unknown family out without a word; the list
    // is from a fixed date, so a name missing from it is worth a sentence, not a refusal, and not
    // even that when the project declares the family itself.
    let declaredHere = faces.contains { $0.family.lowercased() == trimmed.lowercased() }
    let unknownToGoogle = fontOrigin != "local" && !trimmed.isEmpty && !GoogleFontList.names.contains(trimmed) && !declaredHere
    let spelledDifferently = unknownToGoogle ? GoogleFontList.families.first { $0.name.lowercased() == trimmed.lowercased() }?.name : nil
    VStack(alignment: .leading, spacing: 4) {
      LabeledContent(label) {
        TextField(label, text: Binding(get: { name }, set: set), prompt: placeholder.map { Text($0) })
          .labelsHidden()
          .textFieldStyle(.roundedBorder)
          .foregroundStyle(overridden || ownVariable ? .secondary : .primary)
          .textInputSuggestions {
            ForEach(suggestions(name), id: \.name) { item in
              HStack {
                Text(item.name)
                Spacer()
                Text(item.meta).foregroundStyle(.secondary)
              }
              .textInputCompletion(item.name)
            }
          }
          .accessibilityIdentifier("styles.font.\(slot)")
      }
      if let spelledDifferently {
        warning(L10n.t("themeEditor.fontSpelledDifferently", ["name": spelledDifferently]))
      } else if unknownToGoogle {
        warning(L10n.t("themeEditor.fontUnknownToGoogle", ["date": GoogleFontList.fetchedOn]))
      }
      if overridden { warning(L10n.t("themeEditor.overriddenByTheme")) }
      if ownVariable {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
          warning(L10n.t("themeEditor.overriddenByVariable", ["variable": variable]))
          Button(L10n.t("themeEditor.goToVariablesTab")) { goTo(.variables) }.buttonStyle(.link).font(.caption)
        }
      }
    }
  }

  private func warning(_ text: String) -> some View {
    Callout(.warning, text)
  }

  // MARK: What the chosen way still lacks

  /// Under the fields: what the chosen way still lacks, and the base URL Quartz's own download needs.
  @ViewBuilder private var fontStateWarnings: some View {
    let state = FontDelivery.buildState(config, faces: faces, built: built, features: model.features)
    Group {
      if case .notBuilt? = state { warning(L10n.t("styleEditor.current.fontsNotBuilt")) }
      if case .missing(let families)? = state {
        warning(L10n.t("styleEditor.current.fontsMissingFromBuild", ["families": families.joined(separator: ", ")]))
      }
      if model.quartzStillDownloadsFonts {
        HStack(alignment: .firstTextBaseline) {
          warning(L10n.t("themeEditor.delivery.quartzStillDownloads"))
          Spacer()
          // The page's own save: it also writes whatever else is pending, and resets `dirty`. With
          // other edits pending the button says so; "Jetzt ins Projekt holen" saved them silently
          // (review 2026-11-13, nebenbei).
          Button(fetching ? L10n.t("themeEditor.delivery.fetching")
                 : model.dirty ? L10n.t("themeEditor.delivery.saveAndFetch") : L10n.t("themeEditor.delivery.fetchNow")) {
            Task {
              fetching = true
              await savePage()
              fetching = false
            }
          }
          .disabled(fetching || model.saving)
        }
      } else if case .notFetched(let families)? = state {
        warning(L10n.t("styleEditor.current.fontsNotFetched", ["families": families.joined(separator: ", ")]))
      }
      if case .noRule(let families)? = state {
        warning(L10n.t("styleEditor.current.fontsNoRule", ["families": families.joined(separator: ", ")]))
      }
      // Only Quartz's core downloading the Google fonts stops a build without a base URL (measured on
      // 5.2; quartz-fonts has not needed it since 1.0.1): as the file is now, or as saving writes it.
      if ProjectAttention.baseUrl(config).isEmpty && (model.configOnDisk.map { FontDelivery.coreDownloadsGoogleFonts($0, model.features) } == true
                                                       || FontDelivery.coreDownloadsGoogleFonts(FontDelivery.persist(config), model.features)) {
        Callout(.error, L10n.t("themeEditor.delivery.baseUrlMissing"))
      }
    }
  }

  /// Its own control. Under core 2 there is no option to fetch the theme's fonts into the project, so
  /// the only way to stop the requests to unpkg is to drop them, which changes how the site looks;
  /// core 3 puts them into the site itself.
  @ViewBuilder private var themeFontsSection: some View {
    // An own theme takes Quartz's fonts by design (themeFonts: false); the question is a community
    // theme's, copied or not.
    if ownTheme == nil || ownIsCopy || FontDelivery.themeFontsEnabled(config), FontDelivery.themeFontsEnabled(config) || FontDelivery.hasTheme(config) {
      let on = FontDelivery.themeFontsEnabled(config)
      let core3 = model.features.themesCore3
      SettingsSection(L10n.t("themeEditor.themeFonts.heading"),
                      note: on ? (core3 ? L10n.t("themeEditor.delivery.themeFontsLocalHint") : L10n.t("themeEditor.delivery.themeFontsHint"))
                        : (core3 ? L10n.t("themeEditor.delivery.themeFontsLocalOff") : L10n.t("themeEditor.delivery.themeFontsOff"))) {
        Toggle(L10n.t("themeEditor.delivery.themeFonts"), isOn: Binding(get: { on }, set: { model.setConfig(FontDelivery.withThemeFonts(config, $0)) }))
      }
    }
  }

  /// One literal key per loader, so `qh-check i18n` sees every one.
  static func loaderText(_ loader: FontDelivery.Loader) -> String {
    switch (loader.via, loader.mode) {
    case ("core", "google"): L10n.t("themeEditor.delivery.state.core.google")
    case ("core", _): L10n.t("themeEditor.delivery.state.core.selfHosted")
    case ("plugin", "google"): L10n.t("themeEditor.delivery.state.plugin.google")
    case ("plugin", _): L10n.t("themeEditor.delivery.state.plugin.selfHosted")
    case ("builtin", "google"): L10n.t("themeEditor.delivery.state.builtin.google")
    case ("builtin", _): L10n.t("themeEditor.delivery.state.builtin.selfHosted")
    case ("theme", "local"): L10n.t("themeEditor.delivery.state.theme.local")
    default: L10n.t("themeEditor.delivery.state.theme.cdn")
    }
  }

  private func savePage() async {
    await save()
  }

  // MARK: Known conflicts

  /// The ready-made stylesheets, only for conflicts this project has. Nothing is written until the
  /// button: the fix lands as an ordinary file under quartz/styles/custom/.
  @ViewBuilder private var fixesSection: some View {
    let applicable = FontDelivery.cssFixes.filter { $0.appliesTo(config, model.features) }
    if !applicable.isEmpty {
      SettingsSection(L10n.t("styles.fixes.heading"), note: L10n.t("styles.fixes.description")) {
        ForEach(applicable, id: \.id) { fix in
          let existing = model.fileSet?.files.first { $0.name == fix.fileName }
          HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
              Text(Self.fixTitle(fix.id))
              Text(Self.fixSummary(fix.id)).font(.callout).foregroundStyle(.secondary)
            }
            Spacer()
            if let existing {
              Text(L10n.t("styles.fixes.alreadyAdded", ["file": existing.name])).font(.callout).foregroundStyle(.secondary)
              Button(L10n.t("styles.fixes.open")) { goTo(.customCss) }.buttonStyle(.link)
            } else {
              Button(fixBusy == fix.id ? L10n.t("styles.fixes.adding") : L10n.t("styles.fixes.add")) { Task { await add(fix) } }
                .disabled(fixBusy != nil)
            }
          }
        }
        if let fixError { Callout(.error, fixError) }
      }
    }
  }

  /// The texts a fix's comment is written from, one literal key each.
  static func fixText(_ key: String) -> String {
    switch key {
    case "styles.fixes.heading-fonts.title": L10n.t("styles.fixes.heading-fonts.title")
    case "styles.fixes.heading-fonts.comment": L10n.t("styles.fixes.heading-fonts.comment")
    default: key
    }
  }

  static func fixTitle(_ id: String) -> String {
    id == "heading-fonts" ? L10n.t("styles.fixes.heading-fonts.title") : id
  }

  static func fixSummary(_ id: String) -> String {
    id == "heading-fonts" ? L10n.t("styles.fixes.heading-fonts.summary") : ""
  }

  private func add(_ fix: FontDelivery.CssFix) async {
    fixBusy = fix.id
    fixError = nil
    defer { fixBusy = nil }
    do {
      let created = try await StyleFiles.create(fix.fileName, project: model.project.path)
      try await StyleFiles.write(created.relativePath, fix.content(Self.fixText), project: model.project.path)
      await model.reloadFiles()
      // Creating rewrote the load order in custom.scss: the CSS tab's draft is read again.
      await model.reloadScss(after: .stylesheets)
      goTo(.customCss)
    } catch {
      fixError = StylesModel.message(error)
    }
  }

  // MARK: The project's font files

  /// Fetched and imported apart, because they behave apart: QuartzHub replaces what it fetched when
  /// the choice changes, and an imported family stays until it is removed (only once nothing names
  /// it: a family can be named in ways the search does not see, so nothing goes by itself).
  private var heldSection: some View {
    SettingsSection(L10n.t("themeEditor.heldFonts.heading"), note: L10n.t("themeEditor.heldFonts.description")) {
      if held.fetched.isEmpty && held.imported.isEmpty { Note(L10n.t("themeEditor.heldFonts.none")) }
      if !held.fetched.isEmpty {
        heldGroup(L10n.t("themeEditor.heldFonts.fetched"), held.fetched, removable: false)
      }
      if !held.imported.isEmpty {
        heldGroup(L10n.t("themeEditor.heldFonts.imported"), held.imported, removable: true)
      }
      if let unusedError { Callout(.error, unusedError) }
      importControls
      if let importMessage { Note(importMessage).textSelection(.enabled) }
    }
  }

  private func heldGroup(_ title: String, _ families: [FontService.Unused], removable: Bool) -> some View {
    VStack(alignment: .leading, spacing: 6) {
      Text(title).font(.callout.weight(.semibold)).foregroundStyle(.secondary)
        .accessibilityAddTraits(.isHeader)
      ForEach(families, id: \.family) { font in
        HStack(alignment: .firstTextBaseline) {
          Text(font.family)
          Spacer()
          Text(L10n.t("themeEditor.heldFonts.files", ["count": String(font.files.count)], count: font.files.count))
            .font(.callout).foregroundStyle(.secondary)
            .help(font.files.joined(separator: ", "))
          if removable {
            if let unusedFont = unused.first(where: { $0.family == font.family }) {
              Button(role: .destructive) {
                Task { await remove(unusedFont) }
              } label: {
                Label(removing == font.family ? L10n.t("themeEditor.unusedFonts.removing") : L10n.t("common.removeNamed", ["name": font.family]),
                      systemImage: "trash")
              }
              .labelStyle(.iconOnly)
              .buttonStyle(.borderless)
              .disabled(removing != nil)
            } else {
              Text(L10n.t("themeEditor.heldFonts.inUse")).font(.callout).foregroundStyle(.secondary)
            }
          }
        }
      }
    }
  }

  @ViewBuilder private var importControls: some View {
    Group {
      if pendingFont == nil {
        Button(L10n.t("themeEditor.heldFonts.import")) { pick() }
          .accessibilityIdentifier("styles.fontImport")
      } else {
        TextField(L10n.t("themeEditor.localFontFamily"), text: $importFamily)
        Picker(L10n.t("themeEditor.localFontSlot"), selection: $importSlot) {
          Text(L10n.t("themeEditor.localFontNoSlot")).tag("")
          ForEach(Self.slots, id: \.self) { Text(L10n.t("themeEditor.fontFor", ["slot": Self.slotTitle($0)])).tag($0) }
        }
        HStack {
          Spacer()
          Button(L10n.t("common.cancel")) { pendingFont = nil }
          Button(importing ? L10n.t("themeEditor.localFontImporting") : L10n.t("themeEditor.localFontConfirm")) { Task { await importFont() } }
            .disabled(importing || StylesModel.trim(importFamily).isEmpty)
        }
      }
    }
  }

  private func pick() {
    importMessage = nil
    guard let picked = FilePick.one(extensions: ["ttf", "otf", "woff", "woff2"], message: L10n.t("themeEditor.localFontPick")) else { return }
    let base = picked.split(separator: "/").last.map(String.init) ?? picked
    let stem = base.replacing(/\.(ttf|otf|woff2?|)$/.ignoresCase(), with: "")
    importFamily = StylesModel.trim(stem.replacing(/[-_]+/, with: " "))
    pendingFont = picked
  }

  private func importFont() async {
    guard let source = pendingFont else { return }
    let family = StylesModel.trim(importFamily)
    guard !family.isEmpty else { return }
    importing = true
    importMessage = nil
    defer { importing = false }
    let environment = await AppServices.current()
    let fonts = FontService(readConfig: { try await ConfigFile.read(project: $0, runtime: environment.runtime) })
    do {
      let imported = try await fonts.importFontFile(source, family: family, project: model.project.path)
      if !importSlot.isEmpty { setFamily(importSlot, family) }
      await reloadFaces()
      // The import wrote an @font-face rule into the stylesheets: the CSS tab's draft is read again.
      await model.reloadScss(after: .fontImport)
      // What the rule says now: the weight comes out of the file, and when the file names none
      // that is worth saying too.
      if let face = imported.face {
        importMessage = face.italic ? L10n.t("themeEditor.fontImportDetectedItalic", ["family": family, "weight": face.weight])
          : L10n.t("themeEditor.fontImportDetected", ["family": family, "weight": face.weight])
      } else {
        importMessage = L10n.t("themeEditor.fontImportUndetected", ["family": family])
      }
      Announce.post(importMessage ?? "")
      pendingFont = nil
      importFamily = ""
      importSlot = ""
    } catch {
      importMessage = StylesModel.message(error)
    }
  }

  private func remove(_ font: FontService.Unused) async {
    let text = font.files.isEmpty ? L10n.t("themeEditor.unusedFonts.confirmNoFiles", ["family": font.family])
      : L10n.t("themeEditor.unusedFonts.confirm", ["family": font.family], count: font.files.count)
    let (question, detail) = Confirm.split(text)
    guard await Confirm.ask(question, detail: detail, confirm: L10n.t("themeEditor.unusedFonts.confirmButton"), destructive: true,
                            window: unsaved?.window) else { return }
    removing = font.family
    unusedError = nil
    defer { removing = nil }
    let environment = await AppServices.current()
    let fonts = FontService(readConfig: { try await ConfigFile.read(project: $0, runtime: environment.runtime) })
    do {
      _ = try await fonts.removeImportedFont(font.family, project: model.project.path)
      await reloadFaces()
      await model.reloadScss(after: .fontRemoval)
    } catch {
      unusedError = StylesModel.message(error)
    }
  }

  // MARK: Colours

  /// The palettes under each other, each mode with its own rows: side by side every cell was half
  /// as wide (QuartzControl's `ColorGroup`). Leaves at the top level come first.
  @ViewBuilder private var colorSections: some View {
    let colors = theme["colors"]?.objectValue ?? JSONObject()
    let leaves = colors.keys.filter { colors[$0]?.stringValue != nil }
    if !leaves.isEmpty || colors.isEmpty {
      SettingsSection(L10n.t("themeEditor.colors")) {
        ForEach(leaves, id: \.self) { key in colorRow(path: [key], name: key) }
      }
    }
    ForEach(colors.keys.filter { colors[$0]?.objectValue != nil }, id: \.self) { mode in
      SettingsSection(leaves.isEmpty ? "\(L10n.t("themeEditor.colors")) · \(Self.modeTitle(mode))" : Self.modeTitle(mode)) {
        ForEach((colors[mode]?.objectValue?.keys ?? []).filter { colors[mode]?[$0]?.stringValue != nil }, id: \.self) { key in
          colorRow(path: [mode, key], name: key)
        }
      }
    }
  }

  /// The palettes and font slots in words; their keys are Quartz's ("lightMode", "header"), shown
  /// as they are only when QuartzHub has no word (review 2026-11-13, nebenbei).
  static func modeTitle(_ mode: String) -> String {
    switch mode {
    case "lightMode": L10n.t("themeEditor.modes.light")
    case "darkMode": L10n.t("themeEditor.modes.dark")
    default: mode
    }
  }

  static func slotTitle(_ slot: String) -> String {
    switch slot {
    case "header": L10n.t("themeEditor.slots.header")
    case "body": L10n.t("themeEditor.slots.body")
    case "code": L10n.t("themeEditor.slots.code")
    case "interface": L10n.t("themeEditor.slots.interface")
    case "h1", "h2", "h3", "h4", "h5", "h6": L10n.t("themeEditor.slots.level", ["level": String(slot.dropFirst())])
    default: slot
    }
  }

  private func colorValue(_ path: [String]) -> String {
    var value: JSONValue? = theme["colors"]
    for key in path { value = value?[key] }
    return value?.stringValue ?? ""
  }

  private func setColor(_ path: [String], _ text: String) {
    var colors = theme["colors"]?.objectValue ?? JSONObject()
    if path.count == 1 {
      colors[path[0]] = .string(text)
    } else {
      var palette = colors[path[0]]?.objectValue ?? JSONObject()
      palette[path[1]] = .string(text)
      colors[path[0]] = .object(palette)
    }
    setTheme("colors", .object(colors))
  }

  /// Dimmed, not disabled: the value has no effect while the theme is on, but it is the one that
  /// applies when the theme goes, and right now for a theme that does not declare it.
  private func colorRow(path: [String], name: String) -> some View {
    let overridden = overriddenByTheme(name)
    return LabeledContent {
      CssColorField(name: name, value: Binding(get: { colorValue(path) }, set: { setColor(path, $0) }),
                    identifier: "styles.color.\(path.joined(separator: "."))")
    } label: {
      HStack(spacing: 6) {
        Text(name).foregroundStyle(overridden ? .secondary : .primary)
        if overridden {
          Text(L10n.t("themeEditor.overriddenShort")).font(.caption2.weight(.semibold)).textCase(.uppercase).foregroundStyle(.orange)
        }
      }
    }
    .help(overridden ? L10n.t("themeEditor.overriddenByTheme") : "")
  }

  // MARK: Reading

  private func reloadFaces() async {
    let path = model.project.path
    let theme = FontDelivery.themeFontsEnabled(config)
    let read = await Task.detached { (SiteFonts.faces(project: path, theme: theme), SiteFonts.previewFonts(project: path, families: []).built) }.value
    faces = read.0
    built = read.1
    held = (try? await Task.detached { try FontService.heldFonts(project: path) }.value) ?? FontService.Held()
  }

  private func reloadUnused() async {
    let environment = await AppServices.current()
    let fonts = FontService(readConfig: { try await ConfigFile.read(project: $0, runtime: environment.runtime) })
    unused = (try? await fonts.unusedImportedFonts(project: model.project.path, draftFamilies: draftFamilies)) ?? []
  }
}
