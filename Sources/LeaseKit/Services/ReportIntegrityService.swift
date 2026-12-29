import CryptoKit
import Foundation

public enum ReportIntegrityService {
    public static func roundedCurrency(_ value: Decimal) -> Decimal {
        var input = value
        var output = Decimal()
        NSDecimalRound(&output, &input, 2, .plain)
        return output
    }

    public static func formatMoney(_ value: Decimal, currencyCode: String, locale: Locale = .current) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currencyCode
        formatter.locale = locale
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        return formatter.string(from: NSDecimalNumber(decimal: roundedCurrency(value))) ?? "\(currencyCode) \(value)"
    }

    public static func parseLocalizedDecimal(_ raw: String) -> Decimal? {
        let filtered = raw.filter { $0.isNumber || $0 == "." || $0 == "," || $0 == "-" }
        guard !filtered.isEmpty else { return nil }
        var normalized = filtered
        if normalized.contains(".") && normalized.contains(",") {
            if let lastDot = normalized.lastIndex(of: "."), let lastComma = normalized.lastIndex(of: ",") {
                if lastComma > lastDot {
                    normalized = normalized.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")
                } else {
                    normalized = normalized.replacingOccurrences(of: ",", with: "")
                }
            }
        } else if normalized.contains(",") {
            let parts = normalized.split(separator: ",")
            if parts.count == 2 && parts[1].count <= 2 {
                normalized = normalized.replacingOccurrences(of: ",", with: ".")
            } else {
                normalized = normalized.replacingOccurrences(of: ",", with: "")
            }
        }
        return Decimal(string: normalized)
    }

    public static func prefersLetterPaper(locale: Locale = .current) -> Bool {
        let region: String
        if #available(iOS 16, macOS 13, *) {
            region = locale.region?.identifier.uppercased() ?? "US"
        } else {
            region = locale.regionCode?.uppercased() ?? "US"
        }
        return ["US", "CA", "MX"].contains(region)
    }

    public static func formatCoordinates(lat: Double, lon: Double) -> String {
        String(format: "%.5f, %.5f", lat, lon)
    }

    /// Deterministic SHA-256 tamper-evident fingerprint across report identity, condition ratings,
    /// meter readings, keys, photo timestamps/filenames, deductions, and signature records.
    public static func generateSealHash(for inspection: Inspection) -> String {
        var parts: [String] = [
            inspection.reportNumber,
            inspection.propertyAddress,
            inspection.unitLabel,
            inspection.phase.rawValue,
            String(Int(inspection.leaseDate.timeIntervalSince1970)),
            inspection.landlordName,
            inspection.tenantName,
            "\(roundedCurrency(inspection.securityDeposit))",
            inspection.currencyCode
        ]

        for room in inspection.rooms.sorted(by: { $0.id.uuidString < $1.id.uuidString }) {
            let inMeta = room.moveInPhoto.map { "\($0.filename)|\($0.capturedAt.timeIntervalSince1970.rounded())|\($0.annotations.count)" } ?? "none"
            let outMeta = room.moveOutPhoto.map { "\($0.filename)|\($0.capturedAt.timeIntervalSince1970.rounded())|\($0.annotations.count)" } ?? "none"
            parts.append("R:\(room.title)|\(room.condition.rawValue)|\(room.notes)|\(roundedCurrency(room.estimatedDeduction))|\(inMeta)|\(outMeta)")
        }

        for meter in inspection.meters.sorted(by: { $0.id.uuidString < $1.id.uuidString }) {
            parts.append("M:\(meter.kind.rawValue)|\(meter.meterNumber)|\(meter.reading)|\(meter.unit)|\(meter.photoFilename ?? "")")
        }

        for key in inspection.keys.sorted(by: { $0.id.uuidString < $1.id.uuidString }) {
            parts.append("K:\(key.label)|\(key.count)|\(key.note)")
        }

        if let ls = inspection.landlordSignature {
            parts.append("SL:\(ls.signerName)|\(ls.filename)|\(Int(ls.signedAt.timeIntervalSince1970))")
        }
        if let ts = inspection.tenantSignature {
            parts.append("ST:\(ts.signerName)|\(ts.filename)|\(Int(ts.signedAt.timeIntervalSince1970))")
        }

        let digest = SHA256.hash(data: Data(parts.joined(separator: "\n").utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    public static func shortSealDisplay(_ hash: String) -> String {
        let upper = hash.uppercased()
        guard upper.count >= 16 else { return upper }
        return "\(upper.prefix(8))-\(upper.suffix(8))"
    }

    public static func buildHandoverShareMessage(
        inspection: Inspection,
        owner: OwnerProfile,
        locale: Locale = .current
    ) -> String {
        let lang = locale.language.languageCode?.identifier ?? "en"
        let seal = shortSealDisplay(inspection.sealHash ?? generateSealHash(for: inspection))
        let refund = formatMoney(inspection.estimatedDepositRefund, currencyCode: inspection.currencyCode, locale: locale)
        let sender = owner.companyName.isEmpty ? owner.displayName : owner.companyName

        switch lang {
        case "de":
            return "Hallo,\nanbei das Wohnungsübergabeprotokoll \(inspection.reportNumber) für \(inspection.displayTitle).\nKaution Rückzahlung (geschätzt): \(refund)\nSHA-256 Siegel: \(seal)\(sender.isEmpty ? "" : "\n— \(sender)")"
        case "es":
            return "Hola,\nadjunto el reporte de inspección \(inspection.reportNumber) para \(inspection.displayTitle).\nReembolso estimado del depósito: \(refund)\nSello SHA-256: \(seal)\(sender.isEmpty ? "" : "\n— \(sender)")"
        case "fr":
            return "Bonjour,\nveuillez trouver ci-joint l'état des lieux \(inspection.reportNumber) pour \(inspection.displayTitle).\nRestitution estimée du dépôt : \(refund)\nSceau SHA-256 : \(seal)\(sender.isEmpty ? "" : "\n— \(sender)")"
        default:
            return "Hi,\nAttached is the inspection report \(inspection.reportNumber) for \(inspection.displayTitle).\nEstimated deposit refund: \(refund)\nSHA-256 seal: \(seal)\(sender.isEmpty ? "" : "\n— \(sender)")"
        }
    }

    public static func generateInspectionsCSV(inspections: [Inspection]) -> Data {
        let dateFmt = ISO8601DateFormatter()
        dateFmt.formatOptions = [.withFullDate]
        var rows: [String] = [
            "Report #,Date,Property,Phase,Type,Landlord,Tenant,Deposit,Deductions,Est. Refund,Currency,Rooms,Damaged,Keys,Dual Signed,SHA-256"
        ]

        for item in inspections where !item.isSample {
            let seal = shortSealDisplay(item.sealHash ?? generateSealHash(for: item))
            let fields = [
                item.reportNumber,
                dateFmt.string(from: item.leaseDate),
                item.displayTitle,
                item.phase.rawValue,
                item.propertyType.rawValue,
                item.landlordName,
                item.tenantName,
                String(format: "%.2f", NSDecimalNumber(decimal: roundedCurrency(item.securityDeposit)).doubleValue),
                String(format: "%.2f", NSDecimalNumber(decimal: item.totalDeductions).doubleValue),
                String(format: "%.2f", NSDecimalNumber(decimal: item.estimatedDepositRefund).doubleValue),
                item.currencyCode,
                "\(item.rooms.count)",
                "\(item.damagedRoomCount)",
                "\(item.totalKeysCount)",
                item.isDualSigned ? "YES" : "NO",
                seal
            ]
            rows.append(fields.map(escapeCSV).joined(separator: ","))
        }

        let bom = Data([0xEF, 0xBB, 0xBF])
        let body = Data((rows.joined(separator: "\n") + "\n").utf8)
        return bom + body
    }

    private static func escapeCSV(_ value: String) -> String {
        var sanitized = value
        if let first = sanitized.first, ["=", "+", "-", "@", "\t", "\r"].contains(first) {
            sanitized = "'" + sanitized
        }
        let escaped = sanitized.replacingOccurrences(of: "\"", with: "\"\"")
        if escaped.contains(",") || escaped.contains("\"") || escaped.contains("\n") {
            return "\"\(escaped)\""
        }
        return escaped
    }
}
