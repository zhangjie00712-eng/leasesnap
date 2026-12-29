import PDFKit
import SwiftUI

struct PDFPreviewSheet: View {
    @Environment(\.dismiss) private var dismiss

    let pdfURL: URL
    let shareMessage: String
    let onShared: () -> Void
    var upsellBannerText: String? = nil
    var onTapUpgrade: (() -> Void)? = nil

    @State private var showingShare = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if let banner = upsellBannerText, let onTap = onTapUpgrade {
                    Button(action: onTap) {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.seal.fill")
                                .foregroundColor(AppColors.accent)
                            Text(banner)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(AppColors.ink)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(AppColors.accent)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(AppColors.accentTint)
                    }
                }

                PDFKitView(url: pdfURL)
                    .ignoresSafeArea(edges: .bottom)
            }
            .navigationTitle(L10n.tr("export.previewTitle"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.tr("common.done")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        showingShare = true
                    } label: {
                        Label(L10n.tr("export.sharePDF"), systemImage: "square.and.arrow.up")
                    }
                }
            }
            .sheet(isPresented: $showingShare) {
                ShareSheet(activityItems: [pdfURL, shareMessage], onComplete: onShared)
            }
        }
        .preferredColorScheme(.light)
    }
}

private struct PDFKitView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> PDFView {
        let pv = PDFView()
        pv.autoScales = true
        pv.displayMode = .singlePageContinuous
        pv.document = PDFDocument(url: url)
        return pv
    }

    func updateUIView(_ uiView: PDFView, context: Context) {
        if uiView.document?.documentURL != url {
            uiView.document = PDFDocument(url: url)
        }
    }
}
