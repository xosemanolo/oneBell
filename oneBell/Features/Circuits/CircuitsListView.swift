import SwiftData
import SwiftUI

struct CircuitsListView: View {
    var onWorkoutSaved: () -> Void = {}

    @Query(sort: [SortDescriptor(\Circuit.name)]) private var circuits: [Circuit]
    @State private var path = NavigationPath()
    @State private var creating = false

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if circuits.isEmpty {
                    ContentUnavailableView(
                        "No circuits",
                        systemImage: "list.bullet",
                        description: Text("Circuits you build will show up here. The sample is added the first time the app opens.")
                    )
                } else {
                    List(circuits) { circuit in
                        NavigationLink(value: circuit.uuid) {
                            CircuitRow(circuit: circuit)
                        }
                    }
                }
            }
            .navigationTitle("Circuits")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        creating = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("New circuit")
                }
            }
            .navigationDestination(for: UUID.self) { id in
                if let circuit = circuits.first(where: { $0.uuid == id }) {
                    CircuitDetailView(circuit: circuit) { saved in
                        path = NavigationPath()
                        if saved {
                            onWorkoutSaved()
                        }
                    } onDuplicated: { copyID in
                        path.append(copyID)
                    } onDeleted: {
                        path = NavigationPath()
                    }
                }
            }
            .sheet(isPresented: $creating) {
                NavigationStack {
                    CircuitEditorView(draft: CircuitDraft.newCircuit()) { id in
                        creating = false
                        path.append(id)
                    }
                }
            }
        }
    }
}

private struct CircuitRow: View {
    let circuit: Circuit

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Text(circuit.name)
                    .font(.headline)
                if circuit.isSeeded {
                    Text("Sample")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.quaternary, in: Capsule())
                }
            }
            Text("\(circuit.rounds) rounds · \(circuit.orderedSteps.count) exercises · \(DurationFormat.countdown(TimeInterval(circuit.restBetweenRounds))) rest")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}
