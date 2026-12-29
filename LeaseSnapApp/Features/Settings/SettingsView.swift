import PhotosUI
import StoreKit
import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject private var env: LeaseEnvironment
    @Environment(\.requestReview) private var requestReview

    @State private var selectedLogoItem: PhotosPickerItem? = nil
    @State private var shareURL: URL? = nil
    @State private var showingImporter = false
    @State private var showingManageSub = false
    @State private var notice: String? = nil

    private let currencies = ["USD", "EUR", "GBP", "CAD", "AUD"]

    private var appVersion: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(v) (\(b))"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Button {
                        env.activePaywallTrigger = .unlimitedProperties
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: env.isPro ? "checkmark.seal.fill" : "crown.fill")
                                .font(.system(size: 25))
                                .foregroundColor(env.isPro ? AppColors.verified : AppColors.accent)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(env.isPro ? L10n.tr("settings.proActive") : L10n.tr("settings.upgradeTitle"))
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundColor(AppColors.ink)
                                Text(env.isPro ? L10n.tr("settings.proActiveSub") : L10n.tr("settings.upgradeSub"))
                                    .font(.system(size: 13))
                                    .foregroundColor(AppColors.inkSecondary)
                                if env.isPro && env.dashboardSummary.realPropertiesCount > 0 {
                                    Text(L10n.format(
                                        "settings.roiSummaryFormat",
                                        env.dashboardSummary.realPropertiesCount,
                                        ReportIntegrityService.formatMoney(env.dashboardSummary.totalProtectedDeposits, currencyCode: env.owner.defaultCurrencyCode)
                                    ))
                                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                                    .foregroundColor(AppColors.verified)
                                }
                            }
                            Spacer()
                            if !env.isPro {
                                Image(systemName: "chevron.right").foregroundColor(AppColors.inkSecondary)
                            }
                        }
                    }
                    .buttonStyle(.plain)

                    if env.isPro {
                        Button(L10n.tr("settings.manageSubscription")) { showingManageSub = true }
                    }
                    Button(L10n.tr("paywall.restore")) {
                        Task { await env.storeKit.restorePurchases() }
                    }
                }

                Section(L10n.tr("settings.profileSection")) {
                    HStack {
                        if let logo = env.imageStore.loadImage(filename: env.owner.logoFilename) {
                            Image(uiImage: logo).resizable().scaledToFill().frame(width: 44, height: 44).clipShape(RoundedRectangle(cornerRadius: 10))
                        } else {
                            RoundedRectangle(cornerRadius: 10).fill(AppColors.accentTint).frame(width: 44, height: 44)
                                .overlay(Image(systemName: "building.2.fill").foregroundColor(AppColors.accent))
                        }
                        if env.isPro {
                            PhotosPicker(selection: $selectedLogoItem, matching: .images) {
                                Text(L10n.tr("settings.chooseLogo")).foregroundColor(AppColors.accent).font(.system(size: 14, weight: .semibold))
                            }
                        } else {
                            Button { _ = env.requestProFeature(.customBrandLogo) } label: {
                                HStack {
                                    Text(L10n.tr("settings.chooseLogo")).foregroundColor(AppColors.accent).font(.system(size: 14, weight: .semibold))
                                    ProBadge()
                                }
                            }
                        }
                    }
                    TextField(L10n.tr("settings.displayName"), text: $env.owner.displayName)
                    TextField(L10n.tr("settings.companyName"), text: $env.owner.companyName)
                    TextField(L10n.tr("settings.email"), text: $env.owner.email).keyboardType(.emailAddress)
                    Picker(L10n.tr("settings.currency"), selection: $env.owner.defaultCurrencyCode) {
                        ForEach(currencies, id: \.self) { Text($0).tag($0) }
                    }
                }

                Section(L10n.tr("settings.backupSection")) {
                    Button {
                        if env.requestProFeature(.depositDeductionAndCSV), let url = env.exportCSVFileURL() {
                            shareURL = url
                        }
                    } label: {
                        HStack {
                            Text(L10n.tr("settings.exportCSV")).foregroundColor(AppColors.ink)
                            Spacer()
                            if !env.isPro { ProBadge() }
                        }
                    }
                    Button(L10n.tr("settings.exportBackup")) {
                        if let url = env.exportBackupFileURL() { shareURL = url }
                    }
                    Button(L10n.tr("settings.importBackup")) { showingImporter = true }
                }

                Section(L10n.tr("settings.watermarkSection")) {
                    Toggle(L10n.tr("settings.showTimestamp"), isOn: $env.watermarkConfig.showTimestamp)
                    Toggle(L10n.tr("settings.showLocation"), isOn: $env.watermarkConfig.showLocation)
                    Toggle(L10n.tr("settings.showPhaseBadge"), isOn: $env.watermarkConfig.showPhaseBadge)
                    Toggle(L10n.tr("settings.use24Hour"), isOn: $env.watermarkConfig.use24HourClock)
                }

                Section(L10n.tr("settings.moreSection")) {
                    Button(L10n.tr("settings.replayOnboarding")) { env.replayOnboarding() }
                    Link(L10n.tr("settings.sisterApp"), destination: AppLinks.snapAfterURL)
                }

                Section(L10n.tr("settings.legalSection")) {
                    Link(L10n.tr("settings.support"), destination: AppLinks.supportURL)
                    Link(L10n.tr("settings.privacyPolicy"), destination: AppLinks.privacyPolicyURL)
                    Link(L10n.tr("settings.termsOfUse"), destination: AppLinks.termsOfUseURL)
                    Button(L10n.tr("settings.rateApp")) { requestReview() }
                    HStack {
                        Text(L10n.tr("settings.version"))
                        Spacer()
                        Text(appVersion).foregroundColor(AppColors.inkSecondary)
                    }
                }
            }
            .navigationTitle(L10n.tr("tab.settings"))
            .manageSubscriptionsSheet(isPresented: $showingManageSub)
            .sheet(isPresented: Binding(get: { shareURL != nil }, set: { if !$0 { shareURL = nil } })) {
                if let url = shareURL { ShareSheet(activityItems: [url]) }
            }
            .fileImporter(isPresented: $showingImporter, allowedContentTypes: [.json]) { result in
                if case .success(let url) = result {
                    do {
                        try env.importBackup(from: url)
                        notice = L10n.tr("settings.backupImported")
                        Haptics.success()
                    } catch {
                        env.lastErrorMessage = error.localizedDescription
                    }
                }
            }
            .alert(L10n.tr("common.ok"), isPresented: Binding(get: { notice != nil }, set: { if !$0 { notice = nil } })) {
                Button(L10n.tr("common.ok"), role: .cancel) {}
            } message: {
                Text(notice ?? "")
            }
            .onChange(of: selectedLogoItem) { item in
                guard let item = item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let img = UIImage(data: data),
                       let file = try? env.imageStore.savePNG(img) {
                        env.imageStore.deleteMedia(filename: env.owner.logoFilename)
                        env.owner.logoFilename = file
                    }
                }
            }
        }
    }
}
