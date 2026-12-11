import SwiftData
import SwiftUI

struct ExercisePickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: [SortDescriptor(\Exercise.name)]) private var exercises: [Exercise]

    @State private var search = ""
    @State private var movement: MovementType?
    @State private var showingNewExercise = false

    var onAdd: (Exercise) -> Void

    private var filtered: [Exercise] {
        exercises.filter { exercise in
            let matchesMovement = movement == nil || exercise.movementType == movement
            let trimmed = search.trimmingCharacters(in: .whitespacesAndNewlines)
            let matchesName = trimmed.isEmpty || exercise.name.localizedStandardContains(trimmed)
            return matchesMovement && matchesName
        }
    }

    var body: some View {
        List(filtered) { exercise in
            Button {
                onAdd(exercise)
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(exercise.name)
                        .foregroundStyle(.primary)
                    Text(exercise.movementType.title)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("Exercises")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $search, prompt: "Search exercises")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Done") { dismiss() }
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
        .overlay {
            if filtered.isEmpty {
                ContentUnavailableView(
                    "No exercises",
                    systemImage: "magnifyingglass",
                    description: Text("Try another search, or add your own.")
                )
            }
        }
        .sheet(isPresented: $showingNewExercise) {
            NavigationStack {
                NewExerciseView { exercise in
                    onAdd(exercise)
                    showingNewExercise = false
                }
            }
        }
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
                Toggle("Per side", isOn: $countsPerSide)
                VStack(alignment: .leading, spacing: 6) {
                    TextField("Reference link", text: $referenceURL)
                        .textFieldStyle(.roundedBorder)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                    Text("Optional. http or https only, such as an Instagram reel.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("New exercise")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button(action: save) {
                Text("Save exercise")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .padding()
            .background(.bar)
        }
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
