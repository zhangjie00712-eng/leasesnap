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
                        Toggle(isOn: Binding(
                            get: { includeMetersAndKeys },
                            set: { newValue in
                                if newValue {
                                    if inspection.isSample || env.requestProFeature(.utilityMetersAndKeys) {
                                        includeMetersAndKeys = true
                                    }
                                } else {
                                    includeMetersAndKeys = false
                                }
                            }
                        )) {
                            toggleLabel(L10n.tr("export.includeMeters"))
                        }
                        .tint(AppColors.accent)

                        Divider()

                        Toggle(isOn: Binding(
                            get: { includeDeductions },
                            set: { newValue in
                                if newValue {
                                    if inspection.isSample || env.requestProFeature(.depositDeductionAndCSV) {
                                        includeDeductions = true
                                    }
                                } else {
                                    includeDeductions = false
                                }
                            }
                        )) {
                            toggleLabel(L10n.tr("export.includeDeductions"))
                        }
                        .tint(AppColors.accent)

                        Divider()

                        Toggle(isOn: Binding(
                            get: { includeSignatures },
                            set: { newValue in
                                if newValue {
                                    if inspection.isSample || env.requestProFeature(.dualSignatureAndSeal) {
                                        includeSignatures = true
                                    }
                                } else {
                                    includeSignatures = false
                                }
                            }
                        )) {
                            toggleLabel(L10n.tr("export.includeSignatures"))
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
            .onAppear {
                let allowPro = env.isPro || inspection.isSample
                includeMetersAndKeys = allowPro
                includeDeductions = allowPro
                includeSignatures = allowPro
            }
            .onChange(of: env.isPro) { isPro in
                if isPro {
                    includeMetersAndKeys = true
                    includeDeductions = true
                    includeSignatures = true
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.tr("common.done")) { dismiss() }
                }
            }
            .sheet(isPresented: Binding(get: { previewURL != nil }, set: { if !$0 { previewURL = nil } })) {
                if let url = previewURL {
                    let showUpsell = !env.isPro
                    let bannerText = inspection.isSample ? L10n.tr("export.sampleUpsell") : L10n.tr("export.freeRealUpsell")
                    PDFPreviewSheet(
                        pdfURL: url,
                        shareMessage: shareMessage,
                        onShared: { env.recordExportAndMaybePromptReview() },
                        upsellBannerText: showUpsell ? bannerText : nil,
                        onTapUpgrade: showUpsell ? {
                            previewURL = nil
                            env.activePaywallTrigger = .dualSignatureAndSeal
                        } : nil
                    )
                }
            }
        }
        .preferredColorScheme(.light)
    }

    @ViewBuilder
    private func toggleLabel(_ title: String) -> some View {
        HStack(spacing: 6) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(AppColors.ink)
            if !env.isPro && inspection.isSample {
                Text(L10n.tr("export.sampleProPreviewHint"))
                    .font(.system(size: 9.5, weight: .heavy))
                    .foregroundColor(AppColors.verified)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(AppColors.verified.opacity(0.14)))
            } else if !env.isPro {
                ProBadge()
            }
        }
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
