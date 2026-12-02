import QuartzHubCore
import SwiftUI

/// Quartz's built-in processing on the Website tab: links, drafts, the content index and the
/// frontmatter (5.1) and the fonts (5.2), one section each, under `configuration.<key>`. The fields show what the build will
/// do (`BuiltinProcessing`, old plugin entries included) and write the configuration key, which
/// wins over an old entry. Only for a project whose Quartz has the built-ins (`QuartzFeatures`).
struct ProcessingSections: View {
  @Bindable var model: ConfigModel
  let project: ProjectContext

  private typealias Builtin = BuiltinProcessing.Builtin

  var body: some View {
    if let plan = model.builtins {
      SettingsSection(L10n.t("builtins.heading"), symbol: "gearshape.2", note: L10n.t("builtins.description")) {
        BuiltinMigration(project: project, pending: model.pendingMigrations, blockedByEdits: model.dirty, onConfigPage: true) {
          _ = try? await model.reread()
        }
      }
      links(plan)
      drafts(plan)
      contentIndex(plan)
      frontmatter(plan)
      if let fonts = plan.planned(.fonts) { self.fonts(fonts) }
    }
  }

  // MARK: sections

  private func links(_ plan: BuiltinProcessing.Plan) -> some View {
    SettingsSection(L10n.t("builtins.links.heading"), symbol: "link") {
      state(plan[.links])
      origin(.links)
      // Its own switch, outside the rest: with the section disabled whole, a built-in turned off
      // could not be turned on again here (review 2026-11-13, nebenbei).
      Toggle(L10n.t("builtins.links.enabled"), isOn: enabled(.links, plan))
        .accessibilityIdentifier("config.links.enabled")
      Group {
        FormField(hint: L10n.t("builtins.links.resolutionHint")) {
          Picker(L10n.t("builtins.links.resolution"), selection: text(.links, "markdownLinkResolution")) {
            Text(L10n.t("builtins.links.resolutionShortest")).tag("shortest")
            Text(L10n.t("builtins.links.resolutionRelative")).tag("relative")
            Text(L10n.t("builtins.links.resolutionAbsolute")).tag("absolute")
            unknown(.links, "markdownLinkResolution", known: ["shortest", "relative", "absolute"])
          }
          .accessibilityIdentifier("config.links.resolution")
        }
        FormField(hint: L10n.t("builtins.links.prettyLinksHint")) {
          Toggle(L10n.t("builtins.links.prettyLinks"), isOn: flag(.links, "prettyLinks"))
        }
        Toggle(L10n.t("builtins.links.openLinksInNewTab"), isOn: flag(.links, "openLinksInNewTab"))
        Toggle(L10n.t("builtins.links.externalLinkIcon"), isOn: flag(.links, "externalLinkIcon"))
        Toggle(L10n.t("builtins.links.lazyLoad"), isOn: flag(.links, "lazyLoad"))
        FormField(hint: L10n.t("builtins.links.brokenHint")) {
          Toggle(L10n.t("builtins.links.broken"), isOn: flag(.links, "disableBrokenWikilinks"))
        }
      }
      .disabled(!plan[.links].enabled)
    }
  }

  private func drafts(_ plan: BuiltinProcessing.Plan) -> some View {
    SettingsSection(L10n.t("builtins.drafts.heading"), symbol: "pencil.and.outline") {
      state(plan[.drafts])
      origin(.drafts)
      FormField(hint: L10n.t("builtins.drafts.publishHint")) {
        Toggle(L10n.t("builtins.drafts.publish"), isOn: Binding(
          get: { !plan.removesDrafts },
          set: { publish in
            model.setBuiltin(.drafts, "publish", .bool(publish))
            // Off (an old remove-draft entry that is off, or `enabled: false`) also publishes
            // drafts; leaving them out again needs it on.
            if !publish, !plan[.drafts].enabled { model.setBuiltin(.drafts, "enabled", .bool(true)) }
          }))
        .accessibilityIdentifier("config.drafts.publish")
      }
    }
  }

  private func contentIndex(_ plan: BuiltinProcessing.Plan) -> some View {
    let planned = plan[.contentIndex]
    return SettingsSection(L10n.t("builtins.contentIndex.heading"), symbol: "list.bullet.rectangle") {
      if case .replacedBy? = planned.note { state(planned) }
      origin(.contentIndex)
      FormField(hint: L10n.t("builtins.contentIndex.enabledHint")) {
        Toggle(L10n.t("builtins.contentIndex.enabled"), isOn: Binding(
          get: { planned.enabled },
          set: { model.setBuiltin(.contentIndex, "enabled", .bool($0)) }))
        .accessibilityIdentifier("config.contentIndex.enabled")
      }
      Group {
        Toggle(L10n.t("builtins.contentIndex.siteMap"), isOn: flag(.contentIndex, "enableSiteMap"))
        Toggle(L10n.t("builtins.contentIndex.rss"), isOn: flag(.contentIndex, "enableRSS"))
        Group {
          TextField(L10n.t("builtins.contentIndex.rssLimit"), value: number(.contentIndex, "rssLimit"), format: .number)
          FormField(hint: L10n.t("builtins.contentIndex.rssFullHtmlHint")) {
            Toggle(L10n.t("builtins.contentIndex.rssFullHtml"), isOn: flag(.contentIndex, "rssFullHtml"))
          }
          FormField(hint: L10n.t("builtins.contentIndex.rssSlugHint")) {
            TextField(L10n.t("builtins.contentIndex.rssSlug"), text: text(.contentIndex, "rssSlug"))
          }
        }
        .disabled(model.builtinValue(.contentIndex, "enableRSS") == .bool(false))
        Toggle(L10n.t("builtins.contentIndex.includeEmptyFiles"), isOn: flag(.contentIndex, "includeEmptyFiles"))
      }
      .disabled(!planned.enabled)
    }
  }

  private func frontmatter(_ plan: BuiltinProcessing.Plan) -> some View {
    SettingsSection(L10n.t("builtins.frontmatter.heading"), symbol: "doc.text") {
      state(plan[.frontmatter])
      origin(.frontmatter)
      Toggle(L10n.t("builtins.frontmatter.enabled"), isOn: enabled(.frontmatter, plan))
        .accessibilityIdentifier("config.frontmatter.enabled")
      Group {
        FormField(hint: L10n.t("builtins.frontmatter.delimitersHint")) {
          TextField(L10n.t("builtins.frontmatter.delimiters"), text: text(.frontmatter, "delimiters"))
        }
        Picker(L10n.t("builtins.frontmatter.language"), selection: text(.frontmatter, "language")) {
          Text(verbatim: "YAML").tag("yaml")
          Text(verbatim: "TOML").tag("toml")
          unknown(.frontmatter, "language", known: ["yaml", "toml"])
        }
      }
      .disabled(!plan[.frontmatter].enabled)
    }
  }

  /// Quartz 5.2's font loading. Where the fonts come from and which they are is set on Styles ▸
  /// Basics (one place per setting, docs/plan-eine-stelle.md); here only whether Quartz loads
  /// them and whether a community theme's fonts count. The section is the page's last, so the
  /// styles hint under it is its way there.
  private func fonts(_ planned: BuiltinProcessing.Planned) -> some View {
    SettingsSection(L10n.t("builtins.fonts.heading"), symbol: "textformat") {
      state(planned)
      origin(.fonts)
      FormField(hint: L10n.t("builtins.fonts.enabledHint")) {
        Toggle(L10n.t("builtins.fonts.enabled"), isOn: Binding(
          get: { planned.enabled },
          set: { model.setBuiltin(.fonts, "enabled", .bool($0)) }))
        .accessibilityIdentifier("config.fonts.enabled")
      }
      Group {
        LabeledContent(L10n.t("builtins.fonts.origin")) {
          // Quartz 5.4.2: an unset origin follows `theme` (local, selfHosted without cdnCaching).
          Text(Self.originText(FontDelivery.builtinOrigin(options: planned.options, theme: model.config?.theme ?? JSONObject(),
                                                          features: model.features)))
        }
        FormField(hint: L10n.t("builtins.fonts.useThemeFontsHint")) {
          Toggle(L10n.t("builtins.fonts.useThemeFonts"), isOn: Binding(
            get: { planned.options["useThemeFonts"] != .bool(false) },
            set: { model.setBuiltin(.fonts, "useThemeFonts", .bool($0)) }))
        }
      }
      .disabled(!planned.enabled)
      // No link of its own: the page's styles hint follows right below (ConfigPage).
    }
  }

  static func originText(_ origin: String) -> String {
    switch origin {
    case "googleFonts": L10n.t("builtins.fonts.originGoogle")
    case "local": L10n.t("builtins.fonts.originLocal")
    case "selfHosted": L10n.t("builtins.fonts.originSelfHosted")
    default: origin
    }
  }

  // MARK: pieces

  /// Whether the build runs it; on writes `enabled: true`, which also wins over an old plugin
  /// entry that is off and over a plugin providing the same (`BuiltinProcessing`).
  private func enabled(_ builtin: Builtin, _ plan: BuiltinProcessing.Plan) -> Binding<Bool> {
    Binding(get: { plan[builtin].enabled }, set: { model.setBuiltin(builtin, "enabled", .bool($0)) })
  }

  /// Why a built-in is off, in one line; nothing while it runs.
  /// The section's settings are one key of the config: inherited or the file's own (`extends`).
  @ViewBuilder private func origin(_ builtin: BuiltinProcessing.Builtin) -> some View {
    if let origin = model.origin([builtin.configKey]) { OriginLine(origin: origin) }
  }

  @ViewBuilder private func state(_ planned: BuiltinProcessing.Planned) -> some View {
    switch planned.note {
    case .disabledInConfiguration?:
      Label(L10n.t("builtins.offInConfiguration"), systemImage: "pause.circle").foregroundStyle(.secondary)
    case .disabledByEntry(let plugin)?:
      Label(L10n.t("builtins.offByEntry", ["plugin": plugin]), systemImage: "pause.circle").foregroundStyle(.secondary)
    case .replacedBy(let plugin)?:
      Label(L10n.t("builtins.replacedBy", ["plugin": plugin]), systemImage: "arrow.triangle.swap").foregroundStyle(.secondary)
    case nil:
      EmptyView()
    }
  }

  /// A value the file has that QuartzHub has no word for stays selectable as it is.
  @ViewBuilder private func unknown(_ builtin: Builtin, _ key: String, known: [String]) -> some View {
    if let value = model.builtinValue(builtin, key)?.stringValue, !known.contains(value) {
      Text(verbatim: value).tag(value)
    }
  }

  private func flag(_ builtin: Builtin, _ key: String) -> Binding<Bool> {
    Binding(get: { model.builtinValue(builtin, key)?.boolValue ?? false },
            set: { model.setBuiltin(builtin, key, .bool($0)) })
  }

  private func text(_ builtin: Builtin, _ key: String) -> Binding<String> {
    Binding(get: { JSRead.string(model.builtinValue(builtin, key)) },
            set: { model.setBuiltin(builtin, key, .string($0)) })
  }

  private func number(_ builtin: Builtin, _ key: String) -> Binding<Double> {
    Binding(get: { model.builtinValue(builtin, key)?.numberValue ?? 0 },
            set: { model.setBuiltin(builtin, key, .number($0.rounded())) })
  }
}
