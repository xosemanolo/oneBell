import SwiftUI

struct OneBellOverline: View {
    var text: String
    var color: Color = .oneBellPrimary

    var body: some View {
        Text(text.uppercased())
            .font(OneBellFont.overline)
            .tracking(OneBellFont.overlineTracking)
            .foregroundStyle(color)
    }
}

struct OneBellIconTile: View {
    var systemName: String

    var body: some View {
        Image(systemName: systemName)
            .font(.body.weight(.semibold))
            .foregroundStyle(Color.oneBellPrimary)
            .frame(width: OneBellMetrics.iconTileSize, height: OneBellMetrics.iconTileSize)
            .background(Color.oneBellTint)
            .clipShape(RoundedRectangle(cornerRadius: OneBellMetrics.iconTileRadius, style: .continuous))
            .accessibilityHidden(true)
    }
}

struct OneBellPill: View {
    var text: String
    var tint: Color = .oneBellTint
    var ink: Color = .oneBellPrimary

    var body: some View {
        Text(text)
            .font(.system(size: OneBellMetrics.overlineSize, weight: .semibold))
            .foregroundStyle(ink)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(tint, in: Capsule())
    }
}

struct OneBellStatValue: View {
    var value: String
    var caption: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            OneBellOverline(text: caption)
            Text(value)
                .font(OneBellFont.section)
                .foregroundStyle(Color.oneBellNavy)
                .monospacedDigit()
                .contentTransition(.numericText())
                .animation(.easeOut(duration: 0.35), value: value)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct OneBellAppearModifier: ViewModifier {
    var index: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var visible = false

    func body(content: Content) -> some View {
        content
            .opacity(reduceMotion || visible ? 1 : 0)
            .offset(y: reduceMotion || visible ? 0 : OneBellMetrics.appearOffset)
            .onAppear {
                if reduceMotion {
                    visible = true
                    return
                }
                withAnimation(.easeOut(duration: 0.35).delay(OneBellMetrics.appearStagger * Double(index))) {
                    visible = true
                }
            }
    }
}

extension View {
    func oneBellAppear(index: Int) -> some View {
        modifier(OneBellAppearModifier(index: index))
    }

    func oneBellFeaturedStrip(_ shown: Bool) -> some View {
        overlay(alignment: .leading) {
            if shown {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(Color.oneBellPrimary)
                    .frame(width: OneBellMetrics.featuredStrip)
                    .padding(.vertical, 12)
            }
        }
    }
}
