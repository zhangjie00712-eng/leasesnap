import Foundation

public struct LeaseStoreSnapshot: Codable {
    public var inspections: [Inspection]
    public var owner: OwnerProfile
    public var watermarkConfig: WatermarkConfig
    public var nextReportSequence: Int
    public var hasCompletedOnboarding: Bool
    public var successfulExportsCount: Int
    public var hasPromptedForReview: Bool
    public var schemaVersion: Int

    public init(
        inspections: [Inspection] = [],
        owner: OwnerProfile = OwnerProfile(),
        watermarkConfig: WatermarkConfig = WatermarkConfig(),
        nextReportSequence: Int = 1,
        hasCompletedOnboarding: Bool = false,
        successfulExportsCount: Int = 0,
        hasPromptedForReview: Bool = false,
        schemaVersion: Int = 1
    ) {
        self.inspections = inspections
        self.owner = owner
        self.watermarkConfig = watermarkConfig
        self.nextReportSequence = nextReportSequence
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.successfulExportsCount = successfulExportsCount
        self.hasPromptedForReview = hasPromptedForReview
        self.schemaVersion = schemaVersion
    }
}

public final class LocalInspectionStore {
    public let baseDirectory: URL
    public var storeFileURL: URL { baseDirectory.appendingPathComponent("store.json") }

    public private(set) var inspections: [Inspection] = []
    public var owner: OwnerProfile = OwnerProfile()
    public var watermarkConfig: WatermarkConfig = WatermarkConfig()
    public private(set) var nextReportSequence: Int = 1
    public var hasCompletedOnboarding: Bool = false
    public private(set) var successfulExportsCount: Int = 0
    public private(set) var hasPromptedForReview: Bool = false

    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public init(baseDirectory: URL? = nil) {
        if let dir = baseDirectory {
            self.baseDirectory = dir
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
            self.baseDirectory = appSupport.appendingPathComponent("LeaseSnap", isDirectory: true)
        }
        self.encoder = JSONEncoder()
        self.encoder.dateEncodingStrategy = .iso8601
        self.encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        self.decoder = JSONDecoder()
        self.decoder.dateDecodingStrategy = .iso8601
    }

    public func load() throws {
        guard FileManager.default.fileExists(atPath: storeFileURL.path) else { return }
        let data = try Data(contentsOf: storeFileURL)
        let snapshot = try decoder.decode(LeaseStoreSnapshot.self, from: data)
        self.inspections = snapshot.inspections
        self.owner = snapshot.owner
        self.watermarkConfig = snapshot.watermarkConfig
        self.nextReportSequence = max(1, snapshot.nextReportSequence)
        self.hasCompletedOnboarding = snapshot.hasCompletedOnboarding
        self.successfulExportsCount = snapshot.successfulExportsCount
        self.hasPromptedForReview = snapshot.hasPromptedForReview
    }

    public func save() throws {
        try FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
        let snapshot = LeaseStoreSnapshot(
            inspections: inspections,
            owner: owner,
            watermarkConfig: watermarkConfig,
            nextReportSequence: nextReportSequence,
            hasCompletedOnboarding: hasCompletedOnboarding,
            successfulExportsCount: successfulExportsCount,
            hasPromptedForReview: hasPromptedForReview,
            schemaVersion: 1
        )
        let data = try encoder.encode(snapshot)
        try data.write(to: storeFileURL, options: .atomic)
    }

    public func nextReportNumber(for date: Date = Date(), advance: Bool) -> String {
        let year = Calendar(identifier: .gregorian).component(.year, from: date)
        let number = String(format: "LS-%04d-%04d", year, nextReportSequence)
        if advance {
            nextReportSequence += 1
        }
        return number
    }

    @discardableResult
    public func createInspection(
        propertyAddress: String,
        unitLabel: String = "",
        propertyType: PropertyType = .apartment,
        phase: InspectionPhase = .moveIn,
        leaseDate: Date = Date(),
        landlordName: String = "",
        tenantName: String = "",
        securityDeposit: Decimal = 0,
        currencyCode: String? = nil,
        isSample: Bool = false,
        createdAt: Date = Date()
    ) -> Inspection {
        let rooms = propertyType.defaultRooms.map { RoomItem(title: $0) }
        let meters = MeterKind.allCases.map { UtilityMeter(kind: $0) }
        let keys = [
            KeyEntry(label: "Main Entry", count: 2),
            KeyEntry(label: "Mailbox", count: 1)
        ]

        let inspection = Inspection(
            reportNumber: isSample ? "LS-DEMO-0001" : nextReportNumber(for: createdAt, advance: true),
            propertyAddress: propertyAddress.trimmingCharacters(in: .whitespacesAndNewlines),
            unitLabel: unitLabel.trimmingCharacters(in: .whitespacesAndNewlines),
            propertyType: propertyType,
            phase: phase,
            leaseDate: leaseDate,
            landlordName: landlordName.trimmingCharacters(in: .whitespacesAndNewlines),
            tenantName: tenantName.trimmingCharacters(in: .whitespacesAndNewlines),
            securityDeposit: max(Decimal(0), securityDeposit),
            currencyCode: currencyCode ?? owner.defaultCurrencyCode,
            rooms: rooms,
            meters: meters,
            keys: keys,
            createdAt: createdAt,
            updatedAt: createdAt,
            isSample: isSample
        )
        inspections.insert(inspection, at: 0)
        return inspection
    }

    public func updateInspection(_ updated: Inspection) {
        guard let idx = inspections.firstIndex(where: { $0.id == updated.id }) else { return }
        var copy = updated
        copy.updatedAt = Date()
        inspections[idx] = copy
    }

    public func deleteInspection(id: UUID) {
        inspections.removeAll { $0.id == id }
    }

    /// Creates a Move-Out inspection from a Move-In record, preserving all Move-In photos
    /// as Ghost Overlay references and clearing signatures & deductions for fresh sign-off.
    @discardableResult
    public func startMoveOut(from source: Inspection, date: Date = Date()) -> Inspection {
        let clonedRooms = source.rooms.map { room in
            RoomItem(
                title: room.title,
                condition: room.condition,
                notes: "",
                moveInPhoto: room.moveInPhoto,
                moveOutPhoto: nil,
                estimatedDeduction: 0
            )
        }
        let clonedMeters = source.meters.map { meter in
            UtilityMeter(kind: meter.kind, meterNumber: meter.meterNumber, reading: "", unit: meter.unit)
        }
        let clonedKeys = source.keys.map { KeyEntry(label: $0.label, count: $0.count, note: "") }

        let moveOut = Inspection(
            reportNumber: nextReportNumber(for: date, advance: true),
            propertyAddress: source.propertyAddress,
            unitLabel: source.unitLabel,
            propertyType: source.propertyType,
            phase: .moveOut,
            leaseDate: date,
            landlordName: source.landlordName,
            tenantName: source.tenantName,
            securityDeposit: source.securityDeposit,
            currencyCode: source.currencyCode,
            rooms: clonedRooms,
            meters: clonedMeters,
            keys: clonedKeys,
            generalNotes: source.generalNotes,
            landlordSignature: nil,
            tenantSignature: nil,
            sealHash: nil,
            createdAt: date,
            updatedAt: date,
            isSample: false
        )
        inspections.insert(moveOut, at: 0)
        return moveOut
    }

    public func searchInspections(query: String, phase: InspectionPhase? = nil) -> [Inspection] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return inspections.filter { item in
            if let phase = phase, item.phase != phase {
                return false
            }
            if trimmed.isEmpty { return true }
            let haystack = "\(item.propertyAddress) \(item.unitLabel) \(item.landlordName) \(item.tenantName) \(item.reportNumber)"
            return haystack.range(of: trimmed, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }
    }

    public func dashboardSummary() -> DepositDashboardSummary {
        let real = inspections.filter { !$0.isSample }
        let totalDeposits = ReportIntegrityService.roundedCurrency(
            real.reduce(Decimal(0)) { $0 + $1.securityDeposit }
        )
        let dualSigned = real.filter(\.isDualSigned).count
        let flagged = real.reduce(0) { $0 + $1.damagedRoomCount }
        return DepositDashboardSummary(
            totalProtectedDeposits: totalDeposits,
            realPropertiesCount: real.count,
            dualSignedCount: dualSigned,
            totalFlaggedDamages: flagged
        )
    }

    @discardableResult
    public func recordSuccessfulExport() -> Bool {
        successfulExportsCount += 1
        if successfulExportsCount >= 2 && !hasPromptedForReview {
            hasPromptedForReview = true
            return true
        }
        return false
    }

    public func exportBackupJSON() throws -> Data {
        let snapshot = LeaseStoreSnapshot(
            inspections: inspections,
            owner: owner,
            watermarkConfig: watermarkConfig,
            nextReportSequence: nextReportSequence,
            hasCompletedOnboarding: hasCompletedOnboarding,
            successfulExportsCount: successfulExportsCount,
            hasPromptedForReview: hasPromptedForReview,
            schemaVersion: 1
        )
        return try encoder.encode(snapshot)
    }

    public func importBackupJSON(_ data: Data) throws {
        let snapshot = try decoder.decode(LeaseStoreSnapshot.self, from: data)
        self.inspections = snapshot.inspections
        self.owner = snapshot.owner
        self.watermarkConfig = snapshot.watermarkConfig
        self.nextReportSequence = max(1, snapshot.nextReportSequence)
        self.hasCompletedOnboarding = snapshot.hasCompletedOnboarding
        self.successfulExportsCount = snapshot.successfulExportsCount
        self.hasPromptedForReview = snapshot.hasPromptedForReview
    }
}
