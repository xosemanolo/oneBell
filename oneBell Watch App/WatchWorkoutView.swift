import SwiftUI

enum WatchColors {
    static let primary = Color(red: 30.0 / 255, green: 94.0 / 255, blue: 1)
    static let navy = Color(red: 11.0 / 255, green: 31.0 / 255, blue: 68.0 / 255)
    static let offWhite = Color(red: 245.0 / 255, green: 247.0 / 255, blue: 251.0 / 255)
    static let slate = Color(red: 100.0 / 255, green: 116.0 / 255, blue: 139.0 / 255)
}

struct WatchWorkoutView: View {
    @ObservedObject var model: WatchWorkoutModel

    var body: some View {
        VStack(spacing: 8) {
            if model.display.didEnd {
                Text("Workout saved")
                    .font(.headline)
                    .foregroundStyle(WatchColors.navy)
            } else if model.display.exerciseName.isEmpty && !model.display.isResting {
                Text("Start a workout on your iPhone.")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(WatchColors.slate)
            } else if model.display.isResting {
                rest
            } else {
                exercise
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 4)
        .background(WatchColors.offWhite)
    }

    private var exercise: some View {
        VStack(spacing: 6) {
            Text("Round \(model.display.round) of \(model.display.totalRounds)")
                .font(.caption.weight(.semibold))
                .foregroundStyle(WatchColors.slate)
            Text(model.display.exerciseName)
                .font(.headline)
                .multilineTextAlignment(.center)
                .foregroundStyle(WatchColors.navy)
            Text("\(model.display.targetReps) reps")
                .font(.title3.weight(.semibold))
                .foregroundStyle(WatchColors.navy)
            metrics
            Button(action: model.done) {
                Text("Done")
                    .font(.title3.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white)
            .background(WatchColors.primary)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            controls
        }
    }

    private var rest: some View {
        VStack(spacing: 6) {
            Text(model.display.isPaused ? "Paused" : "Rest")
                .font(.caption.weight(.semibold))
                .foregroundStyle(WatchColors.slate)
            Text(countdown(model.display.restRemaining))
                .font(.title.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(WatchColors.navy)
            Text("Next round \(model.display.nextRound) of \(model.display.totalRounds)")
                .font(.caption)
                .foregroundStyle(WatchColors.slate)
            metrics
            controls
        }
    }

    private var metrics: some View {
        HStack {
            Text(heartText)
            Spacer()
            Text(energyText)
        }
        .font(.caption.monospacedDigit())
        .foregroundStyle(WatchColors.slate)
    }

    private var controls: some View {
        HStack {
            Button(model.display.isPaused ? "Resume" : "Pause", action: model.togglePause)
            Button("End", action: model.end)
        }
        .font(.caption.weight(.semibold))
        .buttonStyle(.bordered)
        .tint(WatchColors.primary)
    }

    private var heartText: String {
        guard let bpm = model.display.heartRateBPM else { return "-- bpm" }
        return "\(Int(bpm.rounded())) bpm"
    }

    private var energyText: String {
        guard let kcal = model.display.kilocalories else { return "-- kcal" }
        return "\(Int(kcal.rounded())) kcal"
    }

    private func countdown(_ remaining: TimeInterval) -> String {
        let seconds = max(0, Int(remaining.rounded(.up)))
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}
