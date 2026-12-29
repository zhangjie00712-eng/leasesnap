import Foundation

public enum LeaseProFeature: String, CaseIterable, Identifiable {
    case unlimitedProperties
    case dualSignatureAndSeal
    case utilityMetersAndKeys
    case depositDeductionAndCSV
    case customBrandLogo

    public var id: String { rawValue }

    public var localizationKey: String {
        "paywall.feature.\(rawValue)"
    }

    public var headlineKey: String {
        "paywall.headline.\(rawValue)"
    }
}

public enum LeasePaywallPolicy {
    /// Generous honest free tier: 1 complete real Move-In/Out property report with ZERO app ads on PDF.
    public static let freePropertyLimit: Int = 1

    public static var stampsAppAdWatermarkOnFreePDF: Bool { false }

    public static func realInspectionCount(in inspections: [Inspection]) -> Int {
        inspections.filter { !$0.isSample }.count
    }

    public static func canCreateInspection(existing: [Inspection], isPro: Bool) -> Bool {
        if isPro { return true }
        return realInspectionCount(in: existing) < freePropertyLimit
    }

    public static func remainingFreeProperties(existing: [Inspection], isPro: Bool) -> Int? {
        if isPro { return nil }
        return max(0, freePropertyLimit - realInspectionCount(in: existing))
    }

    public static func isFeatureAllowed(_ feature: LeaseProFeature, isPro: Bool) -> Bool {
        if isPro { return true }
        switch feature {
        case .unlimitedProperties,
             .dualSignatureAndSeal,
             .utilityMetersAndKeys,
             .depositDeductionAndCSV,
             .customBrandLogo:
            return false
        }
    }
}
