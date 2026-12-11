import SwiftUI
import UIKit

/// sRGB channels for a `RRGGBB` hex value. Tested without going through `Color`.
struct RGBComponents: Equatable {
    var red: Double
    var green: Double
    var blue: Double
    var alpha: Double

    init(hex: UInt32, alpha: Double = 1) {
        red = Double((hex >> 16) & 0xFF) / 255
        green = Double((hex >> 8) & 0xFF) / 255
        blue = Double(hex & 0xFF) / 255
        self.alpha = alpha
    }

    var color: Color {
        Color(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }

    var uiColor: UIColor {
        UIColor(red: red, green: green, blue: blue, alpha: alpha)
    }
}

extension Color {
    static let oneBellPrimary = RGBComponents(hex: 0x1E5EFF).color
    static let oneBellPrimaryPressed = RGBComponents(hex: 0x1747C7).color
    static let oneBellNavy = RGBComponents(hex: 0x0B1F44).color
    static let oneBellTint = RGBComponents(hex: 0xE8F0FF).color
    static let oneBellWhite = RGBComponents(hex: 0xFFFFFF).color
    static let oneBellOffWhite = RGBComponents(hex: 0xF5F7FB).color
    static let oneBellSlate = RGBComponents(hex: 0x64748B).color
    static let oneBellBorder = RGBComponents(hex: 0xE2E8F0).color
    static let oneBellAlert = RGBComponents(hex: 0xFF8A3D).color
    static let oneBellAlertTint = RGBComponents(hex: 0xFFF1E6).color
    static let oneBellAlertText = RGBComponents(hex: 0xB4541A).color
}

enum OneBellTheme {
    static func applyChrome() {
        let navigation = UINavigationBarAppearance()
        navigation.configureWithOpaqueBackground()
        navigation.backgroundColor = RGBComponents(hex: 0xF5F7FB).uiColor
        navigation.shadowColor = RGBComponents(hex: 0xE2E8F0).uiColor
        let title = RGBComponents(hex: 0x0B1F44).uiColor
        var inline: [NSAttributedString.Key: Any] = [.foregroundColor: title]
        var large: [NSAttributedString.Key: Any] = [.foregroundColor: title]
        if let font = UIFont(name: OneBellFont.semiBoldName, size: OneBellMetrics.cardTitleSize) {
            inline[.font] = font
        }
        if let font = UIFont(name: OneBellFont.extraBoldName, size: OneBellMetrics.heroSize) {
            large[.font] = font
        }
        navigation.titleTextAttributes = inline
        navigation.largeTitleTextAttributes = large
        UINavigationBar.appearance().standardAppearance = navigation
        UINavigationBar.appearance().scrollEdgeAppearance = navigation
        UINavigationBar.appearance().compactAppearance = navigation
        UINavigationBar.appearance().tintColor = RGBComponents(hex: 0x1E5EFF).uiColor

        let tab = UITabBarAppearance()
        tab.configureWithOpaqueBackground()
        tab.backgroundColor = RGBComponents(hex: 0xFFFFFF).uiColor
        UITabBar.appearance().standardAppearance = tab
        UITabBar.appearance().scrollEdgeAppearance = tab
        UITabBar.appearance().tintColor = RGBComponents(hex: 0x1E5EFF).uiColor
        UITabBar.appearance().unselectedItemTintColor = RGBComponents(hex: 0x64748B).uiColor
    }
}
