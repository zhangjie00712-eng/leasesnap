import UIKit

enum WatermarkRenderer {
    static func render(
        baseImage: UIImage,
        badgeTitle: String?,
        badgeColor: UIColor,
        meta: InspectionPhoto,
        config: WatermarkConfig,
        includeAnnotations: Bool = true
    ) -> UIImage {
        let size = baseImage.size
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let shortSide = min(size.width, size.height)

        return UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            let cg = ctx.cgContext
            baseImage.draw(in: CGRect(origin: .zero, size: size))

            if includeAnnotations {
                for note in meta.annotations {
                    let s = CGPoint(x: note.start.x * size.width, y: note.start.y * size.height)
                    let e = CGPoint(x: note.end.x * size.width, y: note.end.y * size.height)
                    let strokeWidth = max(4, shortSide * 0.011)
                    cg.setStrokeColor(UIColor(hexString: note.colorHex).cgColor)
                    cg.setLineWidth(strokeWidth)
                    cg.setLineCap(.round)
                    switch note.kind {
                    case .circle:
                        let rect = CGRect(
                            x: min(s.x, e.x), y: min(s.y, e.y),
                            width: max(20, abs(e.x - s.x)),
                            height: max(20, abs(e.y - s.y))
                        )
                        cg.strokeEllipse(in: rect)
                    case .arrow:
                        cg.move(to: s)
                        cg.addLine(to: e)
                        cg.strokePath()
                        let angle = atan2(e.y - s.y, e.x - s.x)
                        let head = strokeWidth * 3.4
                        let p1 = CGPoint(x: e.x - head * cos(angle - .pi / 6), y: e.y - head * sin(angle - .pi / 6))
                        let p2 = CGPoint(x: e.x - head * cos(angle + .pi / 6), y: e.y - head * sin(angle + .pi / 6))
                        cg.move(to: e); cg.addLine(to: p1)
                        cg.move(to: e); cg.addLine(to: p2)
                        cg.strokePath()
                    }
                }
            }

            if config.showPhaseBadge, let title = badgeTitle {
                let fontSize = max(18, shortSide * 0.044)
                let font = UIFont.systemFont(ofSize: fontSize, weight: .black)
                let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: UIColor.white]
                let ts = (title as NSString).size(withAttributes: attrs)
                let padX = fontSize * 0.68
                let padY = fontSize * 0.34
                let m = shortSide * 0.032
                let rect = CGRect(x: m, y: m, width: ts.width + padX * 2, height: ts.height + padY * 2)
                cg.setFillColor(badgeColor.withAlphaComponent(0.92).cgColor)
                UIBezierPath(roundedRect: rect, cornerRadius: rect.height / 2).fill()
                (title as NSString).draw(at: CGPoint(x: rect.minX + padX, y: rect.minY + padY), withAttributes: attrs)
            }

            var footerLines: [String] = []
            if config.showTimestamp {
                let df = DateFormatter()
                df.dateFormat = config.use24HourClock ? "\(config.dateFormatStyle) HH:mm" : "\(config.dateFormatStyle) h:mm a"
                footerLines.append(df.string(from: meta.capturedAt))
            }
            if config.showLocation {
                if let addr = meta.addressLabel, !addr.isEmpty {
                    footerLines.append(addr)
                } else if let lat = meta.latitude, let lon = meta.longitude {
                    footerLines.append("GPS \(ReportIntegrityService.formatCoordinates(lat: lat, lon: lon))")
                }
            }

            if !footerLines.isEmpty {
                let text = footerLines.joined(separator: "  •  ")
                let fontSize = max(14, shortSide * 0.029)
                let font = UIFont.monospacedDigitSystemFont(ofSize: fontSize, weight: .semibold)
                let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: UIColor.white]
                let padX = shortSide * 0.03
                let maxTextW = size.width - padX * 2
                let measured = (text as NSString).boundingRect(
                    with: CGSize(width: maxTextW, height: fontSize * 3),
                    options: [.usesLineFragmentOrigin],
                    attributes: attrs,
                    context: nil
                )
                let barH = measured.height + fontSize * 1.1
                let barRect = CGRect(x: 0, y: size.height - barH, width: size.width, height: barH)
                cg.setFillColor(UIColor.black.withAlphaComponent(0.62).cgColor)
                cg.fill(barRect)
                (text as NSString).draw(
                    in: CGRect(x: padX, y: barRect.minY + fontSize * 0.55, width: maxTextW, height: measured.height + 4),
                    withAttributes: attrs
                )
            }
        }
    }
}
