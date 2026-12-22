import QuartzHubCore
import SwiftUI

/// What `CodeBlockColors` finds in the project, and repairing it: for Updates, where the plugin's new
/// highlighter arrives, and Styles ▸ Eigenes CSS, where the correction stands.
@MainActor @Observable
final class CodeColorsModel {
  private(set) var outdated = false
  private(set) var repairing = false
  private(set) var repaired = false
  private(set) var failure: String?

  var visible: Bool { outdated || repaired || failure != nil }

  /// From disk, like the build: a draft of the page says nothing about it. A project that cannot be
  /// read gets no offer, and nothing here says that its colours are fine.
  func find(_ project: String) async {
    let environment = await AppServices.current()
    guard let config = try? await ConfigFile.read(project: project, runtime: environment.runtime) else { outdated = false; return }
    outdated = await Task.detached { CodeBlockColors.find(project: project, config: config) }.value == .outdated
  }

  func repair(_ project: String) async {
    guard !repairing else { return }
    repairing = true
    (failure, repaired) = (nil, false)
    let environment = await AppServices.current()
    do {
      repaired = try await CodeBlockColors.repair(project: project, runtime: environment.runtime,
                                                  snapshot: SnapshotStore.live(environment: environment).take)
      if repaired { Announce.post(L10n.t("codeColors.done")) }
    } catch {
      failure = StylesModel.message(error)
      Announce.post(failure!)
    }
    await find(project)
    repairing = false
  }
}

struct CodeColorsNotice: View {
  let colors: CodeColorsModel
  let project: String
  /// Why the button waits (an unsaved draft of the page); nil: it does not.
  var blocked: String?
  var busy = false
  /// Where the correction stands is said only away from there.
  var onStylesheets = false
  var afterwards: () async -> Void = {}

  var body: some View {
    if let failure = colors.failure { Callout(.error, failure) }
    if colors.outdated {
      Callout(.warning) {
        Text(L10n.t("codeColors.notice"))
        HStack(alignment: .firstTextBaseline) {
          Button(colors.repairing ? L10n.t("codeColors.running") : L10n.t("codeColors.action")) {
            Task {
              await colors.repair(project)
              await afterwards()
            }
          }
          .disabled(colors.repairing || busy || blocked != nil)
          .accessibilityIdentifier("codeColors.repair")
          Text(blocked ?? (onStylesheets ? L10n.t("codeColors.snapshotHint") : L10n.t("codeColors.hint"))).foregroundStyle(.secondary)
        }
      }
    } else if colors.repaired {
      Callout(.info, L10n.t("codeColors.done"))
    }
  }
}
