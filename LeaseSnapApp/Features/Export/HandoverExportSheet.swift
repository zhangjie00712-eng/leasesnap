import SwiftUI

struct HandoverExportSheet: View {
    @EnvironmentObject private var env: LeaseEnvironment
    @Environment(\.dismiss) private var dismiss

    let inspection: Inspection

    @State private var includeDeductions: Bool = true
    @State private var includeMetersAndKeys: Bool = true
    @State private var includeSignatures: Bool = true
    @State private var previewURL: URL? = nil
    @State private var shareMessage: String = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(inspection.reportNumber)
                                .font(.system(size: 13, weight: .bold).monospacedDigit())
                                .foregroundColor(AppColors.accent)
                            Spacer()
                            Label(L10n.tr("export.cleanBadge"), systemImage: "checkmark.shield.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(AppColors.verified)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(AppColors.verified.opacity(0.12)))
                        }
                        Text(inspection.displayTitle)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(AppColors.ink)
                        let seal = ReportIntegrityService.shortSealDisplay(ReportIntegrityService.generateSealHash(for: inspection))
                        Text("SHA-256: \(seal)")
                            .font(.system(size: 11.5, weight: .semibold).monospaced())
                            .foregroundColor(AppColors.inkSecondary)
                    }
                    .fieldCard()

                    VStack(spacing: 12) {
                        Toggle(isOn: $includeMetersAndKeys) {
                            Text(L10n.tr("export.includeMeters"))
                                .font(.system(size: 15, weight: .semibold))
                        }
                        .tint(AppColors.accent)

                        Divider()

                        Toggle(isOn: $includeDeductions) {
                            Text(L10n.tr("export.includeDeductions"))
                                .font(.system(size: 15, weight: .semibold))
                        }
                        .tint(AppColors.accent)

                        Divider()

                        Toggle(isOn: $includeSignatures) {
                            Text(L10n.tr("export.includeSignatures"))
                                .font(.system(size: 15, weight: .semibold))
                        }
                        .tint(AppColors.accent)
                    }
                    .fieldCard()

                    Button {
                        generatePDF()
                    } label: {
                        Label(L10n.tr("export.generatePDF"), systemImage: "doc.richtext.fill")
                    }
                    .buttonStyle(FieldPrimaryButtonStyle())
                    .padding(.top, 8)
                }
                .padding(16)
            }
            .background(AppColors.canvas.ignoresSafeArea())
            .navigationTitle(L10n.tr("export.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.tr("common.done")) { dismiss() }
                }
            }
            .sheet(isPresented: Binding(get: { previewURL != nil }, set: { if !$0 { previewURL = nil } })) {
                if let url = previewURL {
                    let isSample = !env.isPro && inspection.isSample
                    PDFPreviewSheet(
                        pdfURL: url,
                        shareMessage: shareMessage,
                        onShared: { env.recordExportAndMaybePromptReview() },
                        upsellBannerText: isSample ? L10n.tr("export.sampleUpsell") : nil,
                        onTapUpgrade: isSample ? {
                            previewURL = nil
                            env.activePaywallTrigger = .dualSignatureAndSeal
                        } : nil
                    )
                }
            }
        }
        .preferredColorScheme(.light)
    }

    private func generatePDF() {
        do {
            let allowPro = env.isPro || inspection.isSample
            let url = try HandoverPDFRenderer.render(
                inspection: inspection,
                owner: env.owner,
                watermarkConfig: env.watermarkConfig,
                imageStore: env.imageStore,
                includeDeductions: includeDeductions && allowPro,
                includeMetersAndKeys: includeMetersAndKeys && allowPro,
                includeSignatures: includeSignatures && allowPro,
                includeBrandLogo: allowPro
            )
            shareMessage = ReportIntegrityService.buildHandoverShareMessage(inspection: inspection, owner: env.owner)
            previewURL = url
            Haptics.success()
        } catch {
            env.lastErrorMessage = error.localizedDescription
        }
    }
}
