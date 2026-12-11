import AudioToolbox
import SwiftData
import SwiftUI
import UIKit

struct WorkoutPlayerView: View {
    let circuit: Circuit
    /// `true` when a log was written and History should be shown.
    var onFinished: (Bool) -> Void = { _ in }

    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @State private var session: WorkoutSession?
    @State private var confirmEnd = false
    @State private var saveError: String?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let session {
                player(session)
            } else {
                ProgressView()
                    .tint(.white)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .tabBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbarBackground(Color.black, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .preferredColorScheme(.dark)
        .modifier(KeepScreenAwake())
        .task {
            guard session == nil else { return }
            session = makeSession()
        }
        .task(id: session != nil) {
            guard session != nil else { return }
            while !Task.isCancelled {
                tick()
                try? await Task.sleep(for: .milliseconds(200))
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                tick()
            }
        }
        .alert("End workout?", isPresented: $confirmEnd) {
            if session?.hasCompletedSet == true {
                Button("Save workout") { save() }
            }
            Button("Discard", role: .destructive) { onFinished(false) }
            Button("Keep going", role: .cancel) {}
        } message: {
            Text(session?.hasCompletedSet == true
                ? "Save the sets you've finished, or discard them."
                : "Nothing is logged yet.")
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

    @ViewBuilder
    private func player(_ session: WorkoutSession) -> some View {
        VStack(spacing: 0) {
            if session.isFinished {
                WorkoutSummaryView(session: session, onSave: save, onDiscard: { onFinished(false) })
            } else if session.showsRest {
                RestPlayerPage(session: session)
            } else {
                ExercisePlayerPage(session: session)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(.white)
        .toolbar {
            if !session.isFinished {
                ToolbarItem(placement: .topBarLeading) {
                    Button("End") { confirmEnd = true }
                }
                ToolbarItem(placement: .principal) {
                    Text(DurationFormat.stopwatch(session.elapsed()))
                        .font(.subheadline.monospacedDigit().weight(.semibold))
                        .id(session.tick)
                        .accessibilityLabel("Elapsed \(DurationFormat.stopwatch(session.elapsed()))")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(session.isPaused ? "Resume" : "Pause") {
                        if session.isPaused {
                            session.resume()
                        } else {
                            session.pause()
                        }
                    }
                }
            }
        }
    }

    private func tick() {
        guard let signal = session?.refresh() else { return }
        if signal == .restEnded {
            WorkoutFeedback.restEnded()
        }
    }

    private func makeSession() -> WorkoutSession {
        let store = SwiftDataWorkoutLogStore(context: modelContext)
        let plan = WorkoutPlan.make(circuit: circuit) { exerciseID in
            try? store.lastWeight(forExerciseID: exerciseID)
        }
        return WorkoutSession(plan: plan, clock: SystemSessionClock())
    }

    private func save() {
        guard let session else { return }
        if !session.isFinished {
            session.endEarly()
        }
        do {
            // HealthKit stays behind HealthStoreServing. This save is local only.
            _ = try SwiftDataWorkoutLogStore(context: modelContext).record(session.makeLogDraft())
            onFinished(true)
        } catch {
            saveError = error.localizedDescription
        }
    }
}

private struct ExercisePlayerPage: View {
    let session: WorkoutSession
    @Environment(\.openURL) private var openURL

    var body: some View {
        ZStack {
            exerciseBody
            if session.isPaused {
                pausedOverlay
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var exerciseBody: some View {
        ScrollView {
            VStack(spacing: 20) {
                roundLabels
                Text(session.currentStep?.name ?? "")
                    .font(.system(size: nameSize, weight: .heavy, design: .rounded))
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.5)
                    .frame(maxWidth: .infinity)
                    .accessibilityAddTraits(.isHeader)
                if let url = session.currentStep?.watchURL {
                    Button("Watch form") { openURL(url) }
                        .font(.subheadline.weight(.semibold))
                }
                repsBlock
                weightBlock
                Text(session.nextUpText ?? "")
                    .font(.title3)
                    .foregroundStyle(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button {
                _ = session.done()
            } label: {
                Text("Done")
                    .font(.title.weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
            }
            .buttonStyle(.borderedProminent)
            .disabled(session.isPaused || session.currentStep == nil)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(Color.black)
        }
    }

    @ScaledMetric(relativeTo: .largeTitle) private var nameSize: CGFloat = 44

    private var roundLabels: some View {
        VStack(spacing: 4) {
            Text("Round \((session.currentRoundIndex ?? 0) + 1) of \(session.plan.rounds)")
                .font(.title3.weight(.semibold))
            Text("Exercise \((session.currentStepIndex ?? 0) + 1) of \(session.plan.steps.count)")
                .font(.headline)
                .foregroundStyle(.white.opacity(0.7))
        }
        .padding(.top, 8)
    }

    private var repsBlock: some View {
        VStack(spacing: 8) {
            Text("\(session.draftReps)")
                .font(.system(size: repsSize, weight: .bold, design: .rounded))
                .monospacedDigit()
                .minimumScaleFactor(0.5)
            if session.currentStep?.isUnilateral == true {
                Text("per side")
                    .font(.title2.weight(.semibold))
            }
            if let target = session.currentStep?.targetReps, target != session.draftReps {
                Text("Target \(target)")
                    .font(.headline)
                    .foregroundStyle(.white.opacity(0.7))
            }
            HStack(spacing: 28) {
                stepperButton(systemImage: "minus", label: "Fewer reps") {
                    session.adjustDraftReps(by: -1)
                }
                stepperButton(systemImage: "plus", label: "More reps") {
                    session.adjustDraftReps(by: 1)
                }
            }
            .disabled(session.isPaused)
        }
    }

    @ScaledMetric(relativeTo: .largeTitle) private var repsSize: CGFloat = 64

    @ViewBuilder
    private var weightBlock: some View {
        if let index = session.currentStepIndex {
            let weight = session.weights[index]
            HStack(spacing: 16) {
                if let weight {
                    stepperButton(systemImage: "minus", label: "Lighter bell") {
                        session.adjustCurrentWeight(by: -1)
                    }
                    Text(weight.formatted)
                        .font(.title3.monospacedDigit().weight(.semibold))
                    stepperButton(systemImage: "plus", label: "Heavier bell") {
                        session.adjustCurrentWeight(by: 1)
                    }
                    Button(weight.unit == .kilograms ? "kg" : "lb") {
                        session.toggleCurrentWeightUnit()
                    }
                    .font(.headline)
                } else {
                    Button("Add bell weight") {
                        session.adjustCurrentWeight(by: 1)
                    }
                    .font(.headline)
                }
            }
            .disabled(session.isPaused)
        }
    }

    private var pausedOverlay: some View {
        VStack(spacing: 16) {
            Text("Paused")
                .font(.system(size: 44, weight: .heavy, design: .rounded))
            Button("Resume") { session.resume() }
                .font(.title2.weight(.semibold))
                .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black.opacity(0.88))
    }

    private func stepperButton(systemImage: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.title.weight(.bold))
                .frame(width: 64, height: 64)
        }
        .buttonStyle(.bordered)
        .accessibilityLabel(label)
    }
}

private struct RestPlayerPage: View {
    let session: WorkoutSession

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Text(session.isPaused ? "Paused" : "Rest")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.7))
                Text(DurationFormat.countdown(session.restRemaining() ?? 0))
                    .font(.system(size: countdownSize, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.4)
                    .id(session.tick)
                if let name = session.restPreviewName {
                    Text("Next · \(name)")
                        .font(.title2)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Group {
                if session.isPaused {
                    Button("Resume") { session.resume() }
                        .font(.title2.weight(.semibold))
                        .buttonStyle(.borderedProminent)
                } else {
                    HStack(spacing: 16) {
                        Button("Skip rest") { session.skipRest() }
                        Button("+15s") { session.addRest() }
                    }
                    .font(.title3.weight(.semibold))
                    .buttonStyle(.bordered)
                }
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.black)
        }
    }

    @ScaledMetric(relativeTo: .largeTitle) private var countdownSize: CGFloat = 88
}

private struct WorkoutSummaryView: View {
    let session: WorkoutSession
    var onSave: () -> Void
    var onDiscard: () -> Void

    private var draft: WorkoutLogDraft { session.makeLogDraft() }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(session.plan.circuitName)
                    .font(.largeTitle.weight(.bold))
                Text("\(DurationFormat.clock(draft.durationSeconds)) · \(draft.roundsCompleted) rounds · \(session.totalReps) reps")
                    .font(.title3)
                ForEach(draft.results, id: \.sortOrder) { result in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(result.exerciseName)
                                .font(.headline)
                            Spacer(minLength: 12)
                            if let weight = result.bellWeight {
                                Text(weight.formatted)
                                    .font(.subheadline.monospacedDigit())
                            }
                        }
                        Text(repsLine(result))
                            .font(.body.monospacedDigit())
                            .foregroundStyle(.white.opacity(0.75))
                    }
                    .padding(.vertical, 4)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 12) {
                Button(action: onSave) {
                    Text("Save")
                        .font(.title3.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!session.hasCompletedSet)
                Button("Discard", role: .destructive, action: onDiscard)
                    .font(.headline)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(Color.black)
        }
        .navigationTitle("Workout")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func repsLine(_ result: ExerciseResultDraft) -> String {
        let numbers = result.repsByRound.map(String.init).joined(separator: ", ")
        return result.isUnilateral ? "\(numbers) per side" : numbers
    }
}

private enum WorkoutFeedback {
    static func restEnded() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        AudioServicesPlaySystemSound(1057)
    }
}

private struct KeepScreenAwake: ViewModifier {
    func body(content: Content) -> some View {
        content
            .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
            .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
    }
}
