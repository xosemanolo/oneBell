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
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 16) {
                    QuantityStepper(
                        title: "Rounds",
                        value: roundsBinding,
                        range: CircuitLimits.rounds,
                        displayed: { "\($0)" },
                        spoken: DurationFormat.roundsAccessibility
                    )
                    QuantityStepper(
                        title: "Rest between rounds",
                        value: restBinding,
                        range: CircuitLimits.restSeconds,
                        step: CircuitLimits.restStep,
                        displayed: { DurationFormat.countdown(TimeInterval($0)) },
                        spoken: DurationFormat.restAccessibility
                    )
                }
                .oneBellCard()
                .oneBellAppear(index: 0)
                exercises
                if !circuit.notes.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Notes")
                            .font(OneBellFont.section)
                            .foregroundStyle(Color.oneBellNavy)
                        Text(circuit.notes)
                            .foregroundStyle(Color.oneBellNavy)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .oneBellCard()
                    .oneBellAppear(index: 2)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .oneBellScreen()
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
            }
            .buttonStyle(OneBellPrimaryButtonStyle())
            .disabled(!canStart)
            .padding()
            .background(Color.oneBellOffWhite)
        }
        .sheet(isPresented: $editing) {
            NavigationStack {
                CircuitEditorView(draft: CircuitDraft(circuit: circuit))
            }
        }
        .overlay {
            if confirmingDelete {
                OneBellWarningDialog(
                    title: "Delete this circuit?",
                    message: "Workouts you already logged stay in History.",
                    confirmTitle: "Delete",
                    onConfirm: {
                        confirmingDelete = false
                        deleteCircuit()
                    },
                    onCancel: { confirmingDelete = false }
                )
            }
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
                .font(OneBellFont.section)
                .foregroundStyle(Color.oneBellNavy)
            if circuit.orderedSteps.isEmpty {
                Text("No exercises yet. Edit the circuit to add some.")
                    .foregroundStyle(Color.oneBellSlate)
            }
            ForEach(circuit.orderedSteps) { step in
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text("\(step.sortOrder + 1)")
                        .font(OneBellFont.cardTitle)
                        .foregroundStyle(Color.oneBellSlate)
                        .frame(minWidth: 24, alignment: .leading)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(step.exercise?.name ?? "Removed exercise")
                            .font(OneBellFont.cardTitle)
                            .foregroundStyle(Color.oneBellNavy)
                        Text(step.exercise?.movementType.title ?? "")
                            .font(.subheadline)
                            .foregroundStyle(Color.oneBellSlate)
                        if let notes = step.exercise?.notes, !notes.isEmpty {
                            Text(notes)
                                .font(.subheadline)
                                .foregroundStyle(Color.oneBellSlate)
                        }
                        if let url = ReferenceLink.url(from: step.exercise?.referenceVideoURL) {
                            Button("Watch form") { openURL(url) }
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color.oneBellPrimary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Text(step.repsLabel)
                        .font(.body.monospacedDigit().weight(.semibold))
                        .foregroundStyle(Color.oneBellNavy)
                }
                .padding(.vertical, 4)
            }
        }
        .oneBellCard()
        .oneBellAppear(index: 1)
    }

    private var roundsBinding: Binding<Int> {
        Binding(
            get: { circuit.rounds },
            set: { persistSettings(rounds: $0, rest: circuit.restBetweenRounds) }
        )
    }

    private var restBinding: Binding<Int> {
        Binding(
            get: { circuit.restBetweenRounds },
            set: { persistSettings(rounds: circuit.rounds, rest: $0) }
        )
    }

    private func persistSettings(rounds: Int, rest: Int) {
        do {
            try SwiftDataCircuitStore(context: modelContext).updateSessionSettings(
                circuit,
                rounds: rounds,
                restBetweenRounds: rest
            )
        } catch {
            actionError = error.localizedDescription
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
                    .tint(Color.oneBellPrimary)
            }
        }
    }
}
