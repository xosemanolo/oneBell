import SwiftUI

extension View {
    func oneBellScreen() -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.oneBellOffWhite)
            .foregroundStyle(Color.oneBellNavy)
    }

    func oneBellCard() -> some View {
        padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.oneBellWhite)
            .clipShape(RoundedRectangle(cornerRadius: OneBellMetrics.cardRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: OneBellMetrics.cardRadius, style: .continuous)
                    .stroke(Color.oneBellBorder, lineWidth: 1)
            )
            .shadow(color: Color.oneBellNavy.opacity(0.07), radius: 12, x: 0, y: 4)
    }

    func oneBellList() -> some View {
        listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Color.oneBellOffWhite)
    }
}

private struct OneBellPressModifier: ViewModifier {
    var isPressed: Bool
    var enabled: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let scale = (isPressed && enabled && !reduceMotion) ? OneBellMetrics.pressScale : 1
        content
            .scaleEffect(scale)
            .animation(
                reduceMotion ? nil : .easeOut(duration: OneBellMetrics.pressDuration),
                value: isPressed
            )
    }
}

struct OneBellPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    var fillsWidth = true

    func makeBody(configuration: Configuration) -> some View {
        let fill = buttonFill(isPressed: configuration.isPressed)
        configuration.label
            .font(OneBellFont.cardTitle)
            .foregroundStyle(isEnabled ? Color.oneBellWhite : Color.oneBellSlate)
            .frame(maxWidth: fillsWidth ? .infinity : nil)
            .padding(.vertical, 16)
            .padding(.horizontal, fillsWidth ? 8 : 18)
            .background(fill)
            .clipShape(RoundedRectangle(cornerRadius: OneBellMetrics.buttonRadius, style: .continuous))
            .shadow(
                color: isEnabled ? Color.oneBellPrimary.opacity(0.22) : Color.clear,
                radius: 12,
                x: 0,
                y: 4
            )
            .modifier(OneBellPressModifier(isPressed: configuration.isPressed, enabled: isEnabled))
    }

    private func buttonFill(isPressed: Bool) -> Color {
        guard isEnabled else { return Color.oneBellSlate.opacity(0.28) }
        return isPressed ? Color.oneBellPrimaryPressed : Color.oneBellPrimary
    }
}

struct OneBellSecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    var fillsWidth = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(OneBellFont.cardTitle)
            .foregroundStyle(isEnabled ? Color.oneBellNavy : Color.oneBellSlate)
            .frame(maxWidth: fillsWidth ? .infinity : nil)
            .padding(.vertical, 16)
            .padding(.horizontal, fillsWidth ? 8 : 18)
            .background(Color.oneBellWhite.opacity(configuration.isPressed ? 0.7 : 1))
            .clipShape(RoundedRectangle(cornerRadius: OneBellMetrics.buttonRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: OneBellMetrics.buttonRadius, style: .continuous)
                    .stroke(Color.oneBellBorder, lineWidth: 1)
            )
            .modifier(OneBellPressModifier(isPressed: configuration.isPressed, enabled: isEnabled))
    }
}

/// White action used on the blue hero, so the label stays primary blue on white.
struct OneBellHeroButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(OneBellFont.cardTitle)
            .foregroundStyle(isEnabled ? Color.oneBellPrimary : Color.oneBellSlate)
            .padding(.vertical, 12)
            .padding(.horizontal, 18)
            .background(Color.oneBellWhite.opacity(configuration.isPressed ? 0.88 : 1))
            .clipShape(RoundedRectangle(cornerRadius: OneBellMetrics.buttonRadius, style: .continuous))
            .modifier(OneBellPressModifier(isPressed: configuration.isPressed, enabled: isEnabled))
    }
}

/// Orange fill reserved for the confirm button on a destructive dialog.
struct OneBellDestructiveButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    var fillsWidth = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(OneBellFont.cardTitle)
            .foregroundStyle(Color.oneBellWhite)
            .frame(maxWidth: fillsWidth ? .infinity : nil)
            .padding(.vertical, 16)
            .padding(.horizontal, fillsWidth ? 8 : 18)
            .background(configuration.isPressed ? Color.oneBellAlertText : Color.oneBellAlert)
            .clipShape(RoundedRectangle(cornerRadius: OneBellMetrics.buttonRadius, style: .continuous))
            .modifier(OneBellPressModifier(isPressed: configuration.isPressed, enabled: isEnabled))
    }
}

struct OneBellWarningDialog: View {
    let title: String
    let message: String
    let confirmTitle: String
    var onConfirm: () -> Void
    var onCancel: () -> Void

    var body: some View {
        ZStack {
            Color.oneBellNavy.opacity(0.28)
                .ignoresSafeArea()
                .onTapGesture(perform: onCancel)
            VStack(alignment: .leading, spacing: 16) {
                Text(title)
                    .font(OneBellFont.section)
                    .foregroundStyle(Color.oneBellAlertText)
                Text(message)
                    .font(.body)
                    .foregroundStyle(Color.oneBellAlertText)
                VStack(spacing: 10) {
                    Button(confirmTitle, action: onConfirm)
                        .buttonStyle(OneBellDestructiveButtonStyle())
                    Button("Cancel", action: onCancel)
                        .buttonStyle(OneBellSecondaryButtonStyle())
                }
            }
            .padding(20)
            .background(Color.oneBellAlertTint)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.oneBellAlert.opacity(0.45), lineWidth: 1)
            )
            .shadow(color: Color.oneBellNavy.opacity(0.08), radius: 12, x: 0, y: 4)
            .padding(24)
        }
        .accessibilityAddTraits(.isModal)
    }
}
