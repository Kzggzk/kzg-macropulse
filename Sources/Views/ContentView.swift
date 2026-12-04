import SwiftUI
import UIKit

@MainActor
public struct ContentView: View {
    @ObservedObject var viewModel: MacroPulseViewModel
    @Environment(\.scenePhase) private var scenePhase

    private static var didConfigureAppearance = false

    public init(viewModel: MacroPulseViewModel) {
        self.viewModel = viewModel
        Self.configureObsidianTabBarAppearanceIfNeeded()
    }

    private var l10n: L10n { viewModel.l10n }

    public var body: some View {
        TabView(selection: $viewModel.selectedTab) {
            RadarView(viewModel: viewModel)
                .tabItem {
                    Label(l10n.tabRadar, systemImage: "scope")
                }
                .tag(AppTab.radar)

            StressLabView(viewModel: viewModel)
                .tabItem {
                    Label(l10n.tabStress, systemImage: "slider.horizontal.3")
                }
                .tag(AppTab.stress)

            MacroCalendarView(viewModel: viewModel)
                .tabItem {
                    Label(l10n.tabCalendar, systemImage: "calendar.badge.clock")
                }
                .tag(AppTab.calendar)

            BriefPosterView(viewModel: viewModel)
                .tabItem {
                    Label(l10n.tabBrief, systemImage: "doc.richtext")
                }
                .tag(AppTab.brief)
        }
        .tint(ObsidianTheme.amber)
        .preferredColorScheme(.dark)
        .sheet(item: $viewModel.selectedAsset) { asset in
            AssetDetailSheet(asset: asset, viewModel: viewModel)
                .environment(\.locale, viewModel.locale)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(ObsidianTheme.bgDeep)
        }
        .task {
            await viewModel.onAppAppear()
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                Task {
                    await viewModel.handleScenePhaseActive()
                }
            } else if newPhase == .background {
                HapticsManager.shared.pauseForBackground()
            }
        }
        .onOpenURL { url in
            viewModel.handleDeepLink(url)
        }
    }

    private static func configureObsidianTabBarAppearanceIfNeeded() {
        guard !didConfigureAppearance else { return }
        didConfigureAppearance = true

        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(red: 0.043, green: 0.055, blue: 0.082, alpha: 0.98)
        appearance.shadowColor = UIColor(white: 1.0, alpha: 0.09)

        let normalColor = UIColor(red: 0.45, green: 0.51, blue: 0.61, alpha: 1.0)
        let selectedColor = UIColor(red: 0.961, green: 0.651, blue: 0.137, alpha: 1.0)
        let normalAttrs: [NSAttributedString.Key: Any] = [.foregroundColor: normalColor]
        let selectedAttrs: [NSAttributedString.Key: Any] = [.foregroundColor: selectedColor]

        for itemAppearance in [
            appearance.stackedLayoutAppearance,
            appearance.inlineLayoutAppearance,
            appearance.compactInlineLayoutAppearance
        ] {
            itemAppearance.normal.iconColor = normalColor
            itemAppearance.normal.titleTextAttributes = normalAttrs
            itemAppearance.selected.iconColor = selectedColor
            itemAppearance.selected.titleTextAttributes = selectedAttrs
        }

        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }
}
