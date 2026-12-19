import QuartzHubCore
import SwiftUI

/// What `CodeBlockColors` finds in the project, and adding the colours: for Updates, where the
/// plugin's new engine arrives, and Styles ▸ Variables, where the colours are afterwards.
@MainActor @Observable
final class CodeColorsModel {
  private(set) var missing = false
  private(set) var adding = false
  private(set) var added = false
  private(set) var failure: String?

  var visible: Bool { missing || added || failure != nil }

  /// From disk, like the build: a draft of the page says nothing about it. A project that cannot be
  /// read gets no offer, and nothing here says that its colours are fine.
  func find(_ project: String) async {
    let environment = await AppServices.current()
    guard let config = try? await ConfigFile.read(project: project, runtime: environment.runtime) else { missing = false; return }
    missing = await Task.detached { CodeBlockColors.find(project: project, config: config) }.value == .missing
  }

  func add(_ project: String) async {
    guard !adding else { return }
    adding = true
    (failure, added) = (nil, false)
    let environment = await AppServices.current()
    do {
      added = try await CodeBlockColors.add(project: project, runtime: environment.runtime,
                                            snapshot: SnapshotStore.live(environment: environment).take)
      if added { Announce.post(L10n.t("codeColors.done")) }
    } catch {
      failure = StylesModel.message(error)
      Announce.post(failure!)
    }
    await find(project)
    adding = false
  }
}

struct CodeColorsNotice: View {
  let colors: CodeColorsModel
  let project: String
  /// Why the button waits (an unsaved draft of the page); nil: it does not.
  var blocked: String?
  var busy = false
  /// Where the colours go is said only away from there.
  var onVariables = false
  var afterwards: () async -> Void = {}

  var body: some View {
    if let failure = colors.failure { Callout(.error, failure) }
    if colors.missing {
      Callout(.warning) {
        Text(L10n.t("codeColors.notice"))
        HStack(alignment: .firstTextBaseline) {
          Button(colors.adding ? L10n.t("codeColors.running") : L10n.t("codeColors.action")) {
            Task {
              await colors.add(project)
              await afterwards()
            }
          }
          .disabled(colors.adding || busy || blocked != nil)
          .accessibilityIdentifier("codeColors.add")
          Text(blocked ?? (onVariables ? L10n.t("codeColors.snapshotHint") : L10n.t("codeColors.hint"))).foregroundStyle(.secondary)
        }
      }
    } else if colors.added {
      Callout(.info, L10n.t("codeColors.done"))
    }
  }
}
