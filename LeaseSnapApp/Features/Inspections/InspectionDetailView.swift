import SwiftUI

struct InspectionDetailView: View {
    @EnvironmentObject private var env: LeaseEnvironment
    let inspectionID: UUID

    enum DetailSection: Int, CaseIterable {
        case rooms = 0
        case meters = 1
        case sign = 2
    }

    struct CameraTarget: Identifiable {
        let id = UUID()
        let roomID: UUID?
        let meterID: UUID?
        let isMoveOut: Bool
        let ghostImage: UIImage?
    }

    struct MarkupTarget: Identifiable {
        let id = UUID()
        let roomID: UUID
        let isMoveOut: Bool
    }

    struct SliderTarget: Identifiable {
        let id = UUID()
        let roomTitle: String
        let moveIn: UIImage
        let moveOut: UIImage
    }

    struct SignatureTarget: Identifiable {
        let id = UUID()
        let isLandlord: Bool
    }

    @AppStorage("leasesnap.dismissedSampleGuide") private var dismissedSampleGuide: Bool = false
    @State private var inspection: Inspection? = nil
    @State private var section: DetailSection = .rooms
    @State private var showingAddRoom = false
    @State private var newRoomTitle = ""
    @State private var cameraTarget: CameraTarget? = nil
    @State private var markupTarget: MarkupTarget? = nil
    @State private var sliderTarget: SliderTarget? = nil
    @State private var signatureTarget: SignatureTarget? = nil
    @State private var showingExportSheet = false
    @State private var moveOutClone: Inspection? = nil
    @State private var reminderNotice: String? = nil

    var body: some View {
        Group {
            if let current = inspection {
                contentView(current)
            } else {
                ProgressView()
            }
        }
        .background(AppColors.canvas.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            inspection = env.inspections.first { $0.id == inspectionID }
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                if let current = inspection {
                    Menu {
                        if current.phase == .moveIn {
                            Button {
                                if env.canCreateNewInspectionOrShowPaywall() {
                                    moveOutClone = env.startMoveOut(from: current)
                                }
                            } label: {
                                Label(L10n.tr("inspections.startMoveOut"), systemImage: "arrow.right.circle")
                            }
                        }
                        Menu {
                            Button(L10n.tr("reminder.in7Days")) { scheduleReminder(current, days: 7) }
                            Button(L10n.tr("reminder.in30Days")) { scheduleReminder(current, days: 30) }
                        } label: {
                            Label(L10n.tr("reminder.moveOutMenu"), systemImage: "bell.badge")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.system(size: 17, weight: .semibold))
                    }
                }
            }
        }
        .navigationDestination(isPresented: Binding(
            get: { moveOutClone != nil },
            set: { if !$0 { moveOutClone = nil } }
        )) {
            if let next = moveOutClone {
                InspectionDetailView(inspectionID: next.id)
            }
        }
        .alert(L10n.tr("rooms.addTitle"), isPresented: $showingAddRoom) {
            TextField(L10n.tr("rooms.namePlaceholder"), text: $newRoomTitle)
            Button(L10n.tr("common.cancel"), role: .cancel) { newRoomTitle = "" }
            Button(L10n.tr("common.add")) {
                guard var cur = inspection else { return }
                let cleaned = newRoomTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                if !cleaned.isEmpty {
                    cur.rooms.append(RoomItem(title: cleaned))
                    save(cur)
                }
                newRoomTitle = ""
            }
        }
        .alert(L10n.tr("reminder.scheduledTitle"), isPresented: Binding(
            get: { reminderNotice != nil },
            set: { if !$0 { reminderNotice = nil } }
        )) {
            Button(L10n.tr("common.ok"), role: .cancel) {}
        } message: {
            Text(reminderNotice ?? "")
        }
        .fullScreenCover(item: $cameraTarget) { target in
            GhostCameraView(
                isMoveOut: target.isMoveOut,
                ghostMoveInImage: target.ghostImage,
                onCaptured: { img in
                    Task { await attachPhoto(img, target: target) }
                }
            )
        }
        .fullScreenCover(item: $markupTarget) { target in
            if let cur = inspection,
               let room = cur.rooms.first(where: { $0.id == target.roomID }),
               let meta = (target.isMoveOut ? room.moveOutPhoto : room.moveInPhoto),
               let img = env.imageStore.loadImage(filename: meta.filename) {
                PhotoMarkupView(image: img, initialAnnotations: meta.annotations) { updatedNotes in
                    updateAnnotations(updatedNotes, roomID: target.roomID, isMoveOut: target.isMoveOut)
                }
            }
        }
        .fullScreenCover(item: $sliderTarget) { target in
            BeforeAfterSliderView(roomTitle: target.roomTitle, moveInImage: target.moveIn, moveOutImage: target.moveOut)
        }
        .sheet(item: $signatureTarget) { target in
            if let cur = inspection {
                SignaturePadView(
                    title: target.isLandlord ? L10n.tr("sig.landlordTitle") : L10n.tr("sig.tenantTitle"),
                    defaultSignerName: target.isLandlord ? cur.landlordName : cur.tenantName
                ) { img, name in
                    saveSignature(img, signerName: name, isLandlord: target.isLandlord)
                }
            }
        }
        .sheet(isPresented: $showingExportSheet) {
            if let cur = inspection {
                HandoverExportSheet(inspection: cur)
                    .environmentObject(env)
            }
        }
    }

    private func contentView(_ current: Inspection) -> some View {
        ZStack(alignment: .bottom) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    // Header
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(current.displayTitle)
                                    .font(.system(size: 19, weight: .bold))
                                    .foregroundColor(AppColors.ink)
                                Text(current.reportNumber)
                                    .font(.system(size: 12.5, weight: .bold).monospacedDigit())
                                    .foregroundColor(AppColors.accent)
                            }
                            Spacer()
                            PhasePill(phase: current.phase)
                        }

                        Picker("", selection: $section) {
                            Text(L10n.tr("tab.rooms")).tag(DetailSection.rooms)
                            Text(L10n.tr("tab.meters")).tag(DetailSection.meters)
                            Text(L10n.tr("tab.sign")).tag(DetailSection.sign)
                        }
                        .pickerStyle(.segmented)
                    }
                    .fieldCard()

                    if current.isSample && !dismissedSampleGuide {
                        sampleQuickGuideCard
                    }

                    switch section {
                    case .rooms:
                        roomsContent(current)
                    case .meters:
                        metersAndKeysContent(current)
                    case .sign:
                        signAndDepositContent(current)
                    }

                    Color.clear.frame(height: 92)
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
            }

            StickyBottomDock {
                Button {
                    showingExportSheet = true
                } label: {
                    Label(L10n.tr("export.cta"), systemImage: "doc.richtext.fill")
                }
                .buttonStyle(FieldPrimaryButtonStyle())
            }
        }
        .navigationTitle(current.unitLabel.isEmpty ? current.propertyAddress : current.unitLabel)
    }

    private var sampleQuickGuideCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "sparkles").foregroundColor(AppColors.accent)
                Text(L10n.tr("guide.sampleTitle"))
                    .font(.system(size: 13.5, weight: .heavy))
                    .foregroundColor(AppColors.ink)
                Spacer()
                Button {
                    withAnimation { dismissedSampleGuide = true }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(AppColors.inkSecondary)
                        .frame(width: 24, height: 24)
                        .background(Circle().fill(Color.white))
                }
            }
            guideRow("1", L10n.tr("guide.sampleStep1"))
            guideRow("2", L10n.tr("guide.sampleStep2"))
            guideRow("3", L10n.tr("guide.sampleStep3"))
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AppColors.accentTint))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(AppColors.accentBorder, lineWidth: 1))
    }

    private func guideRow(_ num: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(verbatim: num)
                .font(.system(size: 11, weight: .heavy))
                .foregroundColor(.white)
                .frame(width: 18, height: 18)
                .background(Circle().fill(AppColors.accent))
            Text(text)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundColor(AppColors.ink)
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private func roomsContent(_ current: Inspection) -> some View {
        HStack {
            Text(L10n.format("inspections.roomsCountFormat", current.rooms.count))
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(AppColors.inkSecondary)
            Spacer()
            Button {
                Haptics.selection()
                var copy = current
                for idx in copy.rooms.indices {
                    copy.rooms[idx].condition = .good
                }
                save(copy)
            } label: {
                Label(L10n.tr("rooms.markAllGood"), systemImage: "checkmark.circle.fill")
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundColor(AppColors.verified)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(AppColors.verified.opacity(0.12)))
            }
            .buttonStyle(.plain)
        }

        if current.missingMoveOutCount > 0,
           let pending = current.rooms.first(where: { $0.moveInPhoto != nil && $0.moveOutPhoto == nil }) {
            Button {
                let ghost = env.imageStore.loadImage(filename: pending.moveInPhoto?.filename)
                cameraTarget = CameraTarget(roomID: pending.id, meterID: nil, isMoveOut: true, ghostImage: ghost)
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "camera.badge.ellipsis").foregroundColor(AppColors.fair)
                    Text(L10n.format("rooms.missingMoveOutBannerFormat", current.missingMoveOutCount))
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(Color(hex: "#92400E"))
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold)).foregroundColor(AppColors.fair)
                }
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(hex: "#FEF3C7")))
            }
        }

        ForEach(current.rooms) { room in
            roomCard(room, inspection: current)
        }

        Button { showingAddRoom = true } label: {
            Label(L10n.tr("rooms.add"), systemImage: "plus.circle")
        }
        .buttonStyle(FieldSecondaryButtonStyle())
    }

    private func roomCard(_ room: RoomItem, inspection current: Inspection) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(room.title)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(AppColors.ink)
                Spacer()
                Menu {
                    ForEach(ConditionRating.allCases) { rating in
                        Button(L10n.tr(rating.localizationKey)) {
                            var copy = current
                            if let i = copy.rooms.firstIndex(where: { $0.id == room.id }) {
                                copy.rooms[i].condition = rating
                                save(copy)
                            }
                        }
                    }
                } label: {
                    ConditionPill(condition: room.condition)
                }
            }

            HStack(spacing: 10) {
                photoSlot(
                    title: L10n.tr("badge.moveIn"),
                    meta: room.moveInPhoto,
                    badgeColor: AppColors.moveInBadge,
                    onTapCapture: {
                        cameraTarget = CameraTarget(roomID: room.id, meterID: nil, isMoveOut: false, ghostImage: nil)
                    },
                    onTapMarkup: {
                        markupTarget = MarkupTarget(roomID: room.id, isMoveOut: false)
                    }
                )
                photoSlot(
                    title: L10n.tr("badge.moveOut"),
                    meta: room.moveOutPhoto,
                    badgeColor: AppColors.moveOutBadge,
                    onTapCapture: {
                        let ghost = env.imageStore.loadImage(filename: room.moveInPhoto?.filename)
                        cameraTarget = CameraTarget(roomID: room.id, meterID: nil, isMoveOut: true, ghostImage: ghost)
                    },
                    onTapMarkup: {
                        markupTarget = MarkupTarget(roomID: room.id, isMoveOut: true)
                    }
                )
            }

            if room.isPaired {
                Button {
                    if let mIn = env.imageStore.loadImage(filename: room.moveInPhoto?.filename),
                       let mOut = env.imageStore.loadImage(filename: room.moveOutPhoto?.filename) {
                        sliderTarget = SliderTarget(roomTitle: room.title, moveIn: mIn, moveOut: mOut)
                    }
                } label: {
                    Label(L10n.tr("rooms.compareSlider"), systemImage: "slider.horizontal.below.rectangle")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(AppColors.accent)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 10).fill(AppColors.accentTint))
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    defectTagPill(L10n.tr("rooms.tagClean"), tint: AppColors.verified) {
                        applyQuickTag(roomID: room.id, tag: L10n.tr("rooms.tagClean"), targetCondition: .good, current: current)
                    }
                    defectTagPill(L10n.tr("rooms.tagScuff"), tint: AppColors.fair) {
                        applyQuickTag(roomID: room.id, tag: L10n.tr("rooms.tagScuff"), targetCondition: .fair, onlyUpgradeCondition: true, current: current)
                    }
                    defectTagPill(L10n.tr("rooms.tagScratch"), tint: AppColors.alert) {
                        applyQuickTag(roomID: room.id, tag: L10n.tr("rooms.tagScratch"), targetCondition: .damaged, current: current)
                    }
                    defectTagPill(L10n.tr("rooms.tagStain"), tint: AppColors.fair) {
                        applyQuickTag(roomID: room.id, tag: L10n.tr("rooms.tagStain"), targetCondition: .fair, onlyUpgradeCondition: true, current: current)
                    }
                    defectTagPill(L10n.tr("rooms.tagCleaning"), tint: AppColors.accent) {
                        applyQuickTag(roomID: room.id, tag: L10n.tr("rooms.tagCleaning"), targetCondition: .fair, onlyUpgradeCondition: true, current: current)
                    }
                }
            }

            TextField(
                L10n.tr("rooms.notesPlaceholder"),
                text: Binding(
                    get: { room.notes },
                    set: { text in
                        var copy = current
                        if let i = copy.rooms.firstIndex(where: { $0.id == room.id }) {
                            copy.rooms[i].notes = text
                            save(copy)
                        }
                    }
                )
            )
            .font(.system(size: 13.5))
            .padding(9)
            .background(RoundedRectangle(cornerRadius: 10).fill(AppColors.canvas))
        }
        .fieldCard()
    }

    private func defectTagPill(_ title: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11.5, weight: .bold))
                .foregroundColor(tint)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(tint.opacity(0.11)))
                .overlay(Capsule().stroke(tint.opacity(0.32), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func applyQuickTag(
        roomID: UUID,
        tag: String,
        targetCondition: ConditionRating,
        onlyUpgradeCondition: Bool = false,
        current: Inspection
    ) {
        Haptics.selection()
        var copy = current
        guard let i = copy.rooms.firstIndex(where: { $0.id == roomID }) else { return }
        if onlyUpgradeCondition {
            if copy.rooms[i].condition == .good || copy.rooms[i].condition == .notApplicable {
                copy.rooms[i].condition = targetCondition
            }
        } else {
            copy.rooms[i].condition = targetCondition
        }
        let existing = copy.rooms[i].notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if existing.isEmpty {
            copy.rooms[i].notes = tag
        } else if !existing.localizedCaseInsensitiveContains(tag) {
            copy.rooms[i].notes = "\(existing), \(tag)"
        }
        save(copy)
    }

    private func photoSlot(
        title: String,
        meta: InspectionPhoto?,
        badgeColor: Color,
        onTapCapture: @escaping () -> Void,
        onTapMarkup: @escaping () -> Void
    ) -> some View {
        VStack(spacing: 6) {
            Button(action: onTapCapture) {
                ZStack(alignment: .topLeading) {
                    if let thumb = env.imageStore.loadThumbnail(filename: meta?.filename, maxPixelSize: 420) {
                        Image(uiImage: thumb)
                            .resizable()
                            .scaledToFill()
                            .frame(height: 112)
                            .frame(maxWidth: .infinity)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                    } else {
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(AppColors.canvas)
                            .frame(height: 112)
                            .overlay(
                                VStack(spacing: 5) {
                                    Image(systemName: "camera.fill").foregroundColor(AppColors.accent)
                                    Text(title).font(.system(size: 11, weight: .bold)).foregroundColor(AppColors.inkSecondary)
                                }
                            )
                    }
                    if meta != nil {
                        Text(title)
                            .font(.system(size: 9.5, weight: .heavy))
                            .foregroundColor(.white)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(badgeColor.opacity(0.92)))
                            .padding(6)
                    }
                }
            }
            .buttonStyle(.plain)

            if let m = meta {
                Button(action: onTapMarkup) {
                    HStack(spacing: 4) {
                        Image(systemName: "pencil.tip.crop.circle")
                        Text(m.annotations.isEmpty ? L10n.tr("markup.button") : L10n.format("markup.countFormat", m.annotations.count))
                    }
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(m.annotations.isEmpty ? AppColors.inkSecondary : AppColors.alert)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func metersAndKeysContent(_ current: Inspection) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(L10n.tr("meters.sectionTitle"), systemImage: "gauge.with.dots.needle.33percent")
                    .font(.system(size: 15, weight: .bold))
                Spacer()
                if !env.isPro && !current.isSample { ProBadge() }
            }

            ForEach(current.meters) { meter in
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: meter.kind.sfSymbolName).foregroundColor(AppColors.accent)
                        Text(L10n.tr(meter.kind.localizationKey))
                            .font(.system(size: 14.5, weight: .bold))
                        Spacer()
                        Button {
                            if current.isSample || env.requestProFeature(.utilityMetersAndKeys) {
                                cameraTarget = CameraTarget(roomID: nil, meterID: meter.id, isMoveOut: false, ghostImage: nil)
                            }
                        } label: {
                            Label(meter.photoFilename == nil ? L10n.tr("meters.snapPhoto") : L10n.tr("meters.retake"), systemImage: "camera")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(AppColors.accent)
                        }
                    }

                    HStack(spacing: 8) {
                        TextField(L10n.tr("meters.numberPlaceholder"), text: Binding(
                            get: { meter.meterNumber },
                            set: { val in
                                var copy = current
                                if let i = copy.meters.firstIndex(where: { $0.id == meter.id }) {
                                    copy.meters[i].meterNumber = val
                                    save(copy)
                                }
                            }
                        ))
                        .font(.system(size: 13))
                        .padding(8)
                        .background(RoundedRectangle(cornerRadius: 8).fill(AppColors.canvas))

                        TextField(L10n.format("meters.readingPlaceholderFormat", meter.unit), text: Binding(
                            get: { meter.reading },
                            set: { val in
                                var copy = current
                                if let i = copy.meters.firstIndex(where: { $0.id == meter.id }) {
                                    copy.meters[i].reading = val
                                    copy.meters[i].recordedAt = Date()
                                    save(copy)
                                }
                            }
                        ))
                        .font(.system(size: 13).monospacedDigit())
                        .keyboardType(.decimalPad)
                        .padding(8)
                        .background(RoundedRectangle(cornerRadius: 8).fill(AppColors.canvas))
                    }

                    if let thumb = env.imageStore.loadThumbnail(filename: meter.photoFilename, maxPixelSize: 320) {
                        Image(uiImage: thumb)
                            .resizable()
                            .scaledToFill()
                            .frame(height: 92)
                            .frame(maxWidth: .infinity)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
                if meter.id != current.meters.last?.id { Divider() }
            }
        }
        .fieldCard()

        VStack(alignment: .leading, spacing: 12) {
            Label(L10n.tr("tab.keys"), systemImage: "key.fill")
                .font(.system(size: 15, weight: .bold))

            ForEach(current.keys) { key in
                HStack {
                    Text(key.label)
                        .font(.system(size: 14.5, weight: .semibold))
                    Spacer()
                    Stepper(value: Binding(
                        get: { key.count },
                        set: { val in
                            var copy = current
                            if let i = copy.keys.firstIndex(where: { $0.id == key.id }) {
                                copy.keys[i].count = max(0, val)
                                save(copy)
                            }
                        }
                    ), in: 0...20) {
                        Text("\(key.count)")
                            .font(.system(size: 15, weight: .bold).monospacedDigit())
                            .foregroundColor(AppColors.accent)
                    }
                    .frame(width: 140)
                }
            }
        }
        .fieldCard()
    }

    @ViewBuilder
    private func signAndDepositContent(_ current: Inspection) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L10n.tr("deposit.summaryTitle"))
                    .font(.system(size: 15, weight: .bold))
                Spacer()
                if !env.isPro && !current.isSample { ProBadge() }
            }
            HStack {
                Text(L10n.tr("field.deposit"))
                Spacer()
                Text(ReportIntegrityService.formatMoney(current.securityDeposit, currencyCode: current.currencyCode))
                    .font(.system(size: 15, weight: .bold).monospacedDigit())
            }
            HStack {
                Text(L10n.tr("deposit.deductions"))
                Spacer()
                Text("-\(ReportIntegrityService.formatMoney(current.totalDeductions, currencyCode: current.currencyCode))")
                    .font(.system(size: 15, weight: .bold).monospacedDigit())
                    .foregroundColor(current.totalDeductions > 0 ? AppColors.alert : AppColors.inkSecondary)
            }
            Divider()
            HStack {
                Text(L10n.tr("pdf.estRefund")).font(.system(size: 16, weight: .heavy))
                Spacer()
                Text(ReportIntegrityService.formatMoney(current.estimatedDepositRefund, currencyCode: current.currencyCode))
                    .font(.system(size: 18, weight: .heavy).monospacedDigit())
                    .foregroundColor(AppColors.accent)
            }

            if !current.rooms.isEmpty {
                Divider()
                ForEach(current.rooms) { room in
                    HStack {
                        Text(room.title).font(.system(size: 13.5))
                        Spacer()
                        TextField("0", text: Binding(
                            get: { room.estimatedDeduction > 0 ? "\(room.estimatedDeduction)" : "" },
                            set: { val in
                                if current.isSample || env.requestProFeature(.depositDeductionAndCSV) {
                                    var copy = current
                                    if let i = copy.rooms.firstIndex(where: { $0.id == room.id }) {
                                        copy.rooms[i].estimatedDeduction = max(0, ReportIntegrityService.parseLocalizedDecimal(val) ?? 0)
                                        save(copy)
                                    }
                                }
                            }
                        ))
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 90)
                        .padding(6)
                        .background(RoundedRectangle(cornerRadius: 8).fill(AppColors.canvas))
                    }
                }
            }
        }
        .fieldCard()

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(L10n.tr("pdf.dualSignatures"))
                    .font(.system(size: 15, weight: .bold))
                Spacer()
                if !env.isPro && !current.isSample { ProBadge() }
            }

            signatureRow(title: L10n.tr("field.landlord"), record: current.landlordSignature) {
                if current.isSample || env.requestProFeature(.dualSignatureAndSeal) {
                    signatureTarget = SignatureTarget(isLandlord: true)
                }
            }

            signatureRow(title: L10n.tr("field.tenant"), record: current.tenantSignature) {
                if current.isSample || env.requestProFeature(.dualSignatureAndSeal) {
                    signatureTarget = SignatureTarget(isLandlord: false)
                }
            }

            let seal = ReportIntegrityService.shortSealDisplay(ReportIntegrityService.generateSealHash(for: current))
            HStack(spacing: 8) {
                Image(systemName: "lock.shield.fill").foregroundColor(AppColors.verified)
                Text("SHA-256: \(seal)")
                    .font(.system(size: 12, weight: .bold).monospaced())
                    .foregroundColor(AppColors.inkSecondary)
                Spacer()
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 10).fill(AppColors.verified.opacity(0.08)))
        }
        .fieldCard()
    }

    private func signatureRow(title: String, record: SignatureRecord?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 14, weight: .bold)).foregroundColor(AppColors.ink)
                    Text(record?.signerName ?? L10n.tr("sig.tapToSign"))
                        .font(.system(size: 12.5))
                        .foregroundColor(record != nil ? AppColors.verified : AppColors.inkSecondary)
                }
                Spacer()
                if let rec = record, let img = env.imageStore.loadImage(filename: rec.filename) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 84, height: 34)
                } else {
                    Image(systemName: "signature").foregroundColor(AppColors.accent)
                }
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 12).fill(AppColors.canvas))
        }
        .buttonStyle(.plain)
    }

    private func save(_ updated: Inspection) {
        var sealed = updated
        sealed.sealHash = ReportIntegrityService.generateSealHash(for: sealed)
        inspection = sealed
        env.updateInspection(sealed)
    }

    private func attachPhoto(_ image: UIImage, target: CameraTarget) async {
        guard var cur = inspection else { return }
        let loc = await env.locationService.captureCurrentLocation(timeoutSeconds: 2.0)
        guard let filename = try? env.imageStore.saveJPEG(image) else { return }

        if let mID = target.meterID, let i = cur.meters.firstIndex(where: { $0.id == mID }) {
            env.imageStore.deleteMedia(filename: cur.meters[i].photoFilename)
            cur.meters[i].photoFilename = filename
            cur.meters[i].recordedAt = Date()
            save(cur)
            return
        }

        if let rID = target.roomID, let i = cur.rooms.firstIndex(where: { $0.id == rID }) {
            let meta = InspectionPhoto(filename: filename, capturedAt: Date(), latitude: loc?.latitude, longitude: loc?.longitude, addressLabel: loc?.addressLabel)
            if target.isMoveOut {
                env.imageStore.deleteMedia(filename: cur.rooms[i].moveOutPhoto?.filename)
                cur.rooms[i].moveOutPhoto = meta
            } else {
                env.imageStore.deleteMedia(filename: cur.rooms[i].moveInPhoto?.filename)
                cur.rooms[i].moveInPhoto = meta
            }
            save(cur)
        }
    }

    private func updateAnnotations(_ notes: [DamageAnnotation], roomID: UUID, isMoveOut: Bool) {
        guard var cur = inspection, let i = cur.rooms.firstIndex(where: { $0.id == roomID }) else { return }
        if isMoveOut {
            cur.rooms[i].moveOutPhoto?.annotations = notes
        } else {
            cur.rooms[i].moveInPhoto?.annotations = notes
        }
        save(cur)
    }

    private func saveSignature(_ img: UIImage, signerName: String, isLandlord: Bool) {
        guard var cur = inspection, let filename = try? env.imageStore.savePNG(img) else { return }
        let rec = SignatureRecord(signerName: signerName, filename: filename, signedAt: Date())
        if isLandlord {
            env.imageStore.deleteMedia(filename: cur.landlordSignature?.filename)
            cur.landlordSignature = rec
            cur.landlordName = signerName
        } else {
            env.imageStore.deleteMedia(filename: cur.tenantSignature?.filename)
            cur.tenantSignature = rec
            cur.tenantName = signerName
        }
        save(cur)
    }

    private func scheduleReminder(_ cur: Inspection, days: Int) {
        Task {
            let ok = await ReminderNotificationService.scheduleMoveOutReminder(inspection: cur, daysFromNow: days)
            if ok {
                Haptics.success()
                reminderNotice = L10n.format("reminder.scheduledFormat", days)
            }
        }
    }
}
