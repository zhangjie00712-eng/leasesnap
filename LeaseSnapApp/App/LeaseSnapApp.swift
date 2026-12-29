import StoreKit
import SwiftUI

@main
struct LeaseSnapApp: App {
    @StateObject private var env = LeaseEnvironment()
    @Environment(\.requestReview) private var requestReview

    var body: some Scene {
        WindowGroup {
            TabView {
                InspectionsListView()
                    .tabItem {
                        Label(L10n.tr("tab.inspections"), systemImage: "house.fill")
                    }

                SettingsView()
                    .tabItem {
                        Label(L10n.tr("tab.settings"), systemImage: "gearshape.fill")
                    }
            }
            .tint(AppColors.accent)
            .preferredColorScheme(.light)
            .environmentObject(env)
            .fullScreenCover(isPresented: Binding(
                get: { !env.hasCompletedOnboarding },
                set: { presented in
                    if !presented && !env.hasCompletedOnboarding {
                        env.completeOnboarding()
                    }
                }
            )) {
                OnboardingFlowView()
                    .preferredColorScheme(.light)
                    .environmentObject(env)
            }
            .sheet(item: $env.activePaywallTrigger) { trigger in
                PaywallView(trigger: trigger)
                    .preferredColorScheme(.light)
                    .environmentObject(env)
            }
            .onChange(of: env.shouldRequestReview) { shouldAsk in
                if shouldAsk {
                    env.shouldRequestReview = false
                    requestReview()
                }
            }
            .alert(
                L10n.tr("common.error"),
                isPresented: Binding(
                    get: { env.lastErrorMessage != nil },
                    set: { if !$0 { env.lastErrorMessage = nil } }
                )
            ) {
                Button(L10n.tr("common.ok"), role: .cancel) {}
            } message: {
                Text(env.lastErrorMessage ?? "")
            }
        }
    }
}
