import QuartzHubCore
import SwiftUI

/// Said on Konfiguration and Plugins when `quartz.config.yaml` extends another config: the page shows
/// the merged configuration and a save writes only the changes (`ConfigLayers`). With a base from the
/// web QuartzHub only shows it (decisions/quartz-fragen.md, A3).
struct ExtendsHint: View {
  let layers: ConfigLayers
  let project: String

  var body: some View {
    if let url = layers.remoteFiles.first {
      Callout(.warning, L10n.t("config.extends.remote", ["url": url]))
        .accessibilityIdentifier("config.extendsHint")
    } else {
      Callout(.info, L10n.t("config.extends.hint", ["bases": layers.baseNames(project: project).joined(separator: ", ")]))
        .accessibilityIdentifier("config.extendsHint")
    }
  }
}
