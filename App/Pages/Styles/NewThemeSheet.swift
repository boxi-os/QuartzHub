import QuartzHubCore
import SwiftUI

/// „Neues Theme“ (plan-weniger-nachziehen.md, B4): a folder under `themes/` with the draft's colors
/// and fonts, starting from QuartzHub Basis or empty, made the site's theme in the draft.
struct NewThemeSheet: View {
  let theme: ThemeModel
  /// The new theme's name, for the list to select it.
  let created: (String) -> Void

  @Environment(\.dismiss) private var dismiss
  @State private var name = ""
  @State private var start = ThemeAuthoring.Start.basis
  @State private var busy = false
  @State private var error: String?

  /// Typed spaces at either end are dropped rather than refused.
  private var trimmed: String { StylesModel.trim(name) }

  private var problem: String? {
    guard !trimmed.isEmpty else { return nil }
    if let problem = ThemeAuthoring.check(name: trimmed) { return Self.text(problem) }
    if theme.ownThemes.contains(where: { Array($0.utf8) == Array(trimmed.utf8) }) { return L10n.t("themes.own.problem.exists") }
    return nil
  }

  private var canCreate: Bool { !busy && !trimmed.isEmpty && problem == nil }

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
          Text(L10n.t("themes.own.sheetTitle")).font(.title3.weight(.semibold))
        }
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
        if let error {
          Section { Callout(.error, error) }
        }
      }
      .formStyle(.grouped)
      .disabled(busy)
      HStack {
        if busy { ProgressView().controlSize(.small) }
        Spacer()
        Button(L10n.t("common.cancel"), role: .cancel) { dismiss() }
          .keyboardShortcut(.cancelAction)
          .disabled(busy)
        Button(L10n.t("themes.own.create"), action: create)
          .keyboardShortcut(.defaultAction)
          .disabled(!canCreate)
          .accessibilityIdentifier("themes.own.create")
      }
      .padding()
    }
    .frame(width: 520)
    .frame(minHeight: 280, idealHeight: 300)
    .interactiveDismissDisabled(busy)
    .onAppear {
      // QuartzHub Basis under its own name, while the project has no folder of that name.
      if name.isEmpty, !theme.ownThemes.contains(ThemeAuthoring.basisName) { name = ThemeAuthoring.basisName }
    }
  }

  private func create() {
    guard canCreate else { return }
    let name = trimmed
    busy = true
    error = nil
    Task {
      defer { busy = false }
      do {
        try await theme.createOwn(name: name, start: start)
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
