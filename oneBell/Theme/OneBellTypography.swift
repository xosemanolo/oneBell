import SwiftUI
import UIKit

/// Sizes, radii, and motion the screens share. Tests lock these so the polish spec stays put.
enum OneBellMetrics {
    static let heroSize: CGFloat = 34
    static let sectionSize: CGFloat = 22
    static let cardTitleSize: CGFloat = 17
    static let overlineSize: CGFloat = 12

    /// Em tracking. Applied as points at the style's base size (`em * size`).
    static let heroTrackingEm: CGFloat = -0.02
    static let overlineTrackingEm: CGFloat = 0.08

    static let cardRadius: CGFloat = 16
    static let buttonRadius: CGFloat = 12
    static let heroRadius: CGFloat = 20
    static let heroPadding: CGFloat = 24
    static let iconTileSize: CGFloat = 40
    static let iconTileRadius: CGFloat = 12
    static let featuredStrip: CGFloat = 4

    static let appearOffset: CGFloat = 8
    static let appearStagger: Double = 0.05
    static let pressScale: CGFloat = 0.98
    static let pressDuration: Double = 0.15

    static func tracking(em: CGFloat, size: CGFloat) -> CGFloat {
        em * size
    }
}

/// Plus Jakarta Sans for headings. Body and captions stay on SF Pro.
enum OneBellFont {
    static let semiBoldName = "PlusJakartaSans-SemiBold"
    static let boldName = "PlusJakartaSans-Bold"
    static let extraBoldName = "PlusJakartaSans-ExtraBold"
    static let bundledFaces = [semiBoldName, boldName, extraBoldName]

    #if DEBUG
    /// Fails fast when UIAppFonts does not register the faces copied to the bundle root.
    static func assertRegistered() {
        for name in bundledFaces {
            if UIFont(name: name, size: 17) == nil {
                assertionFailure("Plus Jakarta Sans face \(name) is not registered. UIAppFonts must list the bare .ttf filename.")
            }
        }
    }
    #endif

    static func custom(_ name: String, size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        Font.custom(name, size: size, relativeTo: style)
    }

    static func semiBold(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        custom(semiBoldName, size: size, relativeTo: style)
    }

    static func bold(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        custom(boldName, size: size, relativeTo: style)
    }

    static func extraBold(_ size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
        custom(extraBoldName, size: size, relativeTo: style)
    }

    static var hero: Font { extraBold(OneBellMetrics.heroSize, relativeTo: .largeTitle) }
    static var section: Font { bold(OneBellMetrics.sectionSize, relativeTo: .title2) }
    static var cardTitle: Font { semiBold(OneBellMetrics.cardTitleSize, relativeTo: .headline) }
    static var overline: Font { semiBold(OneBellMetrics.overlineSize, relativeTo: .caption) }

    static var heroTracking: CGFloat {
        OneBellMetrics.tracking(em: OneBellMetrics.heroTrackingEm, size: OneBellMetrics.heroSize)
    }

    static var overlineTracking: CGFloat {
        OneBellMetrics.tracking(em: OneBellMetrics.overlineTrackingEm, size: OneBellMetrics.overlineSize)
    }
}

/// The circuit the home banner should start: the newest log whose circuit still exists, else the first circuit.
enum FeaturedCircuit {
    static func id(recentIDs: [UUID], availableIDs: [UUID]) -> UUID? {
        if let match = recentIDs.first(where: { availableIDs.contains($0) }) {
            return match
        }
        return availableIDs.first
    }
}
