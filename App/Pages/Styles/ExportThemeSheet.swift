import AppKit
import QuartzHubCore
import SwiftUI
import UniformTypeIdentifiers

/// „Als Obsidian-Theme exportieren“ (plan-weniger-nachziehen.md, B5): an own theme's folder into a
/// folder, a ZIP or a vault, with what stays on the website. The files go out as they are saved.
struct ExportThemeSheet: View {
  let theme: ThemeModel
  let name: String

  enum Target: Hashable { case folder, zip, vault }

  @Environment(\.dismiss) private var dismiss
  @State private var target = Target.folder
  @State private var vault: String?
  @State private var vaultProblem: String?
  @State private var use = false
  @State private var websiteOnly: [ThemeExport.WebsiteOnly] = []
  @State private var origin: ThemeCopy.Origin?
  @State private var license: String?
  @State private var busy = false
  @State private var error: String?
  @State private var written: String?

  private var styles: StylesModel { theme.styles }
  private var project: String { styles.project.path }
  private var vaultHas: Bool { vault.map { ThemeExport.vaultHas($0, name: name) } ?? false }
  private var canExport: Bool { !busy && (target != .vault || vault != nil) }

  var body: some View {
    VStack(spacing: 0) {
      Form {
        Section {
          Picker(L10n.t("themes.export.targetLabel"), selection: $target) {
            Text(L10n.t("themes.export.targetFolder")).tag(Target.folder)
            Text(L10n.t("themes.export.targetZip")).tag(Target.zip)
            Text(L10n.t("themes.export.targetVault")).tag(Target.vault)
          }
          .pickerStyle(.radioGroup)
          .accessibilityIdentifier("themes.export.target")
          switch target {
          case .folder: Note(L10n.t("themes.export.folderNote", ["name": name]))
          case .zip: Note(L10n.t("themes.export.zipNote"))
          case .vault: vaultRows
          }
        } header: {
          Text(L10n.t("themes.export.sheetTitle", ["name": name])).font(.title3.weight(.semibold))
        }
        if let written {
          Section {
            Label(L10n.t("themes.export.done", ["path": written]), systemImage: "checkmark.circle")
              .textSelection(.enabled)
            Button(L10n.t("themes.export.showInFinder")) {
              ExternalOpen.reveal([URL(fileURLWithPath: written)]) // path boundary: handed to the Finder
            }
          }
        }
        if let origin {
          Section {
            if let license {
              Note(L10n.t("themes.export.licenseCopy", ["name": origin.original, "license": license]))
            } else {
              Callout(.warning, L10n.t("themes.own.copyNoLicense"))
            }
          }
        }
        Section(L10n.t("themes.export.websiteOnlyTitle")) {
          ForEach(Array(websiteOnly.enumerated()), id: \.offset) { _, item in
            Label(Self.text(item), systemImage: "globe").labelStyle(.titleAndIcon)
          }
          Label(L10n.t("themes.export.websiteOnlyLayout"), systemImage: "globe")
          if styles.dirty { Callout(.info, L10n.t("themes.export.unsaved")) }
        }
        if let error {
          Section { Callout(.error, error) }
        }
      }
      .formStyle(.grouped)
      .disabled(busy)
      .onChange(of: vault) { written = nil }
      HStack {
        if busy { ProgressView().controlSize(.small) }
        Spacer()
        if written == nil {
          Button(L10n.t("common.cancel"), role: .cancel) { dismiss() }
            .keyboardShortcut(.cancelAction)
          Button(L10n.t("themes.export.export")) { Task { await export() } }
            .keyboardShortcut(.defaultAction)
            .disabled(!canExport)
            .accessibilityIdentifier("themes.export.export")
        } else {
          Button(L10n.t("common.done")) { dismiss() }
            .keyboardShortcut(.defaultAction)
        }
      }
      .padding()
    }
    .frame(width: 540)
    .frame(minHeight: 360, idealHeight: 600)
    .interactiveDismissDisabled(busy)
    .task {
      let project = project, name = name
      // Style Settings and snippets belong to the entry: they are the site's only for the theme it loads.
      let config = theme.ownOnDisk == name ? (styles.configOnDisk ?? QuartzConfig()) : QuartzConfig()
      let read = await Task.detached {
        (ThemeExport.websiteOnly(project: project, config: config, name: name),
         (try? ThemeAuthoring.readCss(project: project, name: name)).flatMap(ThemeCopy.origin),
         ThemeAuthoring.licenseTitle(project: project, name: name))
      }.value
      websiteOnly = read.0
      origin = read.1
      license = read.2
    }
    .onChange(of: target) { error = nil; written = nil }
  }

  @ViewBuilder private var vaultRows: some View {
    LabeledContent(L10n.t("themes.export.vaultLabel")) {
      HStack {
        Text(vault.map(NodePath.basename) ?? L10n.t("themes.export.vaultNone"))
          .foregroundStyle(vault == nil ? .secondary : .primary)
          .help(vault ?? "")
        Button(L10n.t("themes.export.chooseVault"), action: chooseVault)
          .accessibilityIdentifier("themes.export.chooseVault")
      }
    }
    if let vaultProblem { FieldProblem(vaultProblem) }
    // After the export the folder is the one just written: no warning about it.
    if vaultHas, written == nil { Callout(.info, L10n.t("themes.export.vaultHas", ["name": name])) }
    Toggle(L10n.t("themes.export.useInVault"), isOn: $use)
      .disabled(vault == nil)
      .accessibilityIdentifier("themes.export.use")
    Note(L10n.t("themes.export.useInVaultNote"))
  }

  private func chooseVault() {
    guard let path = FilePick.one(extensions: [], message: L10n.t("themes.export.chooseVaultMessage"), folders: true) else { return }
    if ThemeExport.isVault(path) {
      vault = path
      vaultProblem = nil
    } else {
      vaultProblem = L10n.t("themes.export.notAVault", ["name": NodePath.basename(path)])
    }
  }

  private func export() async {
    error = nil
    let project = project, name = name
    let job: @Sendable () throws -> String
    switch target {
    case .folder:
      let panel = NSOpenPanel()
      panel.canChooseFiles = false
      panel.canChooseDirectories = true
      panel.canCreateDirectories = true
      panel.prompt = L10n.t("themes.export.export")
      panel.message = L10n.t("themes.export.chooseFolderMessage", ["name": name])
      guard panel.runModal() == .OK, let url = panel.url else { return }
      let parent = Posix.path(url)
      var replace = false
      if ThemeExport.folderExists(parent: parent, name: name) {
        let (question, detail) = Confirm.split(L10n.t("themes.export.confirmReplace", ["name": name]))
        guard await Confirm.ask(question, detail: detail, confirm: L10n.t("themes.export.confirmReplaceAction"),
                                window: nil) // a sheet on the window would wait behind this one

        else { return }
        replace = true
      }
      let replacing = replace
      job = { try ThemeExport.toFolder(project: project, name: name, parent: parent, replace: replacing) }
    case .zip:
      let panel = NSSavePanel()
      panel.nameFieldStringValue = "\(name).zip"
      if let type = UTType(filenameExtension: "zip") { panel.allowedContentTypes = [type] }
      guard panel.runModal() == .OK, let url = panel.url else { return }
      let file = Posix.path(url)
      job = { try ThemeExport.zip(project: project, name: name, to: file); return file }
    case .vault:
      guard let vault else { return }
      let replace = vaultHas, use = use
      job = { try ThemeExport.toVault(project: project, name: name, vault: vault, replace: replace, use: use) }
    }
    busy = true
    defer { busy = false }
    do {
      let path = try await Task.detached(operation: job).value
      written = path
      Announce.post(L10n.t("themes.export.done", ["path": path]))
    } catch let failure as ThemeExport.Failure {
      error = Self.text(failure)
    } catch {
      self.error = L10n.t("themes.export.failed", ["reason": String(describing: error)])
    }
  }

  static func text(_ failure: ThemeExport.Failure) -> String {
    switch failure {
    case .notAVault(let path): L10n.t("themes.export.notAVault", ["name": NodePath.basename(path)])
    case .appearanceUnreadable: L10n.t("themes.export.appearanceUnreadable")
    case .missing(let path), .exists(let path), .notAFolder(let path): L10n.t("themes.export.failed", ["reason": path])
    }
  }

  static func text(_ item: ThemeExport.WebsiteOnly) -> String {
    switch item {
    case .variables(let count): L10n.t("themes.export.websiteOnlyVariables", count: count)
    case .customCss: L10n.t("themes.export.websiteOnlyCustomCss")
    case .stylesheets(let count): L10n.t("themes.export.websiteOnlyStylesheets", count: count)
    case .styleSettings(let count): L10n.t("themes.export.websiteOnlyStyleSettings", count: count)
    case .snippets(let names): L10n.t("themes.export.websiteOnlySnippets", ["names": names.joined(separator: ", ")])
    case .fonts(let names): L10n.t("themes.export.websiteOnlyFonts", ["names": names.joined(separator: ", ")])
    }
  }
}
