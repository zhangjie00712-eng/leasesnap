#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
SDK="$(xcrun --show-sdk-path 2>/dev/null || true)"

cat << 'EOF' > /tmp/main.swift
import Foundation

var passed = 0
func check(_ cond: Bool, _ name: String, _ msg: String) {
    if !cond { fputs("FAIL [\(name)]: \(msg)\n", stderr); exit(1) }
}
func pass(_ name: String, _ msg: String) {
    passed += 1
    print("PASS [\(name)] \(msg)")
}

let base = FileManager.default.temporaryDirectory.appendingPathComponent("LeaseSnapSim-\(UUID().uuidString)", isDirectory: true)
defer { try? FileManager.default.removeItem(at: base) }

// 1. US Landlord
do {
    let s = LocalInspectionStore(baseDirectory: base.appendingPathComponent("p1"))
    var mi = s.createInspection(propertyAddress: "742 Oak St", unitLabel: "4B", landlordName: "Alex", tenantName: "Jordan", securityDeposit: 2200)
    mi.rooms[0].moveInPhoto = InspectionPhoto(filename: "k.jpg")
    mi.landlordSignature = SignatureRecord(signerName: "Alex", filename: "l.png")
    mi.tenantSignature = SignatureRecord(signerName: "Jordan", filename: "t.png")
    mi.sealHash = ReportIntegrityService.generateSealHash(for: mi)
    s.updateInspection(mi)
    let mo = s.startMoveOut(from: mi)
    check(mo.phase == .moveOut && mo.rooms[0].moveInPhoto != nil && mo.missingMoveOutCount == 1, "US Landlord", "move-out handoff")
    pass("User 1 - US Landlord (Austin)", "Move-In to Move-Out photo handoff + SHA-256 seal")
}

// 2. US Renter protecting deposit
do {
    let s = LocalInspectionStore(baseDirectory: base.appendingPathComponent("p2"))
    let i = s.createInspection(propertyAddress: "210 Pine Ave", securityDeposit: 1850)
    check(LeasePaywallPolicy.canCreateInspection(existing: [], isPro: false), "US Renter", "1 free property allowed")
    check(!LeasePaywallPolicy.canCreateInspection(existing: [i], isPro: false), "US Renter", "2nd blocked")
    check(!LeasePaywallPolicy.stampsAppAdWatermarkOnFreePDF, "US Renter", "clean free PDF")
    pass("User 2 - US Renter (Denver)", "1 free clean property + no PDF ads")
}

// 3. DE Vermieter (Wohnungsübergabeprotokoll)
do {
    let s = LocalInspectionStore(baseDirectory: base.appendingPathComponent("p3"))
    s.owner.defaultCurrencyCode = "EUR"
    let i = s.createInspection(propertyAddress: "Hauptstraße 12", securityDeposit: ReportIntegrityService.parseLocalizedDecimal("2.400,00 €") ?? 0)
    check(i.securityDeposit == 2400, "DE Vermieter", "EUR thousands parse")
    check(!ReportIntegrityService.prefersLetterPaper(locale: Locale(identifier: "de_DE")), "DE Vermieter", "A4 paper")
    check(ReportIntegrityService.buildHandoverShareMessage(inspection: i, owner: s.owner, locale: Locale(identifier: "de_DE")).contains("Wohnungsübergabeprotokoll"), "DE Vermieter", "DE msg")
    pass("User 3 - DE Vermieter (Munich)", "EUR 2.400,00 + A4 + Wohnungsübergabeprotokoll msg")
}

// 4. FR Propriétaire (État des lieux)
do {
    let i = Inspection(reportNumber: "LS-2026-0004", propertyAddress: "18 Rue Victor", securityDeposit: 1200, currencyCode: "EUR")
    check(!ReportIntegrityService.prefersLetterPaper(locale: Locale(identifier: "fr_FR")), "FR Proprietaire", "A4")
    check(ReportIntegrityService.buildHandoverShareMessage(inspection: i, owner: OwnerProfile(), locale: Locale(identifier: "fr_FR")).contains("état des lieux"), "FR Proprietaire", "FR msg")
    pass("User 4 - FR Proprietaire (Lyon)", "A4 + État des lieux share message")
}

// 5. UK Landlord (GBP + A4)
do {
    let i = Inspection(reportNumber: "LS-2026-0005", propertyAddress: "14 Baker St", securityDeposit: 1600, currencyCode: "GBP", rooms: [RoomItem(title: "Hall", estimatedDeduction: 150)])
    check(!ReportIntegrityService.prefersLetterPaper(locale: Locale(identifier: "en_GB")), "UK Landlord", "A4")
    check(i.estimatedDepositRefund == 1450, "UK Landlord", "refund math")
    pass("User 5 - UK Landlord (London)", "GBP refund math + A4 paper")
}

// 6. ES Propietario (Letter MX + ES msg)
do {
    let i = Inspection(reportNumber: "LS-2026-0006", propertyAddress: "Av Reforma 88", securityDeposit: 15000, currencyCode: "MXN")
    check(ReportIntegrityService.prefersLetterPaper(locale: Locale(identifier: "es_MX")), "ES Propietario", "Letter")
    check(ReportIntegrityService.buildHandoverShareMessage(inspection: i, owner: OwnerProfile(), locale: Locale(identifier: "es_MX")).contains("Sello SHA-256"), "ES Propietario", "ES msg")
    pass("User 6 - ES Propietario (CDMX)", "Letter paper + ES SHA-256 message")
}

// 7. Airbnb Host (Tamper detection + CSV)
do {
    var i = Inspection(reportNumber: "LS-2026-0007", propertyAddress: "Beach Loft", propertyType: .airbnb, securityDeposit: 500, rooms: [RoomItem(title: "Living", condition: .good)])
    let h1 = ReportIntegrityService.generateSealHash(for: i)
    i.rooms[0].condition = .damaged
    let h2 = ReportIntegrityService.generateSealHash(for: i)
    check(h1 != h2, "Airbnb Host", "SHA-256 tamper detection")
    let csv = ReportIntegrityService.generateInspectionsCSV(inspections: [i])
    check(Array(csv.prefix(3)) == [0xEF, 0xBB, 0xBF], "Airbnb Host", "CSV BOM")
    pass("User 7 - Airbnb Host (Miami)", "SHA-256 tamper detection + Excel BOM CSV")
}

// 8. Edge/Unicode/Corrupt Backup
do {
    let s = LocalInspectionStore(baseDirectory: base.appendingPathComponent("p8"))
    _ = s.createInspection(propertyAddress: "Müllerstraße 9", tenantName: "José 🌟", securityDeposit: 1900)
    check(s.searchInspections(query: "muller").count == 1, "Edge", "diacritic search")
    var threw = false
    do { try s.importBackupJSON(Data("invalid".utf8)) } catch { threw = true }
    check(threw && s.inspections.count == 1, "Edge", "corrupt backup safe")
    check(!s.recordSuccessfulExport() && s.recordSuccessfulExport() && !s.recordSuccessfulExport(), "Edge", "review trigger once")
    pass("User 8 - Stress Tester", "Unicode search + corrupt backup safety + review trigger")
}

print("SCORE: \(passed)/8 user personas PASSED")
EOF

swiftc -sdk "$SDK" $(find Sources/LeaseKit -name '*.swift') /tmp/main.swift -o /tmp/ls_persona_runner
/tmp/ls_persona_runner
rm -f /tmp/main.swift /tmp/ls_persona_runner
