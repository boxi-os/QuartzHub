import QuartzHubCore
import SwiftUI

/// Stile: everything that changes how the site looks, on one page, in the order of the CSS cascade
/// (QuartzControl's `routes/Styles`): Basis, Community-Themes, Variablen, Eigenes CSS, each
/// overriding the one before. One model for all four, one "Speichern" for the page.
struct StylesPage: View {
  let project: ProjectContext

  @State private var model: StylesModel
  /// The tab per window, by its stable name (docs/conventions.md, „Wo war ich“).
  @SceneStorage("styles.tab") private var tabID = StylesModel.Tab.basics.rawValue
  @State private var migrating = false
  @State private var migrateError: String?
  /// Bumped after every save, for what a tab reads again then.
  @State private var savedRound = 0
  @SceneStorage("styles.theme.selected") private var themeSelected: String?
  @SceneStorage("styles.themeCatalog.query") private var themeQuery = ""
  @State private var themeModel: ThemeModel
  @SceneStorage("styles.vars.selected") private var varSelected: String?
  @SceneStorage("styles.vars.openGroups") private var varOpenGroups = "baseColors"
  @SceneStorage("styles.allVars.open") private var varAllOpen = false
  @SceneStorage("styles.allVars.query") private var varQuery = ""
  @SceneStorage("styles.allVars.onlyChanged") private var varOnlyChanged = false
  @SceneStorage("styles.allVars.kind") private var varKind = "all"
  @SceneStorage("styles.allVars.openGroups") private var varOpenBrowseGroups = ""
  @SceneStorage("styles.vars.darkOpen") private var varDarkOpen = ""
  @SceneStorage("styles.pluginVars.open") private var varPluginsOpen = false
  @SceneStorage("styles.pluginVars.openPlugins") private var varOpenPlugins = ""
  @SceneStorage("styles.templateVars.openGroups") private var varOpenTemplateGroups = ""
  @State private var varScroll: String?
  @SceneStorage("styles.css.openTabs") private var cssOpenTabs = CssTab.mainTab
  @SceneStorage("styles.css.activeTab") private var cssActiveTab = CssTab.mainTab
  @State private var cssCheck: ScssCheck.Result?
  @State private var cssChecking = false
  @State private var cssInsertion: CodeInsertion?
  @State private var cssComponent = ""
  @State private var cssReferences: [StyleFiles.Reference] = []
  @Environment(\.unsavedGuard) private var unsaved
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  init(project: ProjectContext) {
    self.project = project
    let model = StylesModel(project: project)
    _model = State(initialValue: model)
    _themeModel = State(initialValue: ThemeModel(styles: model))
  }

  private var tab: StylesModel.Tab { StylesModel.Tab(rawValue: tabID) ?? .basics }

  var body: some View {
    PageScaffold(page: .styles) {
      content
      // Four tabs are wider than the middle column of the smallest window with the inspector:
      // PageTabs makes them a menu there, or the window grows past its frame (seen at 1000 × 700).
      .pageTabs(StylesModel.Tab.allCases.map { PageTabs.Tab(id: $0.rawValue, title: $0.title) }, selection: $tabID, identifier: "styles.tabs")
      .historyTab(page: .styles, tab: $tabID)
      // The project's theme picked and then changed (Verwenden, another source): the pick goes with
      // it, so the inspector keeps the settings in front instead of the theme left behind.
      .onChange(of: themeModel.activeRow) { old, new in
        if themeSelected == old, let new { themeSelected = new }
      }
      .task {
        await model.load()
      }
      .task(id: model.config == nil ? nil : FontDelivery.activeThemeId(model.config!) ?? "") {
        // Once read, and again for a different theme: that is a different variable table.
        if model.config != nil { await model.reloadGraph() }
      }
      // The same save as the button: ⌘S and „Speichern“ in the leave question skipped the SCSS
      // check of Eigenes CSS and the fonts' reread (review 2026-11-13, handbook, M4).
      .unsavedChanges(model.dirty, canSave: !model.saving && model.config != nil) {
        await save()
      }
      .toolbar {
        // Speichern only with something to save, no badge beside it (as on Konfiguration). Eigenes
        // CSS and Community-Themes put it after their own actions: a toolbar of an inner view comes
        // after this one.
        if tab != .customCss && tab != .theme {
          ToolbarItem(placement: .primaryAction) { saveButton }
        }
      }
    } inspector: {
      if tab == .theme, model.config != nil, model.features.themesCore3, let inspector = themeInspector {
        inspector
      } else if tab == .customCss, model.config != nil {
        CssFilesInspector(model: model, activeTab: cssActiveTab, open: openCssTab, afterFileOp: afterCssFileOp, applyOrder: applyCssOrder,
                          extra: AnyView(Group {
                            PluginReferences(references: cssReferences)
                            CssVariableReference(model: model, insert: { cssInsertion = CodeInsertion(text: $0) }, goToVariables: { tabID = StylesModel.Tab.variables.rawValue })
                            ActiveStylesSection(model: model)
                          }))
      } else if tab == .variables, let varSelected, model.config != nil, varSelected.hasPrefix(PluginVariableKey.prefix) {
        if let (plugin, variable) = PluginVariableKey.find(varSelected, in: model.pluginVariables) {
          PluginVariableInspector(plugin: plugin, variable: variable, model: model)
            .id(varSelected)
        } else {
          pageContext
        }
      } else if tab == .variables, let varSelected, model.config != nil {
        VariableInspector(key: varSelected, model: model, darkOpen: VariablesPlace.lines(varDarkOpen).contains(varSelected),
                          setDarkOpen: { open in
                            let has = VariablesPlace.lines(varDarkOpen).contains(varSelected)
                            if open != has { varDarkOpen = VariablesPlace.toggled(varDarkOpen, varSelected) }
                          }, navigate: navigateToVariable)
          .id(varSelected)
      } else {
        pageContext
      }
    }
  }

  // MARK: Eigenes CSS

  /// The whole chain with the project's own Sass.
  private func runCssCheck() async {
    cssChecking = true
    let environment = await AppServices.current()
    cssCheck = await ScssCheck.check(project: project.path, runtime: environment.runtime)
    cssChecking = false
  }

  /// The picked component's plugin's own stylesheets, read only.
  private func loadCssReferences() async {
    let plugin = ComponentSelectors.list(model.config?.plugins ?? []).first { $0.selector == cssComponent }?.plugin ?? ""
    guard !plugin.isEmpty else { cssReferences = []; return }
    let path = project.path
    // Where Quartz puts it: since 5.4 an npm plugin package.json does not list is under .quartz/plugins/@scope/name.
    let source = (model.config?.plugins ?? []).first { $0.name == plugin }.flatMap { PluginSource($0.source) }
    let directory: String? = if let source {
      PluginSchemaReader.packageDirectory(project: path, source: source,
                                          directories: await PluginDirectories.ask(project: path, sources: [source]))
    } else { nil }
    cssReferences = (try? await Task.detached { try StyleFiles.references(plugin: plugin, project: path, directory: directory) }.value) ?? []
  }

  private func openCssTab(_ tab: String) {
    cssOpenTabs = VariablesPlace.adding(cssOpenTabs, tab)
    cssActiveTab = tab
  }

  /// Every file operation rewrites the load order in custom.scss: its draft is read again (kept and
  /// flagged when it has edits), and the check runs.
  private func afterCssFileOp() async {
    await model.reloadFiles()
    await model.reloadScss(after: .stylesheets)
    await runCssCheck()
  }

  private func applyCssOrder(_ next: [String]) async {
    do {
      try await StyleSheets.setImportOrder(next, project: project.path)
      await afterCssFileOp()
    } catch {
      Announce.post(StylesModel.message(error))
    }
  }

  private var variablesPlace: VariablesPlace {
    VariablesPlace(selected: $varSelected, openGroups: $varOpenGroups, allOpen: $varAllOpen, query: $varQuery, onlyChanged: $varOnlyChanged,
                   kind: $varKind, openBrowseGroups: $varOpenBrowseGroups, darkOpen: $varDarkOpen, pluginsOpen: $varPluginsOpen,
                   openPlugins: $varOpenPlugins, openTemplateGroups: $varOpenTemplateGroups)
  }

  /// A chip in the inspector jumps to a variable: select it, open the group its row is in (Quartz's
  /// catalogue, the template's, or the list of all the others, there with its name in the search),
  /// and scroll to it. The search covers neither catalogue, so for their variables it stays as it is.
  private func navigateToVariable(_ key: String) {
    varSelected = key
    if let def = CssVariables.definition(key) {
      varOpenGroups = VariablesPlace.adding(varOpenGroups, def.group)
    } else if let part = model.templateVariables.flatMap({ PluginVariablesSection.sections($0) })?
      .first(where: { $0.variables.contains { $0.name == key } }) {
      varOpenTemplateGroups = VariablesPlace.adding(varOpenTemplateGroups, part.id)
    } else {
      varAllOpen = true
      varQuery = key
    }
    varScroll = key
  }

  /// Community-Themes: a theme of the list that is not the project's shows its details; the
  /// project's theme (picked, or nothing picked) its settings; nil without an entry and selection.
  private var themeInspector: AnyView? {
    let active = themeModel.activeRow
    if let themeSelected, themeSelected != active {
      if let own = ThemeModel.ownName(ofRow: themeSelected) {
        return AnyView(OwnThemeInspector(theme: themeModel, name: own).id(themeSelected))
      }
      if themeSelected == ThemeModel.builtInRow {
        return AnyView(ThemeInspector(theme: themeModel, item: nil).id(themeSelected))
      }
      if let item = themeModel.listing?.themes.first(where: { $0.name == themeSelected }) {
        return AnyView(ThemeInspector(theme: themeModel, item: item).id(themeSelected))
      }
    }
    guard themeModel.entry != nil else { return nil }
    return AnyView(ThemeSettingsInspector(theme: themeModel, goToVariables: { tabID = StylesModel.Tab.variables.rawValue }))
  }

  private var pageContext: some View {
    InspectorPageContext(page: .styles) {
      if model.config != nil {
        Section { Text(cascadeLine).foregroundStyle(.secondary) }
        if tab == .variables { variablesSummary }
      }
    }
  }

  /// The Variablen tab with nothing selected: what there is, and the user's own changes to jump to.
  @ViewBuilder private var variablesSummary: some View {
    let curated = Set(CssVariables.all.map(\.key))
    let extra = VariableResolve.allKnownKeys(model.context).filter { !curated.contains($0) }.count
    let changed = model.overrides.map(\.key).sorted()
    Section(L10n.t("styles.variables.panelEmptyTitle")) {
      Note(L10n.t("styles.variables.panelEmptyText"))
      LabeledContent(L10n.t("styles.variables.summaryMain"), value: String(CssVariables.all.count))
      LabeledContent(L10n.t("styles.variables.summaryAll"), value: String(extra))
      LabeledContent(L10n.t("styles.variables.summaryChanged"), value: String(changed.count))
      ForEach(changed.prefix(24), id: \.self) { key in
        Button("--\(key)") { navigateToVariable(key) }.buttonStyle(.link).font(.system(.callout, design: .monospaced))
      }
      if changed.count > 24 { Note(L10n.t("styles.variables.moreKeys", count: changed.count - 24)) }
    }
  }

  private var saveButton: SaveButton {
    SaveButton(saving: model.saving, disabled: !model.dirty || model.saving || model.config == nil, identifier: "styles.save") {
      _ = await save()
    }
  }

  private func save() async -> Bool {
    let saved = await model.save(from: tab)
    savedRound += 1
    if tab == .customCss { await runCssCheck() }
    return saved
  }

  /// "Reihenfolge: Basis → …", and how many variables are overridden.
  private var cascadeLine: String {
    guard let config = model.config else { return "" }
    var line = ThemeAuthoring.active(config).map {
      model.isCopy($0) ? L10n.t("styles.cascade.ownCopy", ["name": $0]) : L10n.t("styles.cascade.ownTheme", ["name": $0])
    }
      ?? FontDelivery.activeThemeId(config).map { L10n.t("styles.cascade.themeActive", ["themeId": $0]) } ?? L10n.t("styles.cascade.themeInactive")
    if !model.overrides.isEmpty { line += " " + L10n.t("styles.cascade.overrides", count: model.overrides.count) }
    return line
  }

  @ViewBuilder private var content: some View {
    if let error = model.loadError {
      Callout(.error) {
        Text(L10n.t("styles.loadFailed")).fontWeight(.medium)
        Text(error).font(.system(.callout, design: .monospaced)).textSelection(.enabled)
      }
      .padding(Spacing.page)
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
      .accessibilityElement(children: .contain)
      .accessibilityIdentifier("page.styles")
    } else if model.config == nil {
      ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityIdentifier("page.styles")
    } else {
      VStack(spacing: 0) {
        notes
        switch tab {
        case .basics:
          BasicsTab(model: model, goTo: { tabID = $0.rawValue }, savedRound: savedRound) { _ = await save() }
        case .theme:
          ThemeTab(theme: themeModel, selection: $themeSelected, query: $themeQuery, saveButton: saveButton, savedRound: savedRound)
        case .variables:
          VariablesTab(model: model, place: variablesPlace, scrollTarget: $varScroll)
        case .customCss:
          CssTab(model: model, saveButton: saveButton, openTabs: $cssOpenTabs, activeTab: $cssActiveTab, check: $cssCheck, checking: $cssChecking,
                 runCheck: runCssCheck, insertion: $cssInsertion, component: $cssComponent)
            .task(id: cssComponent) { await loadCssReferences() }
            // Checked on arrival too: an error made outside the app is worth seeing before the next edit.
            .task { await runCssCheck() }
        }
      }
      .accessibilityElement(children: .contain)
      .accessibilityIdentifier("page.styles")
    }
  }

  /// The save's sentences and the move to `_quartzcontrol.scss`, above every tab: they are about
  /// the page, not about the tab in front.
  @ViewBuilder private var notes: some View {
    let failed = model.status == .failed ? model.message : nil
    let move = model.scss?.info.moved == false
    VStack(alignment: .leading, spacing: Spacing.xs) {
      if let failed {
        Callout(.error) { Text(failed).textSelection(.enabled).accessibilityIdentifier("styles.saveError") }
      }
      if let note = model.fontNote {
        Callout(.info) { Text(note).textSelection(.enabled).accessibilityIdentifier("styles.note") }
      }
      if move { moveNote }
    }
    .frame(maxWidth: FormWidth.wide, alignment: .leading)
    .padding(.horizontal, Spacing.page)
    .padding(.top, failed != nil || model.fontNote != nil || move ? Spacing.s : 0)
    .frame(maxWidth: .infinity)
    .animation(Motion.layout(reduce: reduceMotion), value: "\(failed ?? "")|\(model.fontNote ?? "")|\(move)")
  }

  /// A project in 1.0's form keeps working, so this asks rather than does: a moved project is one an
  /// older QuartzControl reads without variables and stylesheets.
  private var moveNote: some View {
    // A failed move turns the note itself into the error, not a second box inside it.
    Callout(migrateError == nil ? .info : .error) {
      Text(L10n.t("styles.migrate.note"))
      HStack {
        Button(migrating ? L10n.t("styles.migrate.running") : L10n.t("styles.migrate.action")) {
          Task {
            migrating = true
            migrateError = nil
            do { try await model.migrate() } catch { migrateError = StylesModel.message(error) }
            migrating = false
          }
        }
        .disabled(migrating || model.dirty)
        .accessibilityIdentifier("styles.migrate")
        if model.dirty { Text(L10n.t("styles.migrate.saveFirst")).foregroundStyle(.secondary) }
      }
      if let migrateError { Text(migrateError) }
    }
  }
}
