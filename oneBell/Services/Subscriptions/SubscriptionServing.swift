import Foundation

enum SubscriptionTier: String, Codable, Sendable {
    /// Unlimited circuits you write yourself, and logging.
    case free
    /// Generated circuits, Health-aware planning, and insights.
    case plus
}

struct SubscriptionProduct: Codable, Hashable, Sendable {
    var id: String
    var displayPrice: String
    var period: String
}

enum PlusOffer {
    /// Placeholder product id. Replace it when the App Store product exists.
    static let monthly = SubscriptionProduct(
        id: "com.example.onebell.plus.monthly",
        displayPrice: "$9.99",
        period: "month"
    )
}

/// StoreKit 2 subscription. Not linked yet; the free tier is the whole app for now.
protocol SubscriptionServing: Sendable {
    func currentTier() async -> SubscriptionTier
    var monthlyProduct: SubscriptionProduct { get }
    func purchaseMonthly() async throws
    func restorePurchases() async throws
}

struct UnavailableSubscriptionService: SubscriptionServing {
    func currentTier() async -> SubscriptionTier {
        .free
    }

    var monthlyProduct: SubscriptionProduct {
        PlusOffer.monthly
    }

    func purchaseMonthly() async throws {
        throw ServiceUnavailable.notImplemented(feature: "StoreKit")
    }

    func restorePurchases() async throws {
        throw ServiceUnavailable.notImplemented(feature: "StoreKit")
    }
}
