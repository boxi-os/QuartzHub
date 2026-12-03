import QuartzHubCore
import SwiftUI

/// „Auf eigenes Theme umstellen“ (plan-weniger-nachziehen.md, B6): what the move does to this
/// project, before it does it. The plan is the core's (`ThemeMigration.plan`), read once more when the
/// sheet opens, so it says what the files say now.
struct MigrateThemeSheet: View {
  let theme: ThemeModel

  @Environment(\.dismiss) private var dismiss
  @State private var plan: ThemeMigration.Plan?
  @State private var busy = false
  @State private var error: String?

  private var styles: StylesModel { theme.styles }

  var body: some View {
    VStack(spacing: 0) {
      Form {
        Section {
          Note(L10n.t("themes.migrate.intro", ["name": ThemeAuthoring.basisName]))
        } header: {
          Text(L10n.t("themes.migrate.sheetTitle")).font(.title3.weight(.semibold))
        }
        if let plan { steps(plan) } else { Section { ProgressView().controlSize(.small) } }
        if styles.dirty {
          Section { Callout(.info, L10n.t("styles.migrate.saveFirst")) }
        }
        if let error {
          Section { Callout(.error, error) }
        }
      }
      .formStyle(.grouped)
      .fittingForm()
      .disabled(busy)
      HStack {
        if busy { ProgressView().controlSize(.small) }
        Spacer()
        Button(L10n.t("common.cancel"), role: .cancel) { dismiss() }
          .keyboardShortcut(.cancelAction)
          .disabled(busy)
        Button(L10n.t("themes.migrate.confirm")) { Task { await migrate() } }
          .keyboardShortcut(.defaultAction)
          .disabled(busy || plan == nil || styles.dirty)
          .accessibilityIdentifier("themes.migrate.confirm")
      }
      .padding()
    }
    .frame(width: 540)
    .interactiveDismissDisabled(busy)
    .task {
      let path = styles.project.path
      guard let saved = styles.configOnDisk else { return }
      plan = await Task.detached { try? ThemeMigration.plan(project: path, config: saved) }.value
    }
  }

  @ViewBuilder private func steps(_ plan: ThemeMigration.Plan) -> some View {
    let shortened = plan.sheets.compactMap { if case .shortened(let file) = $0 { file } else { nil } }
    let changed = plan.sheets.compactMap { if case .changed(let file) = $0 { file } else { nil } }
    Section {
      Label(plan.themeExists ? L10n.t("themes.migrate.themeExists", ["name": plan.theme])
              : L10n.t("themes.migrate.themeNew", ["name": plan.theme]), systemImage: "paintpalette")
      if !plan.variables.isEmpty {
        Label(L10n.t("themes.migrate.variables", count: plan.variables.count), systemImage: "slider.horizontal.3")
      }
      if !plan.carried.isEmpty {
        Label(L10n.t("themes.migrate.carried", count: plan.carried.count), systemImage: "slider.horizontal.3")
      }
      if !plan.dropped.isEmpty {
        Label(L10n.t("themes.migrate.dropped", count: plan.dropped.count), systemImage: "minus.circle")
      }
      if !shortened.isEmpty {
        Label(L10n.t("themes.migrate.shortened", ["names": shortened.joined(separator: ", ")]), systemImage: "scissors")
      }
      if let replaces = plan.replaces {
        Label(L10n.t("themes.migrate.replaces", ["name": replaces]), systemImage: "arrow.triangle.2.circlepath")
      }
    }
    if !changed.isEmpty || !plan.quartzNames.isEmpty || !plan.outside.isEmpty {
      Section {
        if !changed.isEmpty {
          Callout(.warning, L10n.t("themes.migrate.changed", ["names": changed.joined(separator: ", ")], count: changed.count))
        }
        if !plan.quartzNames.isEmpty {
          Callout(.info, L10n.t("themes.migrate.quartzNames", ["names": plan.quartzNames.map { "--\($0)" }.joined(separator: ", ")],
                                count: plan.quartzNames.count))
        }
        if !plan.outside.isEmpty {
          Callout(.info, L10n.t("themes.migrate.outside", ["names": plan.outside.map { "--\($0)" }.joined(separator: ", ")],
                                count: plan.outside.count))
        }
      }
    }
  }

  private func migrate() async {
    busy = true
    error = nil
    defer { busy = false }
    do {
      try await theme.migrate()
      dismiss()
    } catch {
      self.error = StylesModel.message(error)
    }
  }
}
