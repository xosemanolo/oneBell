import SwiftData
import SwiftUI

struct CircuitEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var draft: CircuitDraft
    @State private var showingPicker = false
    @State private var saveError: String?
    private let onSaved: (UUID) -> Void

    init(draft: CircuitDraft, onSaved: @escaping (UUID) -> Void = { _ in }) {
        _draft = State(initialValue: draft)
        self.onSaved = onSaved
    }

    var body: some View {
        List {
            Section {
                TextField("Name", text: $draft.name)
                    .textInputAutocapitalization(.words)
                    .foregroundStyle(Color.oneBellNavy)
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
            Section("Exercises") {
                ForEach(draft.steps) { step in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(step.exerciseName)
                            .font(OneBellFont.cardTitle)
                            .foregroundStyle(Color.oneBellNavy)
                        QuantityStepper(
                            title: "Reps",
                            value: repsBinding(for: step.id),
                            range: StepLimits.reps,
                            displayed: { "\($0)" },
                            spoken: { "\($0) reps" }
                        )
                        Toggle("Per side", isOn: perSideBinding(for: step.id))
                            .tint(Color.oneBellPrimary)
                    }
                    .padding(.vertical, 4)
                }
                .onDelete { offsets in
                    draft.deleteSteps(at: offsets)
                }
                .onMove { source, destination in
                    draft.moveSteps(from: source, to: destination)
                }
                Button("Add exercise") { showingPicker = true }
                    .foregroundStyle(Color.oneBellPrimary)
            }
        }
        .oneBellList()
        .navigationTitle(draft.originalCircuitID == nil ? "New circuit" : "Edit circuit")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .topBarTrailing) {
                EditButton()
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 8) {
                if let message = draft.validation.message {
                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(Color.oneBellAlertText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                Button("Save", action: save)
                    .buttonStyle(OneBellPrimaryButtonStyle())
                    .disabled(!draft.canSave)
            }
            .padding()
            .background(Color.oneBellOffWhite)
        }
        .oneBellScreen()
        .sheet(isPresented: $showingPicker) {
            NavigationStack {
                ExercisePickerView { chosen in
                    for exercise in chosen {
                        draft.addStep(
                            exerciseID: exercise.uuid,
                            exerciseName: exercise.name,
                            countsPerSide: exercise.isUnilateral,
                            referenceVideoURL: exercise.referenceVideoURL
                        )
                    }
                }
            }
        }
        .alert("Couldn't save", isPresented: Binding(
            get: { saveError != nil },
            set: { if !$0 { saveError = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(saveError ?? "")
        }
    }

    private func save() {
        do {
            let id = try SwiftDataCircuitStore(context: modelContext).save(draft)
            onSaved(id)
            dismiss()
        } catch {
            saveError = error.localizedDescription
        }
    }

    private var roundsBinding: Binding<Int> {
        Binding(
            get: { draft.rounds },
            set: { draft.rounds = CircuitLimits.clampedRounds($0) }
        )
    }

    private var restBinding: Binding<Int> {
        Binding(
            get: { draft.restBetweenRounds },
            set: { draft.restBetweenRounds = CircuitLimits.clampedRest($0) }
        )
    }

    private func repsBinding(for id: UUID) -> Binding<Int> {
        Binding(
            get: { draft.steps.first { $0.id == id }?.targetReps ?? StepLimits.reps.lowerBound },
            set: { newValue in
                guard let index = draft.steps.firstIndex(where: { $0.id == id }) else { return }
                draft.steps[index].targetReps = StepLimits.clampedReps(newValue)
            }
        )
    }

    private func perSideBinding(for id: UUID) -> Binding<Bool> {
        Binding(
            get: { draft.steps.first { $0.id == id }?.countsPerSide ?? false },
            set: { newValue in
                guard let index = draft.steps.firstIndex(where: { $0.id == id }) else { return }
                draft.steps[index].countsPerSide = newValue
            }
        )
    }

}
