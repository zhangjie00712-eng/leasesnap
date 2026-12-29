import XCTest
@testable import LeaseKit

final class ReportIntegrityTests: XCTestCase {
    func testSHA256DeterministicAndTamperSensitive() {
        var insp = Inspection(
            reportNumber: "LS-2026-0001",
            propertyAddress: "742 Oak St",
            securityDeposit: 2200,
            rooms: [RoomItem(title: "Kitchen", condition: .good)]
        )
        let h1 = ReportIntegrityService.generateSealHash(for: insp)
        let h2 = ReportIntegrityService.generateSealHash(for: insp)
        XCTAssertEqual(h1, h2)
        XCTAssertEqual(h1.count, 64)

        insp.rooms[0].condition = .damaged
        let h3 = ReportIntegrityService.generateSealHash(for: insp)
        XCTAssertNotEqual(h1, h3)
    }

    func testDepositDeductionAndClamping() {
        let insp = Inspection(
            reportNumber: "LS-2026-0002",
            propertyAddress: "10 Elm St",
            securityDeposit: 1000,
            rooms: [
                RoomItem(title: "A", estimatedDeduction: Decimal(string: "120.55")!),
                RoomItem(title: "B", estimatedDeduction: Decimal(string: "200.45")!)
            ]
        )
        XCTAssertEqual(insp.totalDeductions, Decimal(321))
        XCTAssertEqual(insp.estimatedDepositRefund, Decimal(679))

        let over = Inspection(
            reportNumber: "LS-2026-0003",
            propertyAddress: "Over",
            securityDeposit: 500,
            rooms: [RoomItem(title: "A", estimatedDeduction: 900)]
        )
        XCTAssertEqual(over.estimatedDepositRefund, 0)
    }

    func testLocalizedDecimalParsing() {
        XCTAssertEqual(ReportIntegrityService.parseLocalizedDecimal("1.250,50 €"), Decimal(string: "1250.50"))
        XCTAssertEqual(ReportIntegrityService.parseLocalizedDecimal("$2,200.00"), Decimal(string: "2200.00"))
        XCTAssertEqual(ReportIntegrityService.parseLocalizedDecimal("1800,5"), Decimal(string: "1800.5"))
    }

    func testPaperSizeByLocale() {
        XCTAssertTrue(ReportIntegrityService.prefersLetterPaper(locale: Locale(identifier: "en_US")))
        XCTAssertTrue(ReportIntegrityService.prefersLetterPaper(locale: Locale(identifier: "es_MX")))
        XCTAssertFalse(ReportIntegrityService.prefersLetterPaper(locale: Locale(identifier: "de_DE")))
        XCTAssertFalse(ReportIntegrityService.prefersLetterPaper(locale: Locale(identifier: "fr_FR")))
        XCTAssertFalse(ReportIntegrityService.prefersLetterPaper(locale: Locale(identifier: "en_GB")))
    }

    func testCSVBOMFormulaGuardAndSampleExclusion() {
        let sample = Inspection(reportNumber: "LS-DEMO-0001", propertyAddress: "Demo", isSample: true)
        let real = Inspection(reportNumber: "LS-2026-0010", propertyAddress: "=SUM(A1), Apt \"2\"", securityDeposit: 2000)
        let data = ReportIntegrityService.generateInspectionsCSV(inspections: [sample, real])
        XCTAssertEqual(Array(data.prefix(3)), [0xEF, 0xBB, 0xBF])
        let csv = String(data: data, encoding: .utf8)!
        XCTAssertFalse(csv.contains("LS-DEMO-0001"))
        XCTAssertTrue(csv.contains("\"'=SUM(A1), Apt \"\"2\"\"\""))
    }

    func testHandoverMessagesInFourLanguages() {
        let insp = Inspection(reportNumber: "LS-2026-0042", propertyAddress: "Main St", securityDeposit: 1500)
        let owner = OwnerProfile(displayName: "Max")
        XCTAssertTrue(ReportIntegrityService.buildHandoverShareMessage(inspection: insp, owner: owner, locale: Locale(identifier: "en_US")).contains("SHA-256"))
        XCTAssertTrue(ReportIntegrityService.buildHandoverShareMessage(inspection: insp, owner: owner, locale: Locale(identifier: "de_DE")).contains("Wohnungsübergabeprotokoll"))
        XCTAssertTrue(ReportIntegrityService.buildHandoverShareMessage(inspection: insp, owner: owner, locale: Locale(identifier: "es_MX")).contains("inspección"))
        XCTAssertTrue(ReportIntegrityService.buildHandoverShareMessage(inspection: insp, owner: owner, locale: Locale(identifier: "fr_FR")).contains("état des lieux"))
    }
}
