import SwiftUI

struct HealthSettingsView: View {
    @Environment(\.dependencies) private var dependencies
    @Environment(\.dismiss) private var dismiss
    @State private var saveToHealth = HealthSavingPreference.standard.isEnabled
    @State private var statusNote: String?

    var body: some View {
        List {
            Section {
                Toggle("Save workouts to Apple Health", isOn: $saveToHealth)
                    .tint(Color.oneBellPrimary)
                    .foregroundStyle(Color.oneBellNavy)
                Text("Uses a 6 MET estimate and your latest body mass, or 80 kg if Health has none. A Watch can replace the estimate later.")
                    .font(.subheadline)
                    .foregroundStyle(Color.oneBellSlate)
                if let statusNote {
                    Text(statusNote)
                        .font(.subheadline)
                        .foregroundStyle(Color.oneBellSlate)
                }
            }
            .listRowBackground(Color.oneBellWhite)
        }
        .oneBellList()
        .oneBellScreen()
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
            }
        }
        .onChange(of: saveToHealth) { _, enabled in
            HealthSavingPreference.standard.isEnabled = enabled
            guard enabled else {
                statusNote = nil
                return
            }
            Task {
                let state = await dependencies.health.requestAuthorization()
                if state == .denied {
                    statusNote = "Apple Health access is off in Settings."
                } else if state == .unavailable {
                    statusNote = "Apple Health isn't available on this device."
                } else {
                    statusNote = nil
                }
            }
        }
    }
}
