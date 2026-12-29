import SwiftUI

struct InspectionsListView: View {
    @EnvironmentObject private var env: LeaseEnvironment
    @State private var searchText: String = ""
    @State private var selectedPhase: InspectionPhase? = nil
    @State private var showingNewSheet: Bool = false
    @State private var activeInspection: Inspection? = nil

    private var filtered: [Inspection] {
        env.store.searchInspections(query: searchText, phase: selectedPhase)
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                AppColors.canvas.ignoresSafeArea()

                if env.inspections.isEmpty {
                    emptyState
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            if env.inspections.contains(where: { !$0.isSample }) {
                                depositKPIStrip(summary: env.dashboardSummary)
                            }

                            if let remaining = LeasePaywallPolicy.remainingFreeProperties(existing: env.inspections, isPro: env.isPro) {
                                freeQuotaBanner(remaining: remaining)
                            }

                            phaseFilterBar

                            ForEach(filtered) { item in
                                NavigationLink(value: item) {
                                    InspectionRowCard(inspection: item, imageStore: env.imageStore)
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    if item.phase == .moveIn {
                                        Button {
                                            if env.canCreateNewInspectionOrShowPaywall() {
                                                activeInspection = env.startMoveOut(from: item)
                                            }
                                        } label: {
                                            Label(L10n.tr("inspections.startMoveOut"), systemImage: "arrow.right.circle")
                                        }
                                    }
                                    Button(role: .destructive) {
                                        env.deleteInspection(id: item.id)
                                    } label: {
                                        Label(L10n.tr("common.delete"), systemImage: "trash")
                                    }
                                }
                            }
                            .padding(.horizontal, 16)

                            Color.clear.frame(height: 92)
                        }
                        .padding(.top, 8)
                    }
                }

                StickyBottomDock {
                    Button {
                        if env.canCreateNewInspectionOrShowPaywall() {
                            showingNewSheet = true
                        }
                    } label: {
                        Label(L10n.tr("inspections.new"), systemImage: "plus.circle.fill")
                    }
                    .buttonStyle(FieldPrimaryButtonStyle())
                }
            }
            .navigationTitle(L10n.tr("inspections.title"))
            .searchable(text: $searchText, prompt: Text(L10n.tr("inspections.searchPlaceholder")))
            .navigationDestination(for: Inspection.self) { item in
                InspectionDetailView(inspectionID: item.id)
            }
            .navigationDestination(isPresented: Binding(
                get: { activeInspection != nil },
                set: { if !$0 { activeInspection = nil } }
            )) {
                if let item = activeInspection {
                    InspectionDetailView(inspectionID: item.id)
                }
            }
            .sheet(isPresented: $showingNewSheet) {
                NewInspectionSheet { created in
                    activeInspection = created
                }
                .environmentObject(env)
            }
        }
    }

    private func depositKPIStrip(summary: DepositDashboardSummary) -> some View {
        let code = env.owner.defaultCurrencyCode
        return HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(L10n.tr("dashboard.depositsProtected"))
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(AppColors.inkSecondary)
                Text(ReportIntegrityService.formatMoney(summary.totalProtectedDeposits, currencyCode: code))
                    .font(.system(size: 16, weight: .heavy).monospacedDigit())
                    .foregroundColor(AppColors.accent)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .fieldCard(padding: 11)

            VStack(alignment: .leading, spacing: 3) {
                Text(L10n.tr("dashboard.sealed"))
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(AppColors.inkSecondary)
                Text("\(summary.dualSignedCount)")
                    .font(.system(size: 16, weight: .heavy).monospacedDigit())
                    .foregroundColor(AppColors.verified)
            }
            .frame(width: 82, alignment: .leading)
            .fieldCard(padding: 11)

            VStack(alignment: .leading, spacing: 3) {
                Text(L10n.tr("dashboard.issues"))
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(AppColors.inkSecondary)
                Text("\(summary.totalFlaggedDamages)")
                    .font(.system(size: 16, weight: .heavy).monospacedDigit())
                    .foregroundColor(summary.totalFlaggedDamages > 0 ? AppColors.alert : AppColors.ink)
            }
            .frame(width: 78, alignment: .leading)
            .fieldCard(padding: 11)
        }
        .padding(.horizontal, 16)
    }

    private var phaseFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(title: L10n.tr("filter.all"), isSelected: selectedPhase == nil) { selectedPhase = nil }
                ForEach(InspectionPhase.allCases) { ph in
                    filterChip(title: L10n.tr(ph.localizationKey), isSelected: selectedPhase == ph) { selectedPhase = ph }
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private func filterChip(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(isSelected ? .white : AppColors.inkSecondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Capsule().fill(isSelected ? AppColors.ink : Color.white))
                .overlay(Capsule().stroke(isSelected ? Color.clear : AppColors.border, lineWidth: 1))
        }
    }

    private func freeQuotaBanner(remaining: Int) -> some View {
        Button {
            env.activePaywallTrigger = .unlimitedProperties
        } label: {
            HStack(spacing: 10) {
                Image(systemName: remaining > 0 ? "checkmark.shield.fill" : "lock.fill")
                    .foregroundColor(AppColors.accent)
                Text(L10n.format("inspections.freeQuotaFormat", remaining, LeasePaywallPolicy.freePropertyLimit))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(AppColors.ink)
                Spacer()
                Text(L10n.tr("common.upgrade"))
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(AppColors.accent)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(AppColors.accentTint))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(AppColors.accentBorder, lineWidth: 1))
        }
        .padding(.horizontal, 16)
    }

    private var emptyState: some View {
        VStack(spacing: 18) {
            Spacer()
            ZStack {
                Circle().fill(AppColors.accentTint).frame(width: 92, height: 92)
                Image(systemName: "house.and.flag.fill")
                    .font(.system(size: 38, weight: .semibold))
                    .foregroundColor(AppColors.accent)
            }
            VStack(spacing: 8) {
                Text(L10n.tr("inspections.emptyTitle"))
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(AppColors.ink)
                Text(L10n.tr("inspections.emptySubtitle"))
                    .font(.system(size: 15))
                    .foregroundColor(AppColors.inkSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)
            }
            Button {
                activeInspection = env.loadSampleInspection()
            } label: {
                Label(L10n.tr("inspections.trySample"), systemImage: "sparkles")
            }
            .buttonStyle(FieldSecondaryButtonStyle())
            .padding(.horizontal, 44)
            Spacer()
            Spacer()
        }
    }
}

struct InspectionRowCard: View {
    let inspection: Inspection
    let imageStore: ImageStorageService

    private var thumbnail: UIImage? {
        for room in inspection.rooms {
            if let img = imageStore.loadThumbnail(filename: room.moveOutPhoto?.filename, maxPixelSize: 220) { return img }
            if let img = imageStore.loadThumbnail(filename: room.moveInPhoto?.filename, maxPixelSize: 220) { return img }
        }
        return nil
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(AppColors.accentTint)
                    .frame(width: 68, height: 68)
                if let thumb = thumbnail {
                    Image(uiImage: thumb)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 68, height: 68)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                } else {
                    Image(systemName: inspection.propertyType.sfSymbolName)
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundColor(AppColors.accent)
                }
            }

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(inspection.displayTitle)
                        .font(.system(size: 15.5, weight: .bold))
                        .foregroundColor(AppColors.ink)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    PhasePill(phase: inspection.phase)
                }

                HStack(spacing: 6) {
                    Label(L10n.format("inspections.roomsCountFormat", inspection.rooms.count), systemImage: "square.grid.2x2")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(AppColors.inkSecondary)
                        .lineLimit(1)
                    Text("•").foregroundColor(AppColors.border)
                    Text(inspection.reportNumber)
                        .font(.system(size: 12, weight: .medium).monospacedDigit())
                        .foregroundColor(AppColors.inkSecondary)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    if inspection.securityDeposit > 0 {
                        Text(ReportIntegrityService.formatMoney(inspection.securityDeposit, currencyCode: inspection.currencyCode))
                            .font(.system(size: 13.5, weight: .bold).monospacedDigit())
                            .foregroundColor(AppColors.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                            .layoutPriority(1)
                    }
                }

                HStack(spacing: 6) {
                    if inspection.isDualSigned {
                        Label(L10n.tr("badge.sealed"), systemImage: "checkmark.seal.fill")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundColor(AppColors.verified)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(AppColors.verified.opacity(0.12)))
                    }
                    if inspection.missingMoveOutCount > 0 {
                        Label(L10n.format("inspections.missingOutFormat", inspection.missingMoveOutCount), systemImage: "camera.badge.ellipsis")
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundColor(AppColors.fair)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(AppColors.fair.opacity(0.14)))
                    }
                }
            }
        }
        .fieldCard(padding: 12)
    }
}
