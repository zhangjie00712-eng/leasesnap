import SwiftUI

struct OnboardingFlowView: View {
    @EnvironmentObject private var env: LeaseEnvironment
    @Environment(\.dismiss) private var dismiss

    @State private var step: Int = 0
    @State private var selectedRole: OwnerRole = .landlord
    @State private var selectedProperty: PropertyType = .apartment
    @State private var sliderPosition: Double = 0.5
    @State private var propertyPreviewName: String = ""
    @State private var depositPreviewText: String = ""
    @State private var selectedProductID: String = StoreKitManager.annualID

    private var parsedDeposit: Decimal {
        guard let val = ReportIntegrityService.parseLocalizedDecimal(depositPreviewText), val > 0 else {
            return 0
        }
        return ReportIntegrityService.roundedCurrency(val)
    }

    private var annualPrice: String {
        env.storeKit.displayPrice(for: StoreKitManager.annualID, fallback: "$29.99")
    }

    private var annualMonthlyEquiv: String {
        env.storeKit.monthlyEquivalentPrice(for: StoreKitManager.annualID, fallback: "$2.50")
    }

    private var showTrial: Bool {
        selectedProductID == StoreKitManager.annualID && env.storeKit.isEligibleForAnnualTrial
    }

    var body: some View {
        ZStack {
            AppColors.canvas.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    if step > 0 {
                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) { step -= 1 }
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(AppColors.ink)
                                .frame(width: 36, height: 36)
                                .background(Circle().fill(Color.white))
                                .overlay(Circle().stroke(AppColors.border, lineWidth: 1))
                        }
                    } else {
                        Color.clear.frame(width: 36, height: 36)
                    }

                    HStack(spacing: 6) {
                        ForEach(0..<4, id: \.self) { idx in
                            Capsule()
                                .fill(idx <= step ? AppColors.accent : AppColors.border)
                                .frame(height: 6)
                        }
                    }

                    if step < 3 {
                        Button(L10n.tr("onboarding.skip")) {
                            finish(trySample: true)
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(AppColors.inkSecondary)
                    } else {
                        Color.clear.frame(width: 36, height: 36)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 10)

                ScrollView {
                    VStack(spacing: 18) {
                        switch step {
                        case 0: roleStep
                        case 1: alignmentDemoStep
                        case 2: sealPreviewStep
                        default: paywallStep
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if step == 3 {
                stickyTrialFooter
            }
        }
        .preferredColorScheme(.light)
    }

    private var roleStep: some View {
        VStack(spacing: 18) {
            LeaseBrandMarkBadge()
                .padding(.top, 4)

            VStack(spacing: 8) {
                Text(L10n.tr("onboarding.s1Title"))
                    .font(.system(size: 26, weight: .heavy))
                    .foregroundColor(AppColors.ink)
                    .multilineTextAlignment(.center)
                Text(L10n.tr("onboarding.s1Sub"))
                    .font(.system(size: 14.5))
                    .foregroundColor(AppColors.inkSecondary)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: 10) {
                ForEach(OwnerRole.allCases) { role in
                    let active = selectedRole == role
                    Button {
                        Haptics.selection()
                        selectedRole = role
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: role.sfSymbolName)
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(active ? .white : AppColors.accent)
                                .frame(width: 42, height: 42)
                                .background(Circle().fill(active ? AppColors.accent : AppColors.accentTint))
                            Text(L10n.tr(role.localizationKey))
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(AppColors.ink)
                            Spacer()
                            Image(systemName: active ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(active ? AppColors.accent : AppColors.border)
                                .font(.system(size: 21))
                        }
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(active ? AppColors.accentTint : Color.white))
                        .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous).stroke(active ? AppColors.accent : AppColors.border, lineWidth: active ? 2 : 1))
                    }
                    .buttonStyle(.plain)
                }
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(PropertyType.allCases) { pt in
                    let active = selectedProperty == pt
                    Button {
                        Haptics.selection()
                        selectedProperty = pt
                    } label: {
                        VStack(spacing: 5) {
                            Image(systemName: pt.sfSymbolName)
                                .font(.system(size: 16, weight: .semibold))
                            Text(L10n.tr(pt.localizationKey))
                                .font(.system(size: 11.5, weight: .bold))
                                .lineLimit(1)
                        }
                        .foregroundColor(active ? AppColors.accent : AppColors.inkSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 12).fill(active ? AppColors.accentTint : Color.white))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(active ? AppColors.accent : AppColors.border, lineWidth: active ? 1.5 : 1))
                    }
                    .buttonStyle(.plain)
                }
            }

            Button {
                env.selectRoleAndProperty(role: selectedRole, propertyType: selectedProperty)
                withAnimation { step = 1 }
            } label: {
                Text(L10n.tr("onboarding.continue"))
            }
            .buttonStyle(FieldPrimaryButtonStyle())
            .padding(.top, 4)
        }
    }

    private var alignmentDemoStep: some View {
        let inImg = UIImage(named: "SampleKitchenMoveIn")
        let outImg = UIImage(named: "SampleKitchenMoveOut")

        return VStack(spacing: 18) {
            VStack(spacing: 8) {
                Text(L10n.tr("onboarding.s2Title"))
                    .font(.system(size: 26, weight: .heavy))
                    .foregroundColor(AppColors.ink)
                    .multilineTextAlignment(.center)
                Text(L10n.tr("onboarding.s2Sub"))
                    .font(.system(size: 14.5))
                    .foregroundColor(AppColors.inkSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 8)

            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let x = w * sliderPosition
                ZStack {
                    if let outImg = outImg {
                        Image(uiImage: outImg).resizable().scaledToFill().frame(width: w, height: h).clipped()
                    } else { Color(hex: "#1E293B") }
                    if let inImg = inImg {
                        Image(uiImage: inImg).resizable().scaledToFill().frame(width: w, height: h).clipped()
                            .mask(HStack(spacing: 0) { Rectangle().frame(width: max(0, x)); Spacer(minLength: 0) })
                    }
                    VStack {
                        HStack {
                            Text(L10n.tr("badge.moveIn")).font(.system(size: 11, weight: .heavy)).foregroundColor(.white)
                                .padding(.horizontal, 10).padding(.vertical, 5).background(Capsule().fill(AppColors.moveInBadge.opacity(0.9)))
                            Spacer()
                            Text(L10n.tr("badge.moveOut")).font(.system(size: 11, weight: .heavy)).foregroundColor(.white)
                                .padding(.horizontal, 10).padding(.vertical, 5).background(Capsule().fill(AppColors.moveOutBadge.opacity(0.95)))
                        }.padding(12)
                        Spacer()
                    }
                    Rectangle().fill(Color.white).frame(width: 3, height: h).position(x: x, y: h / 2)
                    Circle().fill(Color.white).frame(width: 40, height: 40)
                        .overlay(Circle().stroke(AppColors.accent, lineWidth: 3))
                        .overlay(Image(systemName: "arrow.left.and.right").font(.system(size: 14, weight: .bold)).foregroundColor(AppColors.accent))
                        .position(x: x, y: h / 2)
                }
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                    sliderPosition = min(0.95, max(0.05, v.location.x / max(1, w)))
                })
            }
            .frame(height: 330)

            Text(L10n.tr("onboarding.dragHint"))
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(AppColors.inkSecondary)

            Button {
                withAnimation { step = 2 }
            } label: { Text(L10n.tr("onboarding.continue")) }
                .buttonStyle(FieldPrimaryButtonStyle())
        }
    }

    private var sealPreviewStep: some View {
        let trimmedAddress = propertyPreviewName.trimmingCharacters(in: .whitespacesAndNewlines)
        let displayAddress = trimmedAddress.isEmpty ? "Apt 4B · Oak Ave" : trimmedAddress
        let displayDeposit = parsedDeposit > 0 ? parsedDeposit : Decimal(2400)

        return VStack(spacing: 16) {
            VStack(spacing: 8) {
                Text(L10n.tr("onboarding.s3Title"))
                    .font(.system(size: 26, weight: .heavy))
                    .foregroundColor(AppColors.ink)
                    .multilineTextAlignment(.center)
                Text(L10n.tr("onboarding.s3Sub"))
                    .font(.system(size: 14.5))
                    .foregroundColor(AppColors.inkSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 8)

            VStack(alignment: .leading, spacing: 11) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(displayAddress)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(AppColors.ink)
                            .lineLimit(1)
                        Text(verbatim: "LS-2026-0001")
                            .font(.system(size: 12, weight: .bold).monospacedDigit())
                            .foregroundColor(AppColors.accent)
                    }
                    Spacer()
                    Label("SHA-256 SEAL", systemImage: "lock.shield.fill")
                        .font(.system(size: 10.5, weight: .heavy))
                        .foregroundColor(AppColors.verified)
                        .padding(.horizontal, 9).padding(.vertical, 4)
                        .background(Capsule().fill(AppColors.verified.opacity(0.12)))
                }
                Divider()
                HStack {
                    Text(L10n.tr("dashboard.depositsProtected"))
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(AppColors.inkSecondary)
                    Spacer()
                    Text(ReportIntegrityService.formatMoney(displayDeposit, currencyCode: env.owner.defaultCurrencyCode))
                        .font(.system(size: 16, weight: .heavy).monospacedDigit())
                        .foregroundColor(AppColors.accent)
                }
                HStack(spacing: 12) {
                    Label(L10n.tr("meter.electricity"), systemImage: "bolt.fill")
                    Spacer()
                    Text(verbatim: "048215 kWh").font(.system(size: 13, weight: .bold).monospacedDigit())
                }.font(.system(size: 13))
                HStack(spacing: 12) {
                    Label(L10n.tr("tab.keys"), systemImage: "key.fill")
                    Spacer()
                    Text(verbatim: "5 Keys").font(.system(size: 13, weight: .bold))
                }.font(.system(size: 13))
                HStack(spacing: 12) {
                    Label(L10n.tr("pdf.dualSignatures"), systemImage: "signature")
                    Spacer()
                    Text(verbatim: "✓ ✓").font(.system(size: 13, weight: .heavy)).foregroundColor(AppColors.verified)
                }.font(.system(size: 13))
            }
            .fieldCard(padding: 16)

            VStack(spacing: 10) {
                TextField(L10n.tr("onboarding.previewAddressPlaceholder"), text: $propertyPreviewName)
                    .padding(13)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.border, lineWidth: 1))
                TextField(L10n.tr("onboarding.previewDepositPlaceholder"), text: $depositPreviewText)
                    .keyboardType(.decimalPad)
                    .padding(13)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppColors.border, lineWidth: 1))
            }

            Button {
                withAnimation { step = 3 }
            } label: { Text(L10n.tr("onboarding.continue")) }
                .buttonStyle(FieldPrimaryButtonStyle())
        }
    }

    private var paywallStep: some View {
        let roiText: String = {
            if parsedDeposit > 0 {
                let formatted = ReportIntegrityService.formatMoney(parsedDeposit, currencyCode: env.owner.defaultCurrencyCode)
                return L10n.format("paywall.dynamicRoiFormat", formatted, annualMonthlyEquiv)
            }
            return L10n.tr("paywall.roiLine")
        }()

        return VStack(spacing: 16) {
            VStack(spacing: 8) {
                Text(L10n.tr("onboarding.s4Title"))
                    .font(.system(size: 24, weight: .heavy))
                    .foregroundColor(AppColors.ink)
                    .multilineTextAlignment(.center)
                Text(roiText)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(AppColors.verified)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12).padding(.vertical, 5)
                    .background(Capsule().fill(AppColors.verified.opacity(0.12)))
            }

            VStack(spacing: 10) {
                planButton(
                    StoreKitManager.annualID,
                    L10n.tr("paywall.planAnnual"),
                    env.storeKit.isEligibleForAnnualTrial
                        ? L10n.format("paywall.planAnnualEquivFormat", annualMonthlyEquiv)
                        : L10n.format("paywall.planAnnualEquivNoTrialFormat", annualMonthlyEquiv),
                    annualPrice,
                    L10n.tr("paywall.perYear"),
                    L10n.tr("paywall.bestValue")
                )
                planButton(StoreKitManager.lifetimeID, L10n.tr("paywall.planLifetime"), L10n.tr("paywall.planLifetimeSub"), env.storeKit.displayPrice(for: StoreKitManager.lifetimeID, fallback: "$49.99"), L10n.tr("paywall.oneTime"), L10n.tr("paywall.noSubscription"))
                planButton(StoreKitManager.monthlyID, L10n.tr("paywall.planMonthly"), L10n.tr("paywall.planMonthlySub"), env.storeKit.displayPrice(for: StoreKitManager.monthlyID, fallback: "$5.99"), L10n.tr("paywall.perMonth"), nil)
            }

            if env.storeKit.isEligibleForAnnualTrial {
                TrialTimelineCard(annualPrice: annualPrice)
            }

            Text(L10n.tr("paywall.legalDisclosure"))
                .font(.system(size: 10))
                .foregroundColor(AppColors.inkSecondary.opacity(0.8))
                .multilineTextAlignment(.center)
        }
    }

    private var stickyTrialFooter: some View {
        VStack(spacing: 6) {
            Button {
                Task {
                    if await env.storeKit.purchase(productID: selectedProductID) {
                        Haptics.success()
                        finish(trySample: true)
                    }
                }
            } label: {
                if env.storeKit.isPurchasing { ProgressView().tint(.white) }
                else { Text(showTrial ? L10n.tr("paywall.ctaTrial") : L10n.tr("paywall.ctaContinue")) }
            }
            .buttonStyle(FieldPrimaryButtonStyle())
            .disabled(env.storeKit.isPurchasing)

            HStack(spacing: 5) {
                Image(systemName: "checkmark.shield.fill")
                    .font(.system(size: 11.5))
                    .foregroundColor(AppColors.verified)
                Text(L10n.tr("paywall.cancelAnytime"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(AppColors.inkSecondary)
            }

            Button { finish(trySample: true) } label: {
                Text(L10n.tr("onboarding.startFree"))
                    .font(.system(size: 14.5, weight: .bold))
                    .foregroundColor(AppColors.inkSecondary)
                    .padding(.vertical, 4)
            }

            HStack(spacing: 14) {
                Button(L10n.tr("paywall.restore")) {
                    Task {
                        await env.storeKit.restorePurchases()
                        if env.isPro { finish(trySample: true) }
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

    private func planButton(_ id: String, _ title: String, _ sub: String, _ price: String, _ period: String, _ badge: String?) -> some View {
        let selected = selectedProductID == id
        return Button {
            Haptics.selection()
            selectedProductID = id
        } label: {
            HStack(spacing: 10) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20))
                    .foregroundColor(selected ? AppColors.accent : AppColors.border)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(title).font(.system(size: 15, weight: .bold)).foregroundColor(AppColors.ink)
                        if let badge = badge {
                            Text(badge).font(.system(size: 9.5, weight: .heavy)).foregroundColor(.white)
                                .padding(.horizontal, 6).padding(.vertical, 2).background(Capsule().fill(AppColors.accent))
                        }
                    }
                    Text(sub).font(.system(size: 12)).foregroundColor(AppColors.inkSecondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 0) {
                    Text(price).font(.system(size: 17, weight: .heavy).monospacedDigit()).foregroundColor(AppColors.ink)
                    Text(period).font(.system(size: 11)).foregroundColor(AppColors.inkSecondary)
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(selected ? AppColors.accentTint : Color.white))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(selected ? AppColors.accent : AppColors.border, lineWidth: selected ? 2 : 1))
        }
        .buttonStyle(.plain)
    }

    private func finish(trySample: Bool) {
        if trySample && env.inspections.isEmpty {
            _ = env.loadSampleInspection()
        }
        env.completeOnboarding()
        dismiss()
    }
}

struct TrialTimelineCard: View {
    var annualPrice: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            row("lock.open.fill", AppColors.verified, L10n.tr("paywall.tlToday"), L10n.tr("paywall.tlTodaySub"))
            row("bell.badge.fill", Color(hex: "#2563EB"), L10n.tr("paywall.tlDay5"), L10n.tr("paywall.tlDay5Sub"))
            row("star.circle.fill", AppColors.accent, L10n.tr("paywall.tlDay7"), L10n.format("paywall.tlDay7SubFormat", annualPrice))
        }
        .fieldCard(padding: 15)
    }

    private func row(_ icon: String, _ tint: Color, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(tint)
                .frame(width: 30, height: 30)
                .background(Circle().fill(tint.opacity(0.12)))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 13.5, weight: .bold)).foregroundColor(AppColors.ink)
                Text(detail).font(.system(size: 12)).foregroundColor(AppColors.inkSecondary)
            }
            Spacer()
        }
    }
}
