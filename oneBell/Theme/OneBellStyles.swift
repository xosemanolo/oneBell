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
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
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

struct OneBellPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    var fillsWidth = true

    func makeBody(configuration: Configuration) -> some View {
        let fill = buttonFill(isPressed: configuration.isPressed)
        configuration.label
            .font(.headline)
            .foregroundStyle(isEnabled ? Color.oneBellWhite : Color.oneBellSlate)
            .frame(maxWidth: fillsWidth ? .infinity : nil)
            .padding(.vertical, 16)
            .padding(.horizontal, fillsWidth ? 8 : 18)
            .background(fill)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .shadow(
                color: isEnabled ? Color.oneBellNavy.opacity(0.08) : Color.clear,
                radius: 12,
                x: 0,
                y: 4
            )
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
            .font(.headline)
            .foregroundStyle(isEnabled ? Color.oneBellNavy : Color.oneBellSlate)
            .frame(maxWidth: fillsWidth ? .infinity : nil)
            .padding(.vertical, 16)
            .padding(.horizontal, fillsWidth ? 8 : 18)
            .background(Color.oneBellWhite.opacity(configuration.isPressed ? 0.7 : 1))
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color.oneBellBorder, lineWidth: 1)
            )
            .shadow(color: Color.oneBellNavy.opacity(0.06), radius: 12, x: 0, y: 4)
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
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Color.oneBellAlertText)
                Text(message)
                    .font(.body)
                    .foregroundStyle(Color.oneBellAlertText)
                VStack(spacing: 10) {
                    Button(confirmTitle, action: onConfirm)
                        .buttonStyle(OneBellPrimaryButtonStyle())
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
