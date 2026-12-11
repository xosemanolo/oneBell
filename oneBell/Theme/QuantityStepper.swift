import SwiftUI
import UIKit

/// Inclusive range and step used by `QuantityStepper`. Pure logic so tests can check the ends.
struct StepperBounds: Equatable {
    var range: ClosedRange<Int>
    var increment: Int

    init(range: ClosedRange<Int>, increment: Int = 1) {
        self.range = range
        self.increment = max(1, increment)
    }

    func clamped(_ value: Int) -> Int {
        min(range.upperBound, max(range.lowerBound, value))
    }

    func canDecrease(_ value: Int) -> Bool {
        clamped(value) > range.lowerBound
    }

    func canIncrease(_ value: Int) -> Bool {
        clamped(value) < range.upperBound
    }

    func decreased(_ value: Int) -> Int {
        guard canDecrease(value) else { return clamped(value) }
        return max(range.lowerBound, clamped(value) - increment)
    }

    func increased(_ value: Int) -> Int {
        guard canIncrease(value) else { return clamped(value) }
        return min(range.upperBound, clamped(value) + increment)
    }
}

struct QuantityStepper: View {
    let title: String
    @Binding var value: Int
    var range: ClosedRange<Int>
    var step: Int = 1
    var displayed: (Int) -> String
    var spoken: (Int) -> String

    private var bounds: StepperBounds {
        StepperBounds(range: range, increment: step)
    }

    var body: some View {
        let shown = bounds.clamped(value)
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.oneBellSlate)
            HStack(spacing: 12) {
                holdButton(
                    systemImage: "minus",
                    label: "Decrease \(title)",
                    enabled: bounds.canDecrease(shown)
                ) {
                    let next = bounds.decreased(value)
                    guard next != bounds.clamped(value) else { return false }
                    value = next
                    return true
                }
                Text(displayed(shown))
                    .font(.title.weight(.bold))
                    .foregroundStyle(Color.oneBellNavy)
                    .monospacedDigit()
                    .frame(maxWidth: .infinity)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                holdButton(
                    systemImage: "plus",
                    label: "Increase \(title)",
                    enabled: bounds.canIncrease(shown)
                ) {
                    let next = bounds.increased(value)
                    guard next != bounds.clamped(value) else { return false }
                    value = next
                    return true
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken(shown))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment where bounds.canIncrease(shown):
                value = bounds.increased(value)
            case .decrement where bounds.canDecrease(shown):
                value = bounds.decreased(value)
            default:
                break
            }
        }
    }

    private func holdButton(
        systemImage: String,
        label: String,
        enabled: Bool,
        action: @escaping () -> Bool
    ) -> some View {
        StepperHoldButton(systemImage: systemImage, label: label, enabled: enabled, action: action)
    }
}

private struct StepperHoldButton: View {
    let systemImage: String
    let label: String
    let enabled: Bool
    let action: () -> Bool
    @State private var hold: Task<Void, Never>?

    var body: some View {
        Image(systemName: systemImage)
            .font(.title3.weight(.bold))
            .foregroundStyle(enabled ? Color.oneBellWhite : Color.oneBellSlate)
            .frame(width: 52, height: 52)
            .background(enabled ? Color.oneBellPrimary : Color.oneBellSlate.opacity(0.28))
            .clipShape(Circle())
            .shadow(color: enabled ? Color.oneBellNavy.opacity(0.08) : Color.clear, radius: 8, x: 0, y: 3)
            .contentShape(Circle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        guard enabled, hold == nil else { return }
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        _ = action()
                        hold = Task { @MainActor in
                            try? await Task.sleep(for: .milliseconds(420))
                            while !Task.isCancelled {
                                let changed = action()
                                if !changed || Task.isCancelled { break }
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                try? await Task.sleep(for: .milliseconds(110))
                            }
                        }
                    }
                    .onEnded { _ in
                        hold?.cancel()
                        hold = nil
                    }
            )
            .accessibilityHidden(true)
            .accessibilityLabel(label)
    }
}
