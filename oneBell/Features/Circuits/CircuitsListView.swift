import SwiftData
import SwiftUI

struct CircuitsListView: View {
    @Query(sort: [SortDescriptor(\Circuit.name)]) private var circuits: [Circuit]

    var body: some View {
        NavigationStack {
            Group {
                if circuits.isEmpty {
                    ContentUnavailableView(
                        "No circuits",
                        systemImage: "list.bullet",
                        description: Text("Circuits you build will show up here. The sample is added the first time the app opens.")
                    )
                } else {
                    List(circuits) { circuit in
                        NavigationLink {
                            CircuitDetailView(circuit: circuit)
                        } label: {
                            CircuitRow(circuit: circuit)
                        }
                    }
                }
            }
            .navigationTitle("Circuits")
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
            Text("\(circuit.rounds) rounds · \(circuit.orderedSteps.count) exercises · \(DurationFormat.clock(circuit.restBetweenRounds)) rest")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}
