import UIKit

enum HandoverPDFRenderer {
    static func render(
        inspection: Inspection,
        owner: OwnerProfile,
        watermarkConfig: WatermarkConfig,
        imageStore: ImageStorageService,
        includeDeductions: Bool,
        includeMetersAndKeys: Bool,
        includeSignatures: Bool,
        includeBrandLogo: Bool
    ) throws -> URL {
        let isLetter = ReportIntegrityService.prefersLetterPaper()
        let pageSize = isLetter ? CGSize(width: 612, height: 792) : CGSize(width: 595, height: 842)
        let margin: CGFloat = 34
        let contentW = pageSize.width - margin * 2
        let seal = ReportIntegrityService.generateSealHash(for: inspection)
        let shortSeal = ReportIntegrityService.shortSealDisplay(seal)

        let df = DateFormatter()
        df.dateStyle = .medium
        df.timeStyle = .none

        let accentColor = UIColor(hexString: "#0F766E")
        let inkColor = UIColor(hexString: "#0F172A")
        let mutedColor = UIColor(hexString: "#475569")
        let borderColor = UIColor(hexString: "#CBD5E1")
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(origin: .zero, size: pageSize))

        let data = renderer.pdfData { pdfCtx in
            var pageNum = 0
            var y: CGFloat = 0

            func drawFooter() {
                let fy = pageSize.height - 26
                UIColor(hexString: "#E2E8F0").setFill()
                UIRectFill(CGRect(x: margin, y: fy - 5, width: contentW, height: 0.7))
                let left = "SHA-256: \(shortSeal)  •  \(inspection.reportNumber)"
                let right = "Page \(pageNum)"
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.monospacedSystemFont(ofSize: 7.5, weight: .medium),
                    .foregroundColor: mutedColor
                ]
                (left as NSString).draw(at: CGPoint(x: margin, y: fy), withAttributes: attrs)
                let rw = (right as NSString).size(withAttributes: attrs).width
                (right as NSString).draw(at: CGPoint(x: pageSize.width - margin - rw, y: fy), withAttributes: attrs)
            }

            func startPage() {
                pdfCtx.beginPage()
                pageNum += 1
                y = margin
                drawFooter()
            }

            func ensureSpace(_ height: CGFloat) {
                if y + height > pageSize.height - 44 {
                    startPage()
                }
            }

            startPage()

            // Header bar
            var leftX = margin
            if includeBrandLogo, let logo = imageStore.loadImage(filename: owner.logoFilename) {
                logo.draw(in: CGRect(x: leftX, y: y, width: 42, height: 42))
                leftX += 52
            }
            let title = owner.companyName.isEmpty ? (owner.displayName.isEmpty ? L10n.tr("pdf.defaultTitle") : owner.displayName) : owner.companyName
            (title as NSString).draw(
                at: CGPoint(x: leftX, y: y + 2),
                withAttributes: [.font: UIFont.systemFont(ofSize: 17, weight: .heavy), .foregroundColor: inkColor]
            )
            let subtitle = "\(L10n.tr(inspection.phase.localizationKey).uppercased()) · \(df.string(from: inspection.leaseDate))"
            (subtitle as NSString).draw(
                at: CGPoint(x: leftX, y: y + 24),
                withAttributes: [.font: UIFont.systemFont(ofSize: 9.5, weight: .semibold), .foregroundColor: mutedColor]
            )

            let numAttrs: [NSAttributedString.Key: Any] = [.font: UIFont.monospacedDigitSystemFont(ofSize: 11, weight: .bold), .foregroundColor: accentColor]
            let nw = (inspection.reportNumber as NSString).size(withAttributes: numAttrs).width
            (inspection.reportNumber as NSString).draw(at: CGPoint(x: pageSize.width - margin - nw, y: y + 2), withAttributes: numAttrs)

            let sealPill = "✓ SHA-256 SEAL"
            let spAttrs: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 8, weight: .heavy), .foregroundColor: UIColor(hexString: "#15803D")]
            let spSize = (sealPill as NSString).size(withAttributes: spAttrs)
            let spRect = CGRect(x: pageSize.width - margin - spSize.width - 14, y: y + 20, width: spSize.width + 14, height: 16)
            UIColor(hexString: "#DCFCE7").setFill()
            UIBezierPath(roundedRect: spRect, cornerRadius: 8).fill()
            (sealPill as NSString).draw(at: CGPoint(x: spRect.minX + 7, y: spRect.minY + 3), withAttributes: spAttrs)

            y += 50
            accentColor.setFill()
            UIRectFill(CGRect(x: margin, y: y, width: contentW, height: 3))
            y += 14

            // Property & Deposit Summary Box
            let boxH: CGFloat = 72
            let boxRect = CGRect(x: margin, y: y, width: contentW, height: boxH)
            UIColor(hexString: "#F8FAFC").setFill()
            UIBezierPath(roundedRect: boxRect, cornerRadius: 8).fill()
            borderColor.setStroke()
            UIBezierPath(roundedRect: boxRect, cornerRadius: 8).stroke()

            let labelAttrs: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 7.5, weight: .bold), .foregroundColor: mutedColor]
            let valAttrs: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 10.5, weight: .bold), .foregroundColor: inkColor]

            (L10n.tr("pdf.property").uppercased() as NSString).draw(at: CGPoint(x: margin + 12, y: y + 10), withAttributes: labelAttrs)
            (inspection.displayTitle as NSString).draw(at: CGPoint(x: margin + 12, y: y + 21), withAttributes: valAttrs)
            let parties = "\(L10n.tr("field.landlord")): \(inspection.landlordName.isEmpty ? "—" : inspection.landlordName)   •   \(L10n.tr("field.tenant")): \(inspection.tenantName.isEmpty ? "—" : inspection.tenantName)"
            (parties as NSString).draw(
                at: CGPoint(x: margin + 12, y: y + 43),
                withAttributes: [.font: UIFont.systemFont(ofSize: 9, weight: .medium), .foregroundColor: mutedColor]
            )

            let depX = pageSize.width - margin - 170
            (L10n.tr("field.deposit").uppercased() as NSString).draw(at: CGPoint(x: depX, y: y + 10), withAttributes: labelAttrs)
            let depStr = ReportIntegrityService.formatMoney(inspection.securityDeposit, currencyCode: inspection.currencyCode)
            (depStr as NSString).draw(
                at: CGPoint(x: depX, y: y + 21),
                withAttributes: [.font: UIFont.monospacedDigitSystemFont(ofSize: 14, weight: .heavy), .foregroundColor: accentColor]
            )
            if includeDeductions && inspection.totalDeductions > 0 {
                let refundStr = "\(L10n.tr("pdf.estRefund")): \(ReportIntegrityService.formatMoney(inspection.estimatedDepositRefund, currencyCode: inspection.currencyCode))"
                (refundStr as NSString).draw(
                    at: CGPoint(x: depX, y: y + 43),
                    withAttributes: [.font: UIFont.systemFont(ofSize: 8.5, weight: .bold), .foregroundColor: inkColor]
                )
            }
            y += boxH + 16

            // Room-by-Room Photos & Condition
            (L10n.tr("pdf.roomsSection").uppercased() as NSString).draw(
                at: CGPoint(x: margin, y: y),
                withAttributes: [.font: UIFont.systemFont(ofSize: 9, weight: .heavy), .foregroundColor: mutedColor]
            )
            y += 16

            for room in inspection.rooms {
                let hasPhotos = room.moveInPhoto != nil || room.moveOutPhoto != nil
                let cardH: CGFloat = hasPhotos ? 196 : 44
                ensureSpace(cardH + 10)

                let cRect = CGRect(x: margin, y: y, width: contentW, height: cardH)
                UIColor.white.setFill()
                UIBezierPath(roundedRect: cRect, cornerRadius: 7).fill()
                borderColor.setStroke()
                UIBezierPath(roundedRect: cRect, cornerRadius: 7).stroke()

                (room.title as NSString).draw(
                    at: CGPoint(x: margin + 10, y: y + 8),
                    withAttributes: [.font: UIFont.systemFont(ofSize: 11, weight: .bold), .foregroundColor: inkColor]
                )

                let condText = L10n.tr(room.condition.localizationKey).uppercased()
                let condColor: UIColor = room.condition == .damaged ? UIColor(hexString: "#DC2626") : (room.condition == .fair ? UIColor(hexString: "#D97706") : UIColor(hexString: "#16A34A"))
                let cAttrs: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 8, weight: .heavy), .foregroundColor: condColor]
                let cw = (condText as NSString).size(withAttributes: cAttrs).width
                (condText as NSString).draw(at: CGPoint(x: pageSize.width - margin - 10 - cw, y: y + 10), withAttributes: cAttrs)

                if includeDeductions && room.estimatedDeduction > 0 {
                    let dStr = "-\(ReportIntegrityService.formatMoney(room.estimatedDeduction, currencyCode: inspection.currencyCode))"
                    let dAttrs: [NSAttributedString.Key: Any] = [.font: UIFont.monospacedDigitSystemFont(ofSize: 9, weight: .bold), .foregroundColor: UIColor(hexString: "#DC2626")]
                    let dw = (dStr as NSString).size(withAttributes: dAttrs).width
                    (dStr as NSString).draw(at: CGPoint(x: pageSize.width - margin - 22 - cw - dw, y: y + 9), withAttributes: dAttrs)
                }

                if !room.notes.isEmpty {
                    (room.notes as NSString).draw(
                        in: CGRect(x: margin + 10, y: y + 24, width: contentW - 20, height: 16),
                        withAttributes: [.font: UIFont.systemFont(ofSize: 8.5), .foregroundColor: mutedColor]
                    )
                }

                if hasPhotos {
                    let photoY = y + 42
                    let slotW = (contentW - 30) / 2
                    let slotH: CGFloat = 142

                    drawPhotoSlot(
                        rect: CGRect(x: margin + 10, y: photoY, width: slotW, height: slotH),
                        meta: room.moveInPhoto,
                        badge: L10n.tr("badge.moveIn"),
                        badgeColor: UIColor(hexString: "#334155"),
                        config: watermarkConfig,
                        imageStore: imageStore
                    )
                    drawPhotoSlot(
                        rect: CGRect(x: margin + 20 + slotW, y: photoY, width: slotW, height: slotH),
                        meta: room.moveOutPhoto,
                        badge: L10n.tr("badge.moveOut"),
                        badgeColor: accentColor,
                        config: watermarkConfig,
                        imageStore: imageStore
                    )
                }

                y += cardH + 10
            }

            // Utility Meters & Keys Section
            if includeMetersAndKeys && (!inspection.meters.isEmpty || !inspection.keys.isEmpty) {
                ensureSpace(150)
                y += 6
                (L10n.tr("pdf.metersAndKeys").uppercased() as NSString).draw(
                    at: CGPoint(x: margin, y: y),
                    withAttributes: [.font: UIFont.systemFont(ofSize: 9, weight: .heavy), .foregroundColor: mutedColor]
                )
                y += 16

                // Table header
                let headerRect = CGRect(x: margin, y: y, width: contentW, height: 22)
                inkColor.setFill()
                UIRectFill(headerRect)
                let hAttrs: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 8.5, weight: .bold), .foregroundColor: UIColor.white]
                (L10n.tr("pdf.meterCol") as NSString).draw(at: CGPoint(x: margin + 8, y: y + 5), withAttributes: hAttrs)
                (L10n.tr("pdf.meterNumCol") as NSString).draw(at: CGPoint(x: margin + 180, y: y + 5), withAttributes: hAttrs)
                (L10n.tr("pdf.readingCol") as NSString).draw(at: CGPoint(x: margin + 350, y: y + 5), withAttributes: hAttrs)
                y += 22

                for (idx, meter) in inspection.meters.enumerated() {
                    ensureSpace(22)
                    if idx % 2 == 1 {
                        UIColor(hexString: "#F8FAFC").setFill()
                        UIRectFill(CGRect(x: margin, y: y, width: contentW, height: 20))
                    }
                    let rAttrs: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 9, weight: .medium), .foregroundColor: inkColor]
                    (L10n.tr(meter.kind.localizationKey) as NSString).draw(at: CGPoint(x: margin + 8, y: y + 4), withAttributes: rAttrs)
                    ((meter.meterNumber.isEmpty ? "—" : meter.meterNumber) as NSString).draw(at: CGPoint(x: margin + 180, y: y + 4), withAttributes: rAttrs)
                    let readText = meter.reading.isEmpty ? "—" : "\(meter.reading) \(meter.unit)"
                    (readText as NSString).draw(at: CGPoint(x: margin + 350, y: y + 4), withAttributes: rAttrs)
                    y += 20
                }

                y += 10
                let keySummary = inspection.keys.map { "\($0.label): \($0.count)" }.joined(separator: "   •   ")
                ensureSpace(24)
                ("\(L10n.tr("tab.keys")): \(keySummary)" as NSString).draw(
                    in: CGRect(x: margin, y: y, width: contentW, height: 20),
                    withAttributes: [.font: UIFont.systemFont(ofSize: 9.5, weight: .semibold), .foregroundColor: inkColor]
                )
                y += 22
            }

            // Dual Signatures Block
            if includeSignatures {
                ensureSpace(115)
                y += 8
                (L10n.tr("pdf.dualSignatures").uppercased() as NSString).draw(
                    at: CGPoint(x: margin, y: y),
                    withAttributes: [.font: UIFont.systemFont(ofSize: 9, weight: .heavy), .foregroundColor: mutedColor]
                )
                y += 14
                let sigW = (contentW - 18) / 2
                drawSignatureBox(
                    rect: CGRect(x: margin, y: y, width: sigW, height: 82),
                    roleLabel: L10n.tr("field.landlord"),
                    record: inspection.landlordSignature,
                    fallbackName: inspection.landlordName,
                    imageStore: imageStore
                )
                drawSignatureBox(
                    rect: CGRect(x: margin + sigW + 18, y: y, width: sigW, height: 82),
                    roleLabel: L10n.tr("field.tenant"),
                    record: inspection.tenantSignature,
                    fallbackName: inspection.tenantName,
                    imageStore: imageStore
                )
            }
        }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("LeaseSnap-\(inspection.reportNumber).pdf")
        try data.write(to: url, options: .atomic)
        return url
    }

    private static func drawPhotoSlot(
        rect: CGRect,
        meta: InspectionPhoto?,
        badge: String,
        badgeColor: UIColor,
        config: WatermarkConfig,
        imageStore: ImageStorageService
    ) {
        UIColor(hexString: "#F1F5F9").setFill()
        UIBezierPath(roundedRect: rect, cornerRadius: 6).fill()

        guard let meta = meta, let raw = imageStore.loadImage(filename: meta.filename) else {
            let txt = L10n.tr("pdf.noPhoto")
            let attrs: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 9, weight: .medium), .foregroundColor: UIColor(hexString: "#94A3B8")]
            let s = (txt as NSString).size(withAttributes: attrs)
            (txt as NSString).draw(at: CGPoint(x: rect.midX - s.width / 2, y: rect.midY - s.height / 2), withAttributes: attrs)
            return
        }

        let stamped = WatermarkRenderer.render(baseImage: raw, badgeTitle: badge, badgeColor: badgeColor, meta: meta, config: config)
        let imgSize = stamped.size
        let scale = max(rect.width / imgSize.width, rect.height / imgSize.height)
        let drawW = imgSize.width * scale
        let drawH = imgSize.height * scale
        let drawRect = CGRect(x: rect.midX - drawW / 2, y: rect.midY - drawH / 2, width: drawW, height: drawH)

        let ctx = UIGraphicsGetCurrentContext()
        ctx?.saveGState()
        UIBezierPath(roundedRect: rect, cornerRadius: 6).addClip()
        stamped.draw(in: drawRect)
        ctx?.restoreGState()
    }

    private static func drawSignatureBox(
        rect: CGRect,
        roleLabel: String,
        record: SignatureRecord?,
        fallbackName: String,
        imageStore: ImageStorageService
    ) {
        UIColor(hexString: "#F8FAFC").setFill()
        UIBezierPath(roundedRect: rect, cornerRadius: 8).fill()
        UIColor(hexString: "#CBD5E1").setStroke()
        UIBezierPath(roundedRect: rect, cornerRadius: 8).stroke()

        (roleLabel.uppercased() as NSString).draw(
            at: CGPoint(x: rect.minX + 10, y: rect.minY + 7),
            withAttributes: [.font: UIFont.systemFont(ofSize: 7.5, weight: .bold), .foregroundColor: UIColor(hexString: "#475569")]
        )

        if let record = record, let img = imageStore.loadImage(filename: record.filename) {
            img.draw(in: CGRect(x: rect.minX + 10, y: rect.minY + 20, width: rect.width - 20, height: 36))
            let df = DateFormatter()
            df.dateStyle = .short
            df.timeStyle = .short
            ("\(record.signerName) • \(df.string(from: record.signedAt))" as NSString).draw(
                at: CGPoint(x: rect.minX + 10, y: rect.maxY - 17),
                withAttributes: [.font: UIFont.systemFont(ofSize: 7.5, weight: .semibold), .foregroundColor: UIColor(hexString: "#0F172A")]
            )
        } else {
            UIColor(hexString: "#CBD5E1").setFill()
            UIRectFill(CGRect(x: rect.minX + 10, y: rect.maxY - 24, width: rect.width - 20, height: 0.8))
            ((fallbackName.isEmpty ? "____________________" : fallbackName) as NSString).draw(
                at: CGPoint(x: rect.minX + 10, y: rect.maxY - 18),
                withAttributes: [.font: UIFont.systemFont(ofSize: 8), .foregroundColor: UIColor(hexString: "#64748B")]
            )
        }
    }
}
