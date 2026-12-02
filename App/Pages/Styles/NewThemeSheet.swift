import QuartzHubCore
import SwiftUI

/// „Neues Theme“ (plan-weniger-nachziehen.md, B4): a folder under `themes/` with the draft's colors
/// and fonts, starting from QuartzHub Basis or empty, made the site's theme in the draft. With
/// `copyOf`, a theme of the list copied instead (B4d), with the license GitHub names for it.
struct NewThemeSheet: View {
  let theme: ThemeModel
  var copyOf: ThemeCatalog.Theme?
  /// The new theme's name, for the list to select it.
  let created: (String) -> Void

  @Environment(\.dismiss) private var dismiss
  @State private var name = ""
  @State private var start = ThemeAuthoring.Start.basis
  @State private var busy = false
  @State private var error: String?
  /// nil while GitHub is asked.
  @State private var license: ThemeCopy.License?

  /// Typed spaces at either end are dropped rather than refused.
  private var trimmed: String { StylesModel.trim(name) }

  private var problem: String? {
    guard !trimmed.isEmpty else { return nil }
    if let problem = ThemeAuthoring.check(name: trimmed) { return Self.text(problem) }
    if theme.ownThemes.contains(where: { Array($0.utf8) == Array(trimmed.utf8) }) { return L10n.t("themes.own.problem.exists") }
    return nil
  }

  private var canCreate: Bool { !busy && !trimmed.isEmpty && problem == nil && (copyOf == nil || license != nil) }

  var body: some View {
    VStack(spacing: 0) {
      Form {
        Section {
          FormField(hint: L10n.t("themes.own.nameNote")) {
            TextField(L10n.t("themes.own.nameLabel"), text: $name)
              .accessibilityIdentifier("themes.own.name")
          }
          if let problem { FieldProblem(problem) }
        } header: {
          Text(copyOf.map { L10n.t("themes.copy.sheetTitle", ["name": $0.name]) } ?? L10n.t("themes.own.sheetTitle"))
            .font(.title3.weight(.semibold))
        }
        if let copyOf {
          copySection(copyOf)
        } else {
          startSection
        }
        if let error {
          Section { Callout(.error, error) }
        }
      }
      .formStyle(.grouped)
      .disabled(busy)
      buttons
    }
    .frame(width: 520)
    .frame(minHeight: 280, idealHeight: copyOf == nil ? 300 : 360)
    .interactiveDismissDisabled(busy)
    .onAppear {
      guard name.isEmpty else { return }
      if let copyOf {
        name = L10n.t("themes.copy.defaultName", ["name": copyOf.name])
      } else if !theme.ownThemes.contains(ThemeAuthoring.basisName) {
        // QuartzHub Basis under its own name, while the project has no folder of that name.
        name = ThemeAuthoring.basisName
      }
    }
    .task(id: copyOf?.repo) {
      guard let repo = copyOf?.repo else { return }
      license = await ThemeCopy.license(repo: repo)
    }
  }

  private func copySection(_ item: ThemeCatalog.Theme) -> some View {
    Section {
      LabeledContent(L10n.t("themes.copy.sourceLabel")) {
        Text(item.repo).font(.callout.monospaced()).textSelection(.enabled)
      }
      LabeledContent(L10n.t("themes.own.licenseLabel")) {
        switch license {
        case nil:
          HStack(spacing: Spacing.xs) { ProgressView().controlSize(.small); Text(L10n.t("themes.copy.licenseChecking")) }
        case .found(_, let licenseName, _):
          Text(licenseName)
        case .some(.none):
          Text(L10n.t("themes.own.licenseNone"))
        case .unknown:
          Text(verbatim: "—")
        }
      }
      switch license {
      case .found(let spdx, let licenseName, _):
        if spdx == nil { Callout(.warning, L10n.t("themes.copy.licenseOther")) } else { Note(L10n.t("themes.copy.licenseFound", ["license": licenseName])) }
      case .some(.none):
        Callout(.warning, L10n.t("themes.copy.licenseNone"))
      case .unknown(let reason):
        Callout(.warning, L10n.t("themes.copy.licenseUnknown", ["reason": reason]))
      case nil:
        EmptyView()
      }
    } footer: {
      Note(L10n.t("themes.copy.note"))
    }
  }

  private var startSection: some View {
        Section {
          Picker(L10n.t("themes.own.startLabel"), selection: $start) {
            Text(L10n.t("themes.own.startBasis")).tag(ThemeAuthoring.Start.basis)
            Text(L10n.t("themes.own.startEmpty")).tag(ThemeAuthoring.Start.empty)
          }
          .pickerStyle(.radioGroup)
          .accessibilityIdentifier("themes.own.start")
          Note(start == .basis ? L10n.t("themes.own.startBasisNote") : L10n.t("themes.own.startEmptyNote"))
        } footer: {
          Note(L10n.t("themes.own.createNote"))
        }
  }

  private var buttons: some View {
      HStack {
        if busy { ProgressView().controlSize(.small) }
        Spacer()
        Button(L10n.t("common.cancel"), role: .cancel) { dismiss() }
          .keyboardShortcut(.cancelAction)
          .disabled(busy)
        Button(copyOf == nil ? L10n.t("themes.own.create") : L10n.t("themes.copy.create"), action: create)
          .keyboardShortcut(.defaultAction)
          .disabled(!canCreate)
          .accessibilityIdentifier("themes.own.create")
      }
      .padding()
  }

  private func create() {
    guard canCreate else { return }
    let name = trimmed
    busy = true
    error = nil
    Task {
      defer { busy = false }
      do {
        if let copyOf, let license {
          try await theme.copyOwn(name: name, from: copyOf, license: license)
        } else {
          try await theme.createOwn(name: name, start: start)
        }
        created(name)
        dismiss()
      } catch let failure as ThemeAuthoring.CreateError {
        error = switch failure {
        case .name(let problem): Self.text(problem)
        case .exists: L10n.t("themes.own.problem.exists")
        }
      } catch {
        self.error = StylesModel.message(error)
      }
    }
  }

  static func text(_ problem: ThemeAuthoring.NameProblem) -> String {
    switch problem {
    case .empty: L10n.t("themes.own.problem.empty")
    case .separator: L10n.t("themes.own.problem.separator")
    case .leadingDot: L10n.t("themes.own.problem.leadingDot")
    case .surroundingSpace: L10n.t("themes.own.problem.surroundingSpace")
    case .control: L10n.t("themes.own.problem.control")
    case .tooLong: L10n.t("themes.own.problem.tooLong")
    }
  }
}
