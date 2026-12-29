import SwiftUI

struct PaywallView: View {
    @EnvironmentObject private var env: LeaseEnvironment
    @Environment(\.dismiss) private var dismiss

    let trigger: LeaseProFeature

    @State private var selectedProductID: String = StoreKitManager.annualID

    private var annualPrice: String {
        env.storeKit.displayPrice(for: StoreKitManager.annualID, fallback: "$29.99")
    }

    private var annualMonthlyEquiv: String {
        env.storeKit.monthlyEquivalentPrice(for: StoreKitManager.annualID, fallback: "$2.50")
    }

    private var showAnnualTrial: Bool {
        selectedProductID == StoreKitManager.annualID && env.storeKit.isEligibleForAnnualTrial
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    VStack(spacing: 8) {
                        LeaseBrandMarkBadge(compact: true)
                        Text(L10n.tr(trigger.headlineKey))
                            .font(.system(size: 22, weight: .heavy))
                            .foregroundColor(AppColors.ink)
                            .multilineTextAlignment(.center)
                        Text(L10n.tr("paywall.roiLine"))
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(AppColors.verified)
                            .padding(.horizontal, 12).padding(.vertical, 5)
                            .background(Capsule().fill(AppColors.verified.opacity(0.12)))
                    }
                    .padding(.top, 4)

                    VStack(spacing: 10) {
                        planCard(StoreKitManager.annualID, L10n.tr("paywall.planAnnual"), L10n.format("paywall.planAnnualEquivFormat", annualMonthlyEquiv), annualPrice, L10n.tr("paywall.perYear"), L10n.tr("paywall.bestValue"))
                        planCard(StoreKitManager.lifetimeID, L10n.tr("paywall.planLifetime"), L10n.tr("paywall.planLifetimeSub"), env.storeKit.displayPrice(for: StoreKitManager.lifetimeID, fallback: "$49.99"), L10n.tr("paywall.oneTime"), L10n.tr("paywall.noSubscription"))
                        planCard(StoreKitManager.monthlyID, L10n.tr("paywall.planMonthly"), L10n.tr("paywall.planMonthlySub"), env.storeKit.displayPrice(for: StoreKitManager.monthlyID, fallback: "$5.99"), L10n.tr("paywall.perMonth"), nil)
                    }

                    if showAnnualTrial {
                        TrialTimelineCard(annualPrice: annualPrice)
                    }

                    VStack(alignment: .leading, spacing: 11) {
                        ForEach(LeaseProFeature.allCases) { feature in
                            HStack(spacing: 10) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(feature == trigger ? AppColors.accent : AppColors.verified)
                                Text(L10n.tr(feature.localizationKey))
                                    .font(.system(size: 14.5, weight: feature == trigger ? .bold : .medium))
                                    .foregroundColor(AppColors.ink)
                                Spacer()
                            }
                        }
                    }
                    .fieldCard()

                    if let status = env.storeKit.statusMessage {
                        Text(status)
                            .font(.system(size: 13))
                            .foregroundColor(AppColors.inkSecondary)
                            .multilineTextAlignment(.center)
                    }

                    Text(L10n.tr("paywall.legalDisclosure"))
                        .font(.system(size: 10.5))
                        .foregroundColor(AppColors.inkSecondary.opacity(0.85))
                        .multilineTextAlignment(.center)
                        .padding(.bottom, 8)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            }
            .background(AppColors.canvas.ignoresSafeArea())
            .safeAreaInset(edge: .bottom, spacing: 0) { stickyFooter }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 24))
                            .foregroundColor(AppColors.inkSecondary.opacity(0.6))
                    }
                }
            }
        }
        .preferredColorScheme(.light)
    }

    private var stickyFooter: some View {
        VStack(spacing: 8) {
            Button {
                Task {
                    if await env.storeKit.purchase(productID: selectedProductID) {
                        Haptics.success()
                        dismiss()
                    }
                }
            } label: {
                if env.storeKit.isPurchasing { ProgressView().tint(.white) }
                else { Text(showAnnualTrial ? L10n.tr("paywall.ctaTrial") : L10n.tr("paywall.ctaContinue")) }
            }
            .buttonStyle(FieldPrimaryButtonStyle())
            .disabled(env.storeKit.isPurchasing)

            HStack(spacing: 5) {
                Image(systemName: "checkmark.shield.fill").font(.system(size: 11.5)).foregroundColor(AppColors.verified)
                Text(L10n.tr("paywall.cancelAnytime")).font(.system(size: 12, weight: .medium)).foregroundColor(AppColors.inkSecondary)
            }

            HStack(spacing: 14) {
                Button(L10n.tr("paywall.restore")) {
                    Task {
                        await env.storeKit.restorePurchases()
                        if env.isPro { Haptics.success(); dismiss() }
                    }
                }
                Text("•").foregroundColor(AppColors.border)
                Link(L10n.tr("paywall.terms"), destination: AppLinks.termsOfUseURL)
                Text("•").foregroundColor(AppColors.border)
                Link(L10n.tr("paywall.privacy"), destination: AppLinks.privacyPolicyURL)
            }
            .font(.system(size: 11.5, weight: .medium))
            .foregroundColor(AppColors.inkSecondary)
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 10)
        .background(Color.white)
        .overlay(alignment: .top) { Rectangle().fill(AppColors.border).frame(height: 1) }
        .shadow(color: .black.opacity(0.06), radius: 10, y: -4)
    }

    private func planCard(_ id: String, _ title: String, _ sub: String, _ price: String, _ period: String, _ badge: String?) -> some View {
        let isSelected = selectedProductID == id
        return Button {
            Haptics.selection()
            selectedProductID = id
        } label: {
            HStack(spacing: 12) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundColor(isSelected ? AppColors.accent : AppColors.border)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(title).font(.system(size: 16, weight: .bold)).foregroundColor(AppColors.ink)
                        if let badge = badge {
                            Text(badge).font(.system(size: 10, weight: .heavy)).foregroundColor(.white)
                                .padding(.horizontal, 6).padding(.vertical, 2).background(Capsule().fill(AppColors.accent))
                        }
                    }
                    Text(sub).font(.system(size: 12)).foregroundColor(AppColors.inkSecondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 1) {
                    Text(price).font(.system(size: 18, weight: .heavy).monospacedDigit()).foregroundColor(AppColors.ink)
                    Text(period).font(.system(size: 11)).foregroundColor(AppColors.inkSecondary)
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(isSelected ? AppColors.accentTint : Color.white))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(isSelected ? AppColors.accent : AppColors.border, lineWidth: isSelected ? 2 : 1))
        }
        .buttonStyle(.plain)
    }
}
