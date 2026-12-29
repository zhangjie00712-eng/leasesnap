import XCTest
@testable import LeaseKit

final class LeasePaywallPolicyTests: XCTestCase {
    func testOneFreePropertyLimitExcludingSample() {
        let sample = Inspection(reportNumber: "LS-DEMO-0001", propertyAddress: "Demo", isSample: true)
        let first = Inspection(reportNumber: "LS-2026-0001", propertyAddress: "Unit 1")
        XCTAssertTrue(LeasePaywallPolicy.canCreateInspection(existing: [sample], isPro: false))
        XCTAssertEqual(LeasePaywallPolicy.remainingFreeProperties(existing: [sample], isPro: false), 1)
        XCTAssertFalse(LeasePaywallPolicy.canCreateInspection(existing: [sample, first], isPro: false))
        XCTAssertEqual(LeasePaywallPolicy.remainingFreeProperties(existing: [sample, first], isPro: false), 0)
        XCTAssertTrue(LeasePaywallPolicy.canCreateInspection(existing: [sample, first], isPro: true))
        XCTAssertNil(LeasePaywallPolicy.remainingFreeProperties(existing: [sample, first], isPro: true))
        XCTAssertFalse(LeasePaywallPolicy.stampsAppAdWatermarkOnFreePDF)
    }

    func testProFeatureGating() {
        for feature in LeaseProFeature.allCases {
            XCTAssertFalse(LeasePaywallPolicy.isFeatureAllowed(feature, isPro: false))
            XCTAssertTrue(LeasePaywallPolicy.isFeatureAllowed(feature, isPro: true))
        }
    }
}
