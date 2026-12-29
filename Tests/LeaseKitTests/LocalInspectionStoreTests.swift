import XCTest
@testable import LeaseKit

final class LocalInspectionStoreTests: XCTestCase {
    private func makeTempStore() -> LocalInspectionStore {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("LeaseSnapTests-\(UUID().uuidString)", isDirectory: true)
        return LocalInspectionStore(baseDirectory: dir)
    }

    func testCreateAndSequentialNumbering() {
        let store = makeTempStore()
        let fixed = ISO8601DateFormatter().date(from: "2026-06-15T10:00:00Z")!
        let a = store.createInspection(propertyAddress: "742 Oak St", unitLabel: "4B", securityDeposit: 2200, createdAt: fixed)
        let b = store.createInspection(propertyAddress: "12 Maple Ave", securityDeposit: 1500, createdAt: fixed)
        XCTAssertEqual(a.reportNumber, "LS-2026-0001")
        XCTAssertEqual(b.reportNumber, "LS-2026-0002")
        XCTAssertEqual(a.rooms.count, PropertyType.apartment.defaultRooms.count)
        XCTAssertEqual(a.meters.count, MeterKind.allCases.count)
        XCTAssertEqual(store.nextReportSequence, 3)
    }

    func testSampleExcludedFromDashboard() {
        let store = makeTempStore()
        _ = store.createInspection(propertyAddress: "Demo Unit", securityDeposit: 9999, isSample: true)
        var real = store.createInspection(propertyAddress: "100 Main St", securityDeposit: 1800)
        real.rooms[0].condition = .damaged
        real.landlordSignature = SignatureRecord(signerName: "Owner", filename: "l.png")
        real.tenantSignature = SignatureRecord(signerName: "Renter", filename: "t.png")
        store.updateInspection(real)

        let dash = store.dashboardSummary()
        XCTAssertEqual(dash.realPropertiesCount, 1)
        XCTAssertEqual(dash.totalProtectedDeposits, 1800)
        XCTAssertEqual(dash.dualSignedCount, 1)
        XCTAssertEqual(dash.totalFlaggedDamages, 1)
    }

    func testStartMoveOutPreservesMoveInPhotos() {
        let store = makeTempStore()
        var moveIn = store.createInspection(propertyAddress: "55 Pine Rd", unitLabel: "2A", landlordName: "Anna", tenantName: "Ben", securityDeposit: 2000)
        moveIn.rooms[0].moveInPhoto = InspectionPhoto(filename: "in1.jpg")
        moveIn.landlordSignature = SignatureRecord(signerName: "Anna", filename: "s1.png")
        moveIn.tenantSignature = SignatureRecord(signerName: "Ben", filename: "s2.png")
        moveIn.meters[0].reading = "1234"
        store.updateInspection(moveIn)

        let moveOut = store.startMoveOut(from: moveIn)
        XCTAssertEqual(moveOut.phase, .moveOut)
        XCTAssertEqual(moveOut.rooms[0].moveInPhoto?.filename, "in1.jpg")
        XCTAssertNil(moveOut.rooms[0].moveOutPhoto)
        XCTAssertNil(moveOut.landlordSignature)
        XCTAssertNil(moveOut.tenantSignature)
        XCTAssertEqual(moveOut.meters[0].reading, "")
        XCTAssertEqual(moveOut.securityDeposit, 2000)
        XCTAssertEqual(moveOut.missingMoveOutCount, 1)
    }

    func testDiacriticInsensitiveSearch() {
        let store = makeTempStore()
        _ = store.createInspection(propertyAddress: "Münchenstraße 12", tenantName: "José García")
        XCTAssertEqual(store.searchInspections(query: "munchen").count, 1)
        XCTAssertEqual(store.searchInspections(query: "jose").count, 1)
        XCTAssertEqual(store.searchInspections(query: "unknown").count, 0)
    }

    func testBackupRoundtripAndCorruptRejection() throws {
        let store = makeTempStore()
        store.owner.displayName = "Alex"
        _ = store.createInspection(propertyAddress: "88 Cedar Blvd", securityDeposit: 1600)
        let data = try store.exportBackupJSON()

        let restored = makeTempStore()
        try restored.importBackupJSON(data)
        XCTAssertEqual(restored.owner.displayName, "Alex")
        XCTAssertEqual(restored.inspections.count, 1)

        XCTAssertThrowsError(try restored.importBackupJSON(Data("broken".utf8)))
        XCTAssertEqual(restored.inspections.count, 1)
    }

    func testReviewTriggerFiresOnceOnSecondExport() {
        let store = makeTempStore()
        XCTAssertFalse(store.recordSuccessfulExport())
        XCTAssertTrue(store.recordSuccessfulExport())
        XCTAssertFalse(store.recordSuccessfulExport())
    }
}
