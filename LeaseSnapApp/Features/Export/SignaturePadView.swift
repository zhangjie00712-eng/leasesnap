import SwiftUI
import UIKit

struct SignaturePadView: View {
    @Environment(\.dismiss) private var dismiss

    let title: String
    let defaultSignerName: String
    let onSave: (UIImage, String) -> Void

    @State private var signerName: String = ""
    @State private var strokes: [[CGPoint]] = []
    @State private var currentStroke: [CGPoint] = []
    @State private var canvasSize: CGSize = CGSize(width: 340, height: 220)

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                TextField(L10n.tr("signature.namePlaceholder"), text: $signerName)
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.border, lineWidth: 1))
                    .padding(.horizontal, 16)

                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color.white)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(AppColors.border, style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                        )

                    if strokes.isEmpty && currentStroke.isEmpty {
                        Text(L10n.tr("signature.placeholder"))
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(AppColors.inkSecondary.opacity(0.6))
                    }

                    GeometryReader { geo in
                        Canvas { ctx, _ in
                            for stroke in strokes + [currentStroke] where stroke.count > 1 {
                                var path = Path()
                                path.addLines(stroke)
                                ctx.stroke(path, with: .color(AppColors.ink), style: StrokeStyle(lineWidth: 3.2, lineCap: .round, lineJoin: .round))
                            }
                        }
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    currentStroke.append(value.location)
                                }
                                .onEnded { _ in
                                    if currentStroke.count > 1 {
                                        strokes.append(currentStroke)
                                    }
                                    currentStroke = []
                                }
                        )
                        .onAppear { canvasSize = geo.size }
                        .onChange(of: geo.size) { canvasSize = $0 }
                    }
                }
                .frame(height: 220)
                .padding(.horizontal, 16)

                HStack(spacing: 12) {
                    Button(L10n.tr("signature.clear")) {
                        strokes.removeAll()
                        currentStroke.removeAll()
                    }
                    .buttonStyle(FieldSecondaryButtonStyle())

                    Button(L10n.tr("common.save")) {
                        let rendered = renderSignatureImage()
                        let name = signerName.trimmingCharacters(in: .whitespacesAndNewlines)
                        onSave(rendered, name.isEmpty ? defaultSignerName : name)
                        Haptics.success()
                        dismiss()
                    }
                    .buttonStyle(FieldPrimaryButtonStyle())
                    .disabled(strokes.isEmpty)
                }
                .padding(.horizontal, 16)

                Spacer()
            }
            .padding(.top, 16)
            .background(AppColors.canvas.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.tr("common.cancel")) { dismiss() }
                }
            }
            .onAppear { signerName = defaultSignerName }
        }
        .preferredColorScheme(.light)
    }

    private func renderSignatureImage() -> UIImage {
        let target = CGSize(width: max(300, canvasSize.width * 2), height: max(180, canvasSize.height * 2))
        let sx = target.width / max(1, canvasSize.width)
        let sy = target.height / max(1, canvasSize.height)
        return UIGraphicsImageRenderer(size: target).image { ctx in
            let cg = ctx.cgContext
            cg.setStrokeColor(UIColor(hexString: "#0F172A").cgColor)
            cg.setLineWidth(6)
            cg.setLineCap(.round)
            cg.setLineJoin(.round)
            for stroke in strokes where stroke.count > 1 {
                cg.move(to: CGPoint(x: stroke[0].x * sx, y: stroke[0].y * sy))
                for pt in stroke.dropFirst() {
                    cg.addLine(to: CGPoint(x: pt.x * sx, y: pt.y * sy))
                }
                cg.strokePath()
            }
        }
    }
}
