import Foundation

public enum PropertyType: String, Codable, CaseIterable, Identifiable {
    case apartment
    case house
    case airbnb
    case studio
    case room
    case commercial

    public var id: String { rawValue }

    public var localizationKey: String {
        "property.\(rawValue)"
    }

    public var sfSymbolName: String {
        switch self {
        case .apartment: return "building.2.fill"
        case .house: return "house.fill"
        case .airbnb: return "bed.double.fill"
        case .studio: return "door.left.hand.open"
        case .room: return "key.fill"
        case .commercial: return "storefront.fill"
        }
    }

    public var defaultRooms: [String] {
        switch self {
        case .apartment:
            return ["Living Room", "Kitchen", "Bedroom", "Bathroom", "Hallway & Entry"]
        case .house:
            return ["Living Room", "Kitchen", "Master Bedroom", "Bathroom", "Exterior & Garage"]
        case .airbnb:
            return ["Living Room", "Kitchen", "Bedroom", "Bathroom", "Patio / Balcony"]
        case .studio:
            return ["Main Living Area", "Kitchenette", "Bathroom", "Entry & Closet"]
        case .room:
            return ["Bedroom", "Shared Bathroom", "Closet & Desk", "Door & Window"]
        case .commercial:
            return ["Main Floor", "Office Area", "Restroom", "Storefront & Entry"]
        }
    }
}

public enum OwnerRole: String, Codable, CaseIterable, Identifiable {
    case landlord
    case tenant
    case host

    public var id: String { rawValue }

    public var localizationKey: String {
        "role.\(rawValue)"
    }

    public var sfSymbolName: String {
        switch self {
        case .landlord: return "building.columns.fill"
        case .tenant: return "person.badge.shield.checkmark.fill"
        case .host: return "key.horizontal.fill"
        }
    }
}

public enum InspectionPhase: String, Codable, CaseIterable, Identifiable {
    case moveIn
    case moveOut
    case periodic

    public var id: String { rawValue }

    public var localizationKey: String {
        "phase.\(rawValue)"
    }
}

public enum ConditionRating: String, Codable, CaseIterable, Identifiable {
    case good
    case fair
    case damaged
    case notApplicable

    public var id: String { rawValue }

    public var localizationKey: String {
        "condition.\(rawValue)"
    }
}

public enum MeterKind: String, Codable, CaseIterable, Identifiable {
    case electricity
    case water
    case gas
    case heating

    public var id: String { rawValue }

    public var localizationKey: String {
        "meter.\(rawValue)"
    }

    public var defaultUnit: String {
        switch self {
        case .electricity: return "kWh"
        case .water: return "m³"
        case .gas: return "m³"
        case .heating: return "kWh"
        }
    }

    public var sfSymbolName: String {
        switch self {
        case .electricity: return "bolt.fill"
        case .water: return "drop.fill"
        case .gas: return "flame.fill"
        case .heating: return "thermometer.medium"
        }
    }
}

public struct NormalizedPoint: Codable, Hashable {
    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

public enum DamageAnnotationKind: String, Codable, CaseIterable {
    case circle
    case arrow
}

public struct DamageAnnotation: Codable, Hashable, Identifiable {
    public var id: UUID
    public var kind: DamageAnnotationKind
    public var start: NormalizedPoint
    public var end: NormalizedPoint
    public var colorHex: String
    public var note: String

    public init(
        id: UUID = UUID(),
        kind: DamageAnnotationKind,
        start: NormalizedPoint,
        end: NormalizedPoint,
        colorHex: String = "#DC2626",
        note: String = ""
    ) {
        self.id = id
        self.kind = kind
        self.start = start
        self.end = end
        self.colorHex = colorHex
        self.note = note
    }
}

public struct InspectionPhoto: Codable, Hashable, Identifiable {
    public var id: UUID
    public var filename: String
    public var capturedAt: Date
    public var latitude: Double?
    public var longitude: Double?
    public var addressLabel: String?
    public var annotations: [DamageAnnotation]

    public init(
        id: UUID = UUID(),
        filename: String,
        capturedAt: Date = Date(),
        latitude: Double? = nil,
        longitude: Double? = nil,
        addressLabel: String? = nil,
        annotations: [DamageAnnotation] = []
    ) {
        self.id = id
        self.filename = filename
        self.capturedAt = capturedAt
        self.latitude = latitude
        self.longitude = longitude
        self.addressLabel = addressLabel
        self.annotations = annotations
    }
}

public struct RoomItem: Codable, Hashable, Identifiable {
    public var id: UUID
    public var title: String
    public var condition: ConditionRating
    public var notes: String
    public var moveInPhoto: InspectionPhoto?
    public var moveOutPhoto: InspectionPhoto?
    public var estimatedDeduction: Decimal

    public init(
        id: UUID = UUID(),
        title: String,
        condition: ConditionRating = .good,
        notes: String = "",
        moveInPhoto: InspectionPhoto? = nil,
        moveOutPhoto: InspectionPhoto? = nil,
        estimatedDeduction: Decimal = 0
    ) {
        self.id = id
        self.title = title
        self.condition = condition
        self.notes = notes
        self.moveInPhoto = moveInPhoto
        self.moveOutPhoto = moveOutPhoto
        self.estimatedDeduction = estimatedDeduction
    }

    public var isPaired: Bool {
        moveInPhoto != nil && moveOutPhoto != nil
    }
}

public struct UtilityMeter: Codable, Hashable, Identifiable {
    public var id: UUID
    public var kind: MeterKind
    public var meterNumber: String
    public var reading: String
    public var unit: String
    public var photoFilename: String?
    public var recordedAt: Date?

    public init(
        id: UUID = UUID(),
        kind: MeterKind,
        meterNumber: String = "",
        reading: String = "",
        unit: String? = nil,
        photoFilename: String? = nil,
        recordedAt: Date? = nil
    ) {
        self.id = id
        self.kind = kind
        self.meterNumber = meterNumber
        self.reading = reading
        self.unit = unit ?? kind.defaultUnit
        self.photoFilename = photoFilename
        self.recordedAt = recordedAt
    }
}

public struct KeyEntry: Codable, Hashable, Identifiable {
    public var id: UUID
    public var label: String
    public var count: Int
    public var note: String

    public init(id: UUID = UUID(), label: String, count: Int = 1, note: String = "") {
        self.id = id
        self.label = label
        self.count = count
        self.note = note
    }
}

public struct SignatureRecord: Codable, Hashable {
    public var signerName: String
    public var filename: String
    public var signedAt: Date

    public init(signerName: String, filename: String, signedAt: Date = Date()) {
        self.signerName = signerName
        self.filename = filename
        self.signedAt = signedAt
    }
}

public struct Inspection: Codable, Hashable, Identifiable {
    public var id: UUID
    public var reportNumber: String
    public var propertyAddress: String
    public var unitLabel: String
    public var propertyType: PropertyType
    public var phase: InspectionPhase
    public var leaseDate: Date
    public var landlordName: String
    public var tenantName: String
    public var securityDeposit: Decimal
    public var currencyCode: String
    public var rooms: [RoomItem]
    public var meters: [UtilityMeter]
    public var keys: [KeyEntry]
    public var generalNotes: String
    public var landlordSignature: SignatureRecord?
    public var tenantSignature: SignatureRecord?
    public var sealHash: String?
    public var createdAt: Date
    public var updatedAt: Date
    public var isSample: Bool

    public init(
        id: UUID = UUID(),
        reportNumber: String,
        propertyAddress: String,
        unitLabel: String = "",
        propertyType: PropertyType = .apartment,
        phase: InspectionPhase = .moveIn,
        leaseDate: Date = Date(),
        landlordName: String = "",
        tenantName: String = "",
        securityDeposit: Decimal = 0,
        currencyCode: String = "USD",
        rooms: [RoomItem] = [],
        meters: [UtilityMeter] = [],
        keys: [KeyEntry] = [],
        generalNotes: String = "",
        landlordSignature: SignatureRecord? = nil,
        tenantSignature: SignatureRecord? = nil,
        sealHash: String? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        isSample: Bool = false
    ) {
        self.id = id
        self.reportNumber = reportNumber
        self.propertyAddress = propertyAddress
        self.unitLabel = unitLabel
        self.propertyType = propertyType
        self.phase = phase
        self.leaseDate = leaseDate
        self.landlordName = landlordName
        self.tenantName = tenantName
        self.securityDeposit = securityDeposit
        self.currencyCode = currencyCode
        self.rooms = rooms
        self.meters = meters
        self.keys = keys
        self.generalNotes = generalNotes
        self.landlordSignature = landlordSignature
        self.tenantSignature = tenantSignature
        self.sealHash = sealHash
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.isSample = isSample
    }

    public var displayTitle: String {
        if unitLabel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return propertyAddress
        }
        return "\(propertyAddress) · \(unitLabel)"
    }

    public var missingMoveOutCount: Int {
        rooms.filter { $0.moveInPhoto != nil && $0.moveOutPhoto == nil }.count
    }

    public var pairedRoomCount: Int {
        rooms.filter(\.isPaired).count
    }

    public var damagedRoomCount: Int {
        rooms.filter { $0.condition == .damaged }.count
    }

    public var totalKeysCount: Int {
        keys.reduce(0) { $0 + max(0, $1.count) }
    }

    public var totalDeductions: Decimal {
        let sum = rooms.reduce(Decimal(0)) { acc, item in
            acc + max(Decimal(0), item.estimatedDeduction)
        }
        return ReportIntegrityService.roundedCurrency(sum)
    }

    public var estimatedDepositRefund: Decimal {
        let diff = max(Decimal(0), securityDeposit - totalDeductions)
        return ReportIntegrityService.roundedCurrency(diff)
    }

    public var isDualSigned: Bool {
        landlordSignature != nil && tenantSignature != nil
    }
}

public struct WatermarkConfig: Codable, Hashable {
    public var showTimestamp: Bool
    public var showLocation: Bool
    public var showPhaseBadge: Bool
    public var dateFormatStyle: String
    public var use24HourClock: Bool

    public init(
        showTimestamp: Bool = true,
        showLocation: Bool = true,
        showPhaseBadge: Bool = true,
        dateFormatStyle: String = "yyyy-MM-dd",
        use24HourClock: Bool = true
    ) {
        self.showTimestamp = showTimestamp
        self.showLocation = showLocation
        self.showPhaseBadge = showPhaseBadge
        self.dateFormatStyle = dateFormatStyle
        self.use24HourClock = use24HourClock
    }
}

public struct OwnerProfile: Codable, Hashable {
    public var displayName: String
    public var companyName: String
    public var phone: String
    public var email: String
    public var logoFilename: String?
    public var defaultCurrencyCode: String
    public var defaultRole: OwnerRole
    public var defaultPropertyType: PropertyType

    public init(
        displayName: String = "",
        companyName: String = "",
        phone: String = "",
        email: String = "",
        logoFilename: String? = nil,
        defaultCurrencyCode: String = "USD",
        defaultRole: OwnerRole = .landlord,
        defaultPropertyType: PropertyType = .apartment
    ) {
        self.displayName = displayName
        self.companyName = companyName
        self.phone = phone
        self.email = email
        self.logoFilename = logoFilename
        self.defaultCurrencyCode = defaultCurrencyCode
        self.defaultRole = defaultRole
        self.defaultPropertyType = defaultPropertyType
    }
}

public struct DepositDashboardSummary: Hashable {
    public var totalProtectedDeposits: Decimal
    public var realPropertiesCount: Int
    public var dualSignedCount: Int
    public var totalFlaggedDamages: Int

    public init(
        totalProtectedDeposits: Decimal,
        realPropertiesCount: Int,
        dualSignedCount: Int,
        totalFlaggedDamages: Int
    ) {
        self.totalProtectedDeposits = totalProtectedDeposits
        self.realPropertiesCount = realPropertiesCount
        self.dualSignedCount = dualSignedCount
        self.totalFlaggedDamages = totalFlaggedDamages
    }
}
