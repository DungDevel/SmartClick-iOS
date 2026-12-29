import Foundation

public struct PaywallPlanModel: Identifiable, Equatable, Sendable {
    public var id: String { productId }
    public let productId: String
    public let titleKey: String
    public let priceKey: String
    public let descKey: String
    public let isDefault: Bool

    public init(productId: String, titleKey: String, priceKey: String, descKey: String, isDefault: Bool) {
        self.productId = productId
        self.titleKey = titleKey
        self.priceKey = priceKey
        self.descKey = descKey
        self.isDefault = isDefault
    }
}

public struct PaywallCatalog {
    public static let plans: [PaywallPlanModel] = [
        PaywallPlanModel(productId: "com.example.smartclick.weekly", titleKey: "weekly_pass", priceKey: "price_weekly", descKey: "weekly_desc", isDefault: false),
        PaywallPlanModel(productId: "com.example.smartclick.annual", titleKey: "annual_pass", priceKey: "price_annual", descKey: "best_value", isDefault: true),
        PaywallPlanModel(productId: "com.example.smartclick.lifetime", titleKey: "lifetime_access", priceKey: "price_lifetime", descKey: "unlock_all_features", isDefault: false)
    ]
}
