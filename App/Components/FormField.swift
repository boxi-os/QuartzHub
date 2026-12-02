import QuartzHubCore
import SwiftUI

/// A control with its hint underneath, QuartzControl's `Field` (`src/components/ui.tsx`) inside a
/// grouped `Form`: the label stays the control's own, the hint is secondary text below it.
struct FormField<Content: View>: View {
  let hint: String?
  /// Where the value comes from when the config `extends` another (nil: say nothing).
  let origin: FieldOrigin?
  @ViewBuilder var content: () -> Content

  init(hint: String? = nil, origin: FieldOrigin? = nil, @ViewBuilder content: @escaping () -> Content) {
    self.hint = hint
    self.origin = origin
    self.content = content
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      content()
      if let hint {
        Text(hint)
          .font(.caption)
          .foregroundStyle(.secondary)
          .fixedSize(horizontal: false, vertical: true)
      }
      if let origin { OriginLine(origin: origin) }
    }
  }
}

/// A value's origin in a config with `extends` (`ConfigLayers.origin`): inherited from a base, or the
/// file's own with a way back to the inherited one.
enum FieldOrigin {
  case inherited
  case own(reset: () -> Void)
}

struct OriginLine: View {
  let origin: FieldOrigin

  var body: some View {
    HStack(spacing: 6) {
      switch origin {
      case .inherited:
        Label(L10n.t("config.extends.fieldInherited"), systemImage: "square.3.layers.3d.down.right")
          .foregroundStyle(.secondary)
      case .own(let reset):
        Label(L10n.t("config.extends.fieldOwn"), systemImage: "pencil")
          .foregroundStyle(.secondary)
        Button(L10n.t("config.extends.fieldReset"), action: reset)
          .buttonStyle(.link)
          .help(L10n.t("config.extends.fieldResetHelp"))
      }
    }
    .font(.caption)
    .labelStyle(.titleAndIcon)
  }
}

/// A folder chosen with the open panel: the path (or the placeholder), and "Auswählen".
struct FolderField: View {
  let label: String
  let placeholder: String?
  @Binding var path: String
  let start: String?

  var body: some View {
    LabeledContent(label) {
      HStack {
        Text(path.isEmpty ? (placeholder ?? "") : path)
          .foregroundStyle(path.isEmpty ? .tertiary : .primary)
          .lineLimit(1)
          .truncationMode(.middle)
          .help(path)
        Button(L10n.t("common.select")) {
          if let folder = ProjectsModel.pickFolder(start: path.isEmpty ? start : path) { path = folder }
        }
      }
    }
  }
}
