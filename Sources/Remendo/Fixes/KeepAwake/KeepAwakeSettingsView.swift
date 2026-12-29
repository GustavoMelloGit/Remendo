import SwiftUI

/// Ajustes do "manter acordado", mostrados na janela de ajustes.
struct KeepAwakeSettingsView: View {
    let fix: KeepAwakeFix
    @ObservedObject var controller: KeepAwakeController

    @AppStorage(Settings.Key.keepAwakeBatteryLimit) private var batteryLimit = KeepAwakeRule.defaultBatteryLimit
    @State private var duration = AwakeDuration.oneHour

    var body: some View {
        Group {
            Section {
                switch controller.state {
                case let .active(session):
                    LabeledContent {
                        Button("End session") {
                            fix.endSession()
                        }
                    } label: {
                        Label {
                            Text(session.text)
                        } icon: {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                        }
                    }
                case .idle:
                    startControls
                case let .ended(ending):
                    startControls
                    lastSession(ending)
                case let .refused(refusal):
                    startControls
                    warning(refusal.text)
                }
            } footer: {
                Text("The display can turn off and your Mac can lock as usual. Don't leave it running in a backpack or anywhere without ventilation: it can overheat.")
                    .foregroundStyle(.secondary)
            }

            Section {
                LabeledContent {
                    HStack {
                        Text("\(batteryLimit)%")
                        Stepper("End when the battery reaches", value: $batteryLimit,
                                in: KeepAwakeRule.batteryLimits, step: 5)
                            .labelsHidden()
                    }
                } label: {
                    Caption("End when the battery reaches",
                            detail: "Only counts while the charger is unplugged.")
                }
            }
        }
    }

    @ViewBuilder private var startControls: some View {
        Picker("Duration", selection: $duration) {
            ForEach(AwakeDuration.allCases, id: \.self) { duration in
                Text(duration.text).tag(duration)
            }
        }
        Button("Start session") {
            fix.startSession(duration)
        }
    }

    @ViewBuilder private func lastSession(_ ending: AwakeEnding) -> some View {
        LabeledContent("Last session") {
            VStack(alignment: .trailing, spacing: 2) {
                Text(ending.reason.text)
                // Do crash só se sabe a hora em que foi descoberto, que não diz nada.
                if ending.reason != .crashed {
                    Text(ending.date.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption)
                }
            }
        }
        if ending.restoreFailure != nil {
            warning(String(localized: "Your Mac may still stay awake with the lid closed. Restart it to go back to normal."))
        }
    }

    private func warning(_ text: String) -> some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
        }
    }
}
