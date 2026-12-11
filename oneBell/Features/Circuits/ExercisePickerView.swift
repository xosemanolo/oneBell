import SwiftData
import SwiftUI

struct ExercisePickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: [SortDescriptor(\Exercise.name)]) private var exercises: [Exercise]

    @State private var search = ""
    @State private var movement: MovementType?
    @State private var showingNewExercise = false
    @State private var selectedIDs: [UUID] = []

    /// Called with the exercises in the order they were tapped.
    var onAdd: ([Exercise]) -> Void

    private var filtered: [Exercise] {
        exercises.filter { exercise in
            let matchesMovement = movement == nil || exercise.movementType == movement
            let trimmed = search.trimmingCharacters(in: .whitespacesAndNewlines)
            let matchesName = trimmed.isEmpty || exercise.name.localizedStandardContains(trimmed)
            return matchesMovement && matchesName
        }
    }

    var body: some View {
        List {
            ForEach(filtered) { exercise in
                let chosen = selectedIDs.contains(exercise.uuid)
                Button {
                    toggle(exercise)
                } label: {
                    HStack(alignment: .center, spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(exercise.name)
                                .font(.body.weight(.semibold))
                                .foregroundStyle(Color.oneBellNavy)
                            Text(exercise.movementType.title)
                                .font(.subheadline)
                                .foregroundStyle(Color.oneBellSlate)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        if chosen {
                            Image(systemName: "checkmark")
                                .font(.headline.weight(.bold))
                                .foregroundStyle(Color.oneBellPrimary)
                                .accessibilityHidden(true)
                        }
                    }
                    .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
                .listRowBackground(chosen ? Color.oneBellTint : Color.oneBellWhite)
                .accessibilityLabel(exercise.name)
                .accessibilityAddTraits(chosen ? .isSelected : [])
            }
        }
        .oneBellList()
        .navigationTitle("Exercises")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $search, prompt: "Search exercises")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .topBarLeading) {
                Menu {
                    Button("All movements") { movement = nil }
                    ForEach(MovementType.allCases) { type in
                        Button(type.title) { movement = type }
                    }
                } label: {
                    Text(movement?.title ?? "All movements")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("New exercise") { showingNewExercise = true }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button(selectedIDs.isEmpty ? "Add" : "Add \(selectedIDs.count)") {
                commit()
            }
            .buttonStyle(OneBellPrimaryButtonStyle())
            .disabled(selectedIDs.isEmpty)
            .padding()
            .background(Color.oneBellOffWhite)
        }
        .overlay {
            if filtered.isEmpty {
                ContentUnavailableView(
                    "No exercises",
                    systemImage: "magnifyingglass",
                    description: Text("Try another search, or add your own.")
                )
                .foregroundStyle(Color.oneBellNavy)
            }
        }
        .oneBellScreen()
        .sheet(isPresented: $showingNewExercise) {
            NavigationStack {
                NewExerciseView { exercise in
                    if !selectedIDs.contains(exercise.uuid) {
                        selectedIDs.append(exercise.uuid)
                    }
                    showingNewExercise = false
                }
            }
        }
    }

    private func toggle(_ exercise: Exercise) {
        if let index = selectedIDs.firstIndex(of: exercise.uuid) {
            selectedIDs.remove(at: index)
        } else {
            selectedIDs.append(exercise.uuid)
        }
    }

    private func commit() {
        let chosen = selectedIDs.compactMap { id in
            exercises.first { $0.uuid == id }
        }
        guard !chosen.isEmpty else { return }
        onAdd(chosen)
        dismiss()
    }
}

struct NewExerciseView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var name = ""
    @State private var movement = MovementType.fullBody
    @State private var countsPerSide = false
    @State private var referenceURL = ""
    @State private var errorMessage: String?

    var onCreated: (Exercise) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                TextField("Name", text: $name)
                    .textFieldStyle(.roundedBorder)
                    .textInputAutocapitalization(.words)
                Picker("Movement", selection: $movement) {
                    ForEach(MovementType.allCases) { type in
                        Text(type.title).tag(type)
                    }
                }
                .tint(Color.oneBellPrimary)
                Toggle("Per side", isOn: $countsPerSide)
                    .tint(Color.oneBellPrimary)
                VStack(alignment: .leading, spacing: 6) {
                    TextField("Reference link", text: $referenceURL)
                        .textFieldStyle(.roundedBorder)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                    Text("Optional. http or https only, such as an Instagram reel.")
                        .font(.footnote)
                        .foregroundStyle(Color.oneBellSlate)
                }
                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(Color.oneBellAlertText)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.oneBellAlertTint)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
            .padding()
            .oneBellCard()
            .padding()
        }
        .navigationTitle("New exercise")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
                    .foregroundStyle(Color.oneBellPrimary)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button(action: save) {
                Text("Save exercise")
            }
            .buttonStyle(OneBellPrimaryButtonStyle())
            .padding()
            .background(Color.oneBellOffWhite)
        }
        .oneBellScreen()
    }

    private func save() {
        errorMessage = nil
        do {
            _ = try ReferenceLink.parse(referenceURL)
            let snapshot = try SwiftDataExerciseStore(context: modelContext).create(
                ExerciseDraft(
                    name: name,
                    movementType: movement,
                    isUnilateral: countsPerSide,
                    referenceVideoURL: referenceURL,
                    isCustom: true
                )
            )
            let created = try modelContext.fetch(FetchDescriptor<Exercise>()).first { $0.uuid == snapshot.id }
            guard let created else { return }
            onCreated(created)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
