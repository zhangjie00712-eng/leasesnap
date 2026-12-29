import Foundation
import SwiftUI
import UIKit

@MainActor
final class LeaseEnvironment: ObservableObject {
    let store = LocalInspectionStore()
    let imageStore = ImageStorageService()
    let locationService = LocationService()
    let storeKit = StoreKitManager()

    @Published var inspections: [Inspection] = []
    @Published var owner: OwnerProfile = OwnerProfile() {
        didSet {
            store.owner = owner
            persist()
        }
    }
    @Published var watermarkConfig: WatermarkConfig = WatermarkConfig() {
        didSet {
            store.watermarkConfig = watermarkConfig
            persist()
        }
    }
    @Published var hasCompletedOnboarding: Bool = false
    @Published var isPro: Bool = false
    @Published var activePaywallTrigger: LeaseProFeature? = nil
    @Published var shouldRequestReview: Bool = false
    @Published var lastErrorMessage: String? = nil

    var dashboardSummary: DepositDashboardSummary {
        store.dashboardSummary()
    }

    init() {
        do {
            try store.load()
        } catch {
            lastErrorMessage = error.localizedDescription
        }
        syncFromStore()

        Task {
            await storeKit.bootstrap { [weak self] entitled in
                self?.isPro = entitled
            }
        }
    }

    private func syncFromStore() {
        inspections = store.inspections
        owner = store.owner
        watermarkConfig = store.watermarkConfig
        hasCompletedOnboarding = store.hasCompletedOnboarding
    }

    func persist() {
        do {
            try store.save()
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    func completeOnboarding() {
        hasCompletedOnboarding = true
        store.hasCompletedOnboarding = true
        persist()
    }

    func replayOnboarding() {
        hasCompletedOnboarding = false
        store.hasCompletedOnboarding = false
        persist()
    }

    func selectRoleAndProperty(role: OwnerRole, propertyType: PropertyType) {
        owner.defaultRole = role
        owner.defaultPropertyType = propertyType
        persist()
    }

    func canCreateNewInspectionOrShowPaywall() -> Bool {
        if LeasePaywallPolicy.canCreateInspection(existing: inspections, isPro: isPro) {
            return true
        }
        activePaywallTrigger = .unlimitedProperties
        return false
    }

    func requestProFeature(_ feature: LeaseProFeature) -> Bool {
        if LeasePaywallPolicy.isFeatureAllowed(feature, isPro: isPro) {
            return true
        }
        activePaywallTrigger = feature
        return false
    }

    @discardableResult
    func createInspection(
        propertyAddress: String,
        unitLabel: String,
        propertyType: PropertyType,
        phase: InspectionPhase,
        leaseDate: Date,
        landlordName: String,
        tenantName: String,
        securityDeposit: Decimal
    ) -> Inspection {
        let created = store.createInspection(
            propertyAddress: propertyAddress,
            unitLabel: unitLabel,
            propertyType: propertyType,
            phase: phase,
            leaseDate: leaseDate,
            landlordName: landlordName,
            tenantName: tenantName,
            securityDeposit: securityDeposit
        )
        inspections = store.inspections
        persist()
        return created
    }

    func updateInspection(_ updated: Inspection) {
        store.updateInspection(updated)
        inspections = store.inspections
        persist()
    }

    func deleteInspection(id: UUID) {
        if let target = inspections.first(where: { $0.id == id }) {
            for room in target.rooms {
                imageStore.deleteMedia(filename: room.moveInPhoto?.filename)
                imageStore.deleteMedia(filename: room.moveOutPhoto?.filename)
            }
            for meter in target.meters {
                imageStore.deleteMedia(filename: meter.photoFilename)
            }
            imageStore.deleteMedia(filename: target.landlordSignature?.filename)
            imageStore.deleteMedia(filename: target.tenantSignature?.filename)
        }
        store.deleteInspection(id: id)
        inspections = store.inspections
        persist()
    }

    @discardableResult
    func startMoveOut(from source: Inspection) -> Inspection {
        let next = store.startMoveOut(from: source)
        inspections = store.inspections
        persist()
        return next
    }

    @discardableResult
    func loadSampleInspection() -> Inspection {
        if let existing = inspections.first(where: { $0.isSample }) {
            return existing
        }

        let now = Date()
        var sample = store.createInspection(
            propertyAddress: "742 Oak Street",
            unitLabel: "Unit 4B",
            propertyType: .apartment,
            phase: .moveIn,
            leaseDate: now,
            landlordName: "Alex Rivera",
            tenantName: "Jordan Lee",
            securityDeposit: Decimal(2200),
            currencyCode: owner.defaultCurrencyCode,
            isSample: true,
            createdAt: now
        )

        let kitchenIn = bundledSampleImage(name: "SampleKitchenMoveIn")
        let kitchenOut = bundledSampleImage(name: "SampleKitchenMoveOut")
        let floorIn = bundledSampleImage(name: "SampleFloorMoveIn")
        let meterImg = bundledSampleImage(name: "SampleMeter")

        let kInFile = try? imageStore.saveJPEG(kitchenIn, quality: 0.85)
        let kOutFile = try? imageStore.saveJPEG(kitchenOut, quality: 0.85)
        let fInFile = try? imageStore.saveJPEG(floorIn, quality: 0.85)
        let mFile = try? imageStore.saveJPEG(meterImg, quality: 0.85)

        let scuffNote = DamageAnnotation(
            kind: .circle,
            start: NormalizedPoint(x: 0.34, y: 0.44),
            end: NormalizedPoint(x: 0.66, y: 0.72),
            colorHex: "#DC2626",
            note: "Pre-existing scuff"
        )

        let addr = "742 Oak St, Austin TX"
        sample.rooms = [
            RoomItem(
                title: "Kitchen & Appliances",
                condition: .good,
                notes: "Oven & stovetop verified clean at handover.",
                moveInPhoto: kInFile.map { InspectionPhoto(filename: $0, capturedAt: now.addingTimeInterval(-3600), latitude: 30.2672, longitude: -97.7431, addressLabel: addr) },
                moveOutPhoto: kOutFile.map { InspectionPhoto(filename: $0, capturedAt: now, latitude: 30.2672, longitude: -97.7431, addressLabel: addr) }
            ),
            RoomItem(
                title: "Living Room Floor",
                condition: .fair,
                notes: "Minor existing scuff near baseboard documented.",
                moveInPhoto: fInFile.map { InspectionPhoto(filename: $0, capturedAt: now.addingTimeInterval(-1800), latitude: 30.2672, longitude: -97.7431, addressLabel: addr, annotations: [scuffNote]) },
                moveOutPhoto: nil
            ),
            RoomItem(
                title: "Bedroom",
                condition: .good,
                notes: "Walls & closet door intact."
            )
        ]

        sample.meters = [
            UtilityMeter(kind: .electricity, meterNumber: "EL-48215", reading: "048215", unit: "kWh", photoFilename: mFile, recordedAt: now),
            UtilityMeter(kind: .water, meterNumber: "WA-10942", reading: "142.6", unit: "m³", recordedAt: now),
            UtilityMeter(kind: .gas, meterNumber: "GA-8831", reading: "884.1", unit: "m³", recordedAt: now),
            UtilityMeter(kind: .heating, meterNumber: "HT-204", reading: "0.0", unit: "kWh", recordedAt: now)
        ]

        sample.keys = [
            KeyEntry(label: "Main Entry", count: 2, note: "Brass deadbolt"),
            KeyEntry(label: "Mailbox", count: 1, note: "#4B"),
            KeyEntry(label: "Building Fob", count: 2, note: "RFID tag")
        ]

        sample.sealHash = ReportIntegrityService.generateSealHash(for: sample)
        store.updateInspection(sample)
        inspections = store.inspections
        persist()
        return sample
    }

    func recordExportAndMaybePromptReview() {
        if store.recordSuccessfulExport() {
            shouldRequestReview = true
        }
        persist()
    }

    func exportBackupFileURL() -> URL? {
        guard let data = try? store.exportBackupJSON() else { return nil }
        let df = DateFormatter()
        df.dateFormat = "yyyyMMdd-HHmm"
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("LeaseSnap-Backup-\(df.string(from: Date())).json")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    func exportCSVFileURL() -> URL? {
        let data = ReportIntegrityService.generateInspectionsCSV(inspections: inspections)
        let df = DateFormatter()
        df.dateFormat = "yyyyMMdd"
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("LeaseSnap-Deposits-\(df.string(from: Date())).csv")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    func importBackup(from url: URL) throws {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        let data = try Data(contentsOf: url)
        try store.importBackupJSON(data)
        syncFromStore()
        persist()
    }

    private func bundledSampleImage(name: String) -> UIImage {
        if let img = UIImage(named: name) { return img }
        let size = CGSize(width: 900, height: 675)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            UIColor(hexString: "#E2E8F0").setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 36, weight: .bold),
                .foregroundColor: UIColor(hexString: "#0F766E")
            ]
            NSString(string: name).draw(at: CGPoint(x: 48, y: 310), withAttributes: attrs)
        }
    }
}
