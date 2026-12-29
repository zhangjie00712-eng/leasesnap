import SwiftUI

struct PhotoMarkupView: View {
    @Environment(\.dismiss) private var dismiss

    let image: UIImage
    let initialAnnotations: [DamageAnnotation]
    let onSave: ([DamageAnnotation]) -> Void

    @State private var annotations: [DamageAnnotation] = []
    @State private var activeTool: DamageAnnotationKind = .circle
    @State private var draftStart: NormalizedPoint? = nil
    @State private var draftEnd: NormalizedPoint? = nil

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Text(L10n.tr("markup.hint"))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.white.opacity(0.82))
                    .padding(.top, 8)

                Spacer(minLength: 0)

                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .aspectRatio(image.size, contentMode: .fit)
                    .overlay {
                        GeometryReader { geo in
                            Canvas { context, size in
                                for item in annotations {
                                    drawAnnotation(item, in: &context, size: size)
                                }
                                if let s = draftStart, let e = draftEnd {
                                    drawAnnotation(DamageAnnotation(kind: activeTool, start: s, end: e), in: &context, size: size)
                                }
                            }
                            .contentShape(Rectangle())
                            .gesture(
                                DragGesture(minimumDistance: 2)
                                    .onChanged { value in
                                        let sx = min(1, max(0, value.startLocation.x / max(1, geo.size.width)))
                                        let sy = min(1, max(0, value.startLocation.y / max(1, geo.size.height)))
                                        let ex = min(1, max(0, value.location.x / max(1, geo.size.width)))
                                        let ey = min(1, max(0, value.location.y / max(1, geo.size.height)))
                                        draftStart = NormalizedPoint(x: sx, y: sy)
                                        draftEnd = NormalizedPoint(x: ex, y: ey)
                                    }
                                    .onEnded { _ in
                                        if let s = draftStart, let e = draftEnd {
                                            annotations.append(DamageAnnotation(kind: activeTool, start: s, end: e))
                                        }
                                        draftStart = nil
                                        draftEnd = nil
                                    }
                            )
                        }
                    }
                    .padding(.horizontal, 12)

                Spacer(minLength: 0)

                HStack(spacing: 12) {
                    toolButton(kind: .circle, icon: "circle", label: L10n.tr("markup.circle"))
                    toolButton(kind: .arrow, icon: "arrow.up.right", label: L10n.tr("markup.arrow"))
                    Spacer()
                    Button {
                        if !annotations.isEmpty { annotations.removeLast() }
                    } label: {
                        Label(L10n.tr("markup.undo"), systemImage: "arrow.uturn.backward")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(Capsule().fill(Color.white.opacity(0.18)))
                    }
                    .disabled(annotations.isEmpty)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
            .background(AppColors.cameraChrome.ignoresSafeArea())
            .navigationTitle(L10n.tr("markup.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarBackground(AppColors.cameraChrome, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.tr("common.cancel")) { dismiss() }
                        .foregroundColor(.white)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.tr("common.save")) {
                        onSave(annotations)
                        dismiss()
                    }
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(AppColors.accentBorder)
                }
            }
            .onAppear { annotations = initialAnnotations }
        }
    }

    private func toolButton(kind: DamageAnnotationKind, icon: String, label: String) -> some View {
        let selected = activeTool == kind
        return Button {
            Haptics.selection()
            activeTool = kind
        } label: {
            Label(label, systemImage: icon)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(Capsule().fill(selected ? AppColors.alert : Color.white.opacity(0.16)))
        }
    }

    private func drawAnnotation(_ item: DamageAnnotation, in context: inout GraphicsContext, size: CGSize) {
        let s = CGPoint(x: item.start.x * size.width, y: item.start.y * size.height)
        let e = CGPoint(x: item.end.x * size.width, y: item.end.y * size.height)
        let color = Color(hex: item.colorHex)
        let stroke = StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)

        switch item.kind {
        case .circle:
            let rect = CGRect(x: min(s.x, e.x), y: min(s.y, e.y), width: max(12, abs(e.x - s.x)), height: max(12, abs(e.y - s.y)))
            context.stroke(Path(ellipseIn: rect), with: .color(color), style: stroke)
        case .arrow:
            var path = Path()
            path.move(to: s)
            path.addLine(to: e)
            let angle = atan2(e.y - s.y, e.x - s.x)
            let head: CGFloat = 16
            path.move(to: e)
            path.addLine(to: CGPoint(x: e.x - head * cos(angle - .pi / 6), y: e.y - head * sin(angle - .pi / 6)))
            path.move(to: e)
            path.addLine(to: CGPoint(x: e.x - head * cos(angle + .pi / 6), y: e.y - head * sin(angle + .pi / 6)))
            context.stroke(path, with: .color(color), style: stroke)
        }
    }
}
