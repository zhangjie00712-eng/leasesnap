import SwiftUI

struct NewInspectionSheet: View {
    @EnvironmentObject private var env: LeaseEnvironment
    @Environment(\.dismiss) private var dismiss

    let onCreated: (Inspection) -> Void

    @State private var propertyAddress: String = ""
    @State private var unitLabel: String = ""
    @State private var propertyType: PropertyType = .apartment
    @State private var phase: InspectionPhase = .moveIn
    @State private var leaseDate: Date = Date()
    @State private var landlordName: String = ""
    @State private var tenantName: String = ""
    @State private var depositText: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section(L10n.tr("new.propertySection")) {
                    TextField(L10n.tr("new.addressPlaceholder"), text: $propertyAddress)
                    TextField(L10n.tr("new.unitPlaceholder"), text: $unitLabel)
                    Picker(L10n.tr("new.type"), selection: $propertyType) {
                        ForEach(PropertyType.allCases) { pt in
                            Label(L10n.tr(pt.localizationKey), systemImage: pt.sfSymbolName).tag(pt)
                        }
                    }
                    Picker(L10n.tr("new.phase"), selection: $phase) {
                        ForEach(InspectionPhase.allCases) { ph in
                            Text(L10n.tr(ph.localizationKey)).tag(ph)
                        }
                    }
                    DatePicker(L10n.tr("new.date"), selection: $leaseDate, displayedComponents: .date)
                }

                Section(L10n.tr("new.partiesSection")) {
                    TextField(L10n.tr("field.landlord"), text: $landlordName)
                    TextField(L10n.tr("field.tenant"), text: $tenantName)
                    TextField(L10n.format("new.depositPlaceholderFormat", env.owner.defaultCurrencyCode), text: $depositText)
                        .keyboardType(.decimalPad)
                }
            }
            .navigationTitle(L10n.tr("inspections.new"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.tr("common.cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.tr("common.create")) {
                        let deposit = ReportIntegrityService.parseLocalizedDecimal(depositText) ?? 0
                        let created = env.createInspection(
                            propertyAddress: propertyAddress,
                            unitLabel: unitLabel,
                            propertyType: propertyType,
                            phase: phase,
                            leaseDate: leaseDate,
                            landlordName: landlordName,
                            tenantName: tenantName,
                            securityDeposit: deposit
                        )
                        Haptics.success()
                        dismiss()
                        onCreated(created)
                    }
                    .disabled(propertyAddress.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .font(.system(size: 16, weight: .bold))
                }
            }
            .onAppear {
                propertyType = env.owner.defaultPropertyType
                if env.owner.defaultRole == .landlord || env.owner.defaultRole == .host {
                    landlordName = env.owner.displayName
                } else {
                    tenantName = env.owner.displayName
                }
            }
        }
        .preferredColorScheme(.light)
    }
}
