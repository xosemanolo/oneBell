import SwiftData
import SwiftUI

struct CircuitDetailView: View {
    let circuit: Circuit
    var onWorkoutFinished: (Bool) -> Void = { _ in }
    var onDuplicated: (UUID) -> Void = { _ in }
    var onDeleted: () -> Void = {}

    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL
    @State private var editing = false
    @State private var confirmingDelete = false
    @State private var actionError: String?

    private var canStart: Bool { !circuit.orderedSteps.isEmpty }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    LabeledContent("Rounds", value: "\(circuit.rounds)")
                    LabeledContent(
                        "Rest between rounds",
                        value: DurationFormat.countdown(TimeInterval(circuit.restBetweenRounds))
                    )
                }
                exercises
                if !circuit.notes.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Notes")
                            .font(.headline)
                        Text(circuit.notes)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle(circuit.name)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Menu {
                    Button("Duplicate") { duplicate() }
                    Button("Delete", role: .destructive) { confirmingDelete = true }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel("More")
                Button("Edit") { editing = true }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            NavigationLink {
                WorkoutPlayerView(circuit: circuit, onFinished: onWorkoutFinished)
            } label: {
                Text("Start workout")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(!canStart)
            .padding()
            .background(.bar)
        }
        .sheet(isPresented: $editing) {
            NavigationStack {
                CircuitEditorView(draft: CircuitDraft(circuit: circuit))
            }
        }
        .alert("Delete this circuit?", isPresented: $confirmingDelete) {
            Button("Delete", role: .destructive) { deleteCircuit() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Workouts you already logged stay in History.")
        }
        .alert("Couldn't update the circuit", isPresented: Binding(
            get: { actionError != nil },
            set: { if !$0 { actionError = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(actionError ?? "")
        }
    }

    private var exercises: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Exercises")
                .font(.headline)
            if circuit.orderedSteps.isEmpty {
                Text("No exercises yet. Edit the circuit to add some.")
                    .foregroundStyle(.secondary)
            }
            ForEach(circuit.orderedSteps) { step in
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text("\(step.sortOrder + 1)")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                        .frame(minWidth: 24, alignment: .leading)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(step.exercise?.name ?? "Removed exercise")
                            .font(.body)
                        Text(step.exercise?.movementType.title ?? "")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        if let notes = step.exercise?.notes, !notes.isEmpty {
                            Text(notes)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        if let url = ReferenceLink.url(from: step.exercise?.referenceVideoURL) {
                            Button("Watch form") { openURL(url) }
                                .font(.subheadline.weight(.semibold))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Text(step.repsLabel)
                        .font(.body.monospacedDigit().weight(.semibold))
                }
                .padding(.vertical, 4)
            }
        }
    }

    private func duplicate() {
        do {
            let copy = try SwiftDataCircuitStore(context: modelContext).duplicate(circuit)
            onDuplicated(copy.uuid)
        } catch {
            actionError = error.localizedDescription
        }
    }

    private func deleteCircuit() {
        do {
            try SwiftDataCircuitStore(context: modelContext).delete(circuit)
            onDeleted()
        } catch {
            actionError = error.localizedDescription
        }
    }
}

#Preview("Circuit") {
    CircuitDetailPreview()
        .modelContainer(PreviewStore.container)
}

@MainActor
private struct CircuitDetailPreview: View {
    @Query(sort: [SortDescriptor(\Circuit.name)]) private var circuits: [Circuit]

    var body: some View {
        NavigationStack {
            if let circuit = circuits.first {
                CircuitDetailView(circuit: circuit)
            } else {
                ProgressView()
            }
        }
    }
}
