import AudioToolbox
import SwiftData
import SwiftUI
import UIKit

struct WorkoutPlayerView: View {
    let circuit: Circuit
    /// `true` when a log was written and History should be shown.
    var onFinished: (Bool) -> Void = { _ in }

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dependencies) private var dependencies
    @Environment(\.scenePhase) private var scenePhase
    @State private var session: WorkoutSession?
    @State private var confirmEnd = false
    @State private var saveError: String?
    @State private var isSaving = false
    @State private var didSave = false
    @State private var healthOutcome: HealthSaveOutcome?
    @State private var mirrorBridge: PhoneMirrorBridge?

    var body: some View {
        ZStack {
            Color.oneBellOffWhite.ignoresSafeArea()
            if let session {
                player(session)
            } else {
                ProgressView()
                    .tint(Color.oneBellPrimary)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .tabBar)
        .modifier(KeepScreenAwake())
        .task {
            guard session == nil else { return }
            let created = makeSession()
            session = created
            let bridge = PhoneMirrorBridge(mirror: dependencies.mirror)
            bridge.session = created
            mirrorBridge = bridge
            await bridge.install()
            await dependencies.recorder.workoutDidStart(created.healthContext(existingHealthWorkoutID: nil))
            await bridge.publish()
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
        .overlay {
            if confirmEnd {
                OneBellWarningDialog(
                    title: "End workout?",
                    message: session?.hasCompletedSet == true
                        ? "Save the sets you've finished, or discard them."
                        : "Nothing is logged yet.",
                    confirmTitle: session?.hasCompletedSet == true ? "Save workout" : "Discard",
                    onConfirm: {
                        confirmEnd = false
                        if session?.hasCompletedSet == true {
                            save()
                        } else {
                            onFinished(false)
                        }
                    },
                    onCancel: { confirmEnd = false }
                )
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

    @ViewBuilder
    private func player(_ session: WorkoutSession) -> some View {
        VStack(spacing: 0) {
            if session.isFinished {
                WorkoutSummaryView(
                    session: session,
                    isSaving: isSaving,
                    didSave: didSave,
                    healthOutcome: healthOutcome,
                    onSave: save,
                    onDone: { onFinished(true) },
                    onDiscard: { onFinished(false) }
                )
            } else if session.showsRest {
                RestPlayerPage(session: session)
            } else {
                ExercisePlayerPage(session: session)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(Color.oneBellNavy)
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
        guard let signal = session?.refresh() else {
            Task { await mirrorBridge?.publish() }
            return
        }
        if signal == .restEnded {
            WorkoutFeedback.restEnded()
        }
        Task { await mirrorBridge?.publish() }
    }

    private func makeSession() -> WorkoutSession {
        let store = SwiftDataWorkoutLogStore(context: modelContext)
        let plan = WorkoutPlan.make(circuit: circuit) { exerciseID in
            try? store.lastWeight(forExerciseID: exerciseID)
        }
        return WorkoutSession(plan: plan, clock: SystemSessionClock())
    }

    private func save() {
        guard let session, !isSaving, !didSave else { return }
        if !session.isFinished {
            session.endEarly()
        }
        isSaving = true
        let coordinator = WorkoutSaveCoordinator(
            store: SwiftDataWorkoutLogStore(context: modelContext),
            recorder: dependencies.recorder
        )
        Task {
            do {
                healthOutcome = try await coordinator.save(session: session)
                didSave = true
            } catch {
                saveError = error.localizedDescription
            }
            isSaving = false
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
                    .font(OneBellFont.extraBold(44, relativeTo: .largeTitle))
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.5)
                    .frame(maxWidth: .infinity)
                    .accessibilityAddTraits(.isHeader)
                if let url = session.currentStep?.watchURL {
                    Button("Watch form") { openURL(url) }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.oneBellPrimary)
                }
                repsBlock
                weightBlock
                Text(session.nextUpText ?? "")
                    .font(.title3)
                    .foregroundStyle(Color.oneBellSlate)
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
            }
            .buttonStyle(OneBellPrimaryButtonStyle())
            .disabled(session.isPaused || session.currentStep == nil)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(Color.oneBellOffWhite)
        }
    }

    private var roundLabels: some View {
        VStack(spacing: 4) {
            Text("Round \((session.currentRoundIndex ?? 0) + 1) of \(session.plan.rounds)")
                .font(OneBellFont.section)
                .foregroundStyle(Color.oneBellNavy)
            Text("Exercise \((session.currentStepIndex ?? 0) + 1) of \(session.plan.steps.count)")
                .font(.subheadline)
                .foregroundStyle(Color.oneBellSlate)
        }
        .padding(.top, 8)
    }

    private var repsBlock: some View {
        VStack(spacing: 8) {
            Text("\(session.draftReps)")
                .font(.system(size: repsSize, weight: .bold))
                .monospacedDigit()
                .minimumScaleFactor(0.5)
            if session.currentStep?.isUnilateral == true {
                Text("per side")
                    .font(.title2.weight(.semibold))
            }
            if let target = session.currentStep?.targetReps, target != session.draftReps {
                Text("Target \(target)")
                    .font(.headline)
                    .foregroundStyle(Color.oneBellSlate)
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
                .font(OneBellFont.hero)
                .tracking(OneBellFont.heroTracking)
                .foregroundStyle(Color.oneBellNavy)
            Button("Resume") { session.resume() }
                .buttonStyle(OneBellPrimaryButtonStyle(fillsWidth: false))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.oneBellOffWhite.opacity(0.94))
    }

    private func stepperButton(systemImage: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.title.weight(.bold))
                .frame(width: 64, height: 64)
        }
        .buttonStyle(.bordered)
        .tint(Color.oneBellPrimary)
        .foregroundStyle(Color.oneBellPrimary)
        .accessibilityLabel(label)
    }
}

private struct RestPlayerPage: View {
    let session: WorkoutSession

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Text(session.isPaused ? "Paused" : "Rest")
                    .font(OneBellFont.section)
                    .foregroundStyle(Color.oneBellSlate)
                Text(DurationFormat.countdown(session.restRemaining() ?? 0))
                    .font(.system(size: countdownSize, weight: .bold))
                    .monospacedDigit()
                    .minimumScaleFactor(0.4)
                    .id(session.tick)
                if let name = session.restPreviewName {
                    Text("Next · \(name)")
                        .font(OneBellFont.cardTitle)
                        .foregroundStyle(Color.oneBellNavy)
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
                        .buttonStyle(OneBellPrimaryButtonStyle())
                } else {
                    HStack(spacing: 12) {
                        Button("Skip rest") { session.skipRest() }
                            .buttonStyle(OneBellSecondaryButtonStyle())
                        Button("+15s") { session.addRest() }
                            .buttonStyle(OneBellPrimaryButtonStyle())
                    }
                }
            }
            .padding()
            .background(Color.oneBellOffWhite)
        }
    }

    @ScaledMetric(relativeTo: .largeTitle) private var countdownSize: CGFloat = 88
}

private struct WorkoutSummaryView: View {
    let session: WorkoutSession
    var isSaving: Bool
    var didSave: Bool
    var healthOutcome: HealthSaveOutcome?
    var onSave: () -> Void
    var onDone: () -> Void
    var onDiscard: () -> Void

    private var draft: WorkoutLogDraft { session.makeLogDraft() }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(session.plan.circuitName)
                    .font(OneBellFont.hero)
                    .tracking(OneBellFont.heroTracking)
                    .foregroundStyle(Color.oneBellNavy)
                    .oneBellAppear(index: 0)
                HStack(alignment: .top, spacing: 12) {
                    OneBellStatValue(value: DurationFormat.clock(draft.durationSeconds), caption: "Time")
                    OneBellStatValue(value: "\(draft.roundsCompleted)", caption: "Rounds")
                    OneBellStatValue(value: "\(session.totalReps)", caption: "Reps")
                }
                .oneBellCard()
                .oneBellAppear(index: 1)
                if didSave || isSaving {
                    healthStatus
                        .oneBellAppear(index: 2)
                }
                ForEach(Array(draft.results.enumerated()), id: \.element.sortOrder) { index, result in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(result.exerciseName)
                                .font(OneBellFont.cardTitle)
                                .foregroundStyle(Color.oneBellNavy)
                            Spacer(minLength: 12)
                            if let weight = result.bellWeight {
                                Text(weight.formatted)
                                    .font(.subheadline.monospacedDigit())
                                    .foregroundStyle(Color.oneBellSlate)
                            }
                        }
                        Text(repsLine(result))
                            .font(.body.monospacedDigit())
                            .foregroundStyle(Color.oneBellSlate)
                    }
                    .oneBellCard()
                    .oneBellAppear(index: index + 3)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 12) {
                if didSave {
                    Button("Done", action: onDone)
                        .buttonStyle(OneBellPrimaryButtonStyle())
                } else {
                    Button("Save", action: onSave)
                        .buttonStyle(OneBellPrimaryButtonStyle())
                        .disabled(!session.hasCompletedSet || isSaving)
                    Button("Discard", action: onDiscard)
                        .buttonStyle(OneBellSecondaryButtonStyle())
                        .disabled(isSaving)
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(Color.oneBellOffWhite)
        }
        .oneBellScreen()
        .navigationTitle("Workout")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private var healthStatus: some View {
        if isSaving, healthOutcome == nil {
            Text("Saving to Apple Health…")
                .font(.subheadline)
                .foregroundStyle(Color.oneBellSlate)
        } else if let healthOutcome {
            switch healthOutcome {
            case .saved(let saved):
                VStack(alignment: .leading, spacing: 6) {
                    Text(HealthSummaryCopy.savedTitle)
                        .font(OneBellFont.cardTitle)
                        .foregroundStyle(Color.oneBellNavy)
                    Text(HealthSummaryCopy.energy(saved.estimatedKilocalories, estimated: saved.energyIsEstimated))
                        .font(.subheadline)
                        .foregroundStyle(Color.oneBellSlate)
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    if let average = saved.averageHeartRateBPM, let maximum = saved.maxHeartRateBPM {
                        Text(HealthSummaryCopy.heartRate(average: average, max: maximum))
                            .font(.subheadline)
                            .foregroundStyle(Color.oneBellSlate)
                            .monospacedDigit()
                            .contentTransition(.numericText())
                    }
                }
                .oneBellCard()
            case .skipped(let reason):
                Text(HealthSummaryCopy.note(for: reason))
                    .font(.subheadline)
                    .foregroundStyle(reason == .failed ? Color.oneBellAlertText : Color.oneBellSlate)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .oneBellCard()
            }
        }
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
