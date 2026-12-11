/// Features behind the monthly subscription. Building your own circuits and
/// logging workouts are free and are not entitlements.
enum Entitlement: String, Equatable, Sendable, CaseIterable {
    case generatedCircuits
    case healthAwarePlanning
    case insights
}

enum SubscriptionError: Error, Equatable, Sendable {
    case unavailable
}

/// Placeholder product. Change this id together with the app bundle id
/// (`com.example.onebell`) when you create the StoreKit product.
enum SubscriptionCatalog {
    static let monthlyProductID = "com.example.onebell.monthly"
    static let monthlyDisplayPrice = "$9.99"
    static let paidEntitlements = Set(Entitlement.allCases)
}

/// StoreKit 2 will adopt this. Verification stays on device; there is no backend.
protocol SubscriptionProviding: Sendable {
    func currentEntitlements() async -> Set<Entitlement>
    func purchaseMonthly() async throws
    func restore() async throws
}

/// Free tier. Purchase throws until StoreKit is wired, so the UI cannot pretend a sale went through.
struct FreeTierSubscription: SubscriptionProviding, Sendable {
    func currentEntitlements() async -> Set<Entitlement> {
        []
    }

    func purchaseMonthly() async throws {
        throw SubscriptionError.unavailable
    }

    func restore() async throws {
        throw SubscriptionError.unavailable
    }
}
