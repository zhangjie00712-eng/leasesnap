import SwiftUI

struct BeforeAfterSliderView: View {
    @Environment(\.dismiss) private var dismiss

    let roomTitle: String
    let moveInImage: UIImage
    let moveOutImage: UIImage

    @State private var split: Double = 0.5
    @State private var hitMidpoint: Bool = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                GeometryReader { geo in
                    let w = geo.size.width
                    let h = geo.size.height
                    let x = w * split

                    ZStack {
                        Image(uiImage: moveOutImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: w, height: h)
                            .clipped()

                        Image(uiImage: moveInImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: w, height: h)
                            .clipped()
                            .mask(
                                HStack(spacing: 0) {
                                    Rectangle().frame(width: max(0, x))
                                    Spacer(minLength: 0)
                                }
                            )

                        VStack {
                            HStack {
                                Text(L10n.tr("badge.moveIn"))
                                    .font(.system(size: 11, weight: .heavy))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(AppColors.moveInBadge.opacity(0.9)))
                                Spacer()
                                Text(L10n.tr("badge.moveOut"))
                                    .font(.system(size: 11, weight: .heavy))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(AppColors.moveOutBadge.opacity(0.95)))
                            }
                            .padding(14)
                            Spacer()
                        }

                        Rectangle()
                            .fill(Color.white)
                            .frame(width: 3, height: h)
                            .position(x: x, y: h / 2)

                        Circle()
                            .fill(Color.white)
                            .frame(width: 44, height: 44)
                            .overlay(Circle().stroke(AppColors.accent, lineWidth: 3))
                            .overlay(
                                Image(systemName: "arrow.left.and.right")
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundColor(AppColors.accent)
                            )
                            .shadow(color: .black.opacity(0.28), radius: 8, y: 2)
                            .position(x: x, y: h / 2)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                let next = min(0.96, max(0.04, value.location.x / max(1, w)))
                                if abs(next - 0.5) < 0.025 && !hitMidpoint {
                                    Haptics.selection()
                                    hitMidpoint = true
                                } else if abs(next - 0.5) > 0.05 {
                                    hitMidpoint = false
                                }
                                split = next
                            }
                    )
                }
                .padding(.horizontal, 16)

                Text(L10n.tr("onboarding.dragHint"))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white.opacity(0.78))
                    .padding(.bottom, 16)
            }
            .padding(.top, 12)
            .background(AppColors.cameraChrome.ignoresSafeArea())
            .navigationTitle(roomTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarBackground(AppColors.cameraChrome, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.tr("common.done")) { dismiss() }
                        .foregroundColor(.white)
                }
            }
        }
    }
}
