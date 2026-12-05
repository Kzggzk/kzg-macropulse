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
        .tint(ObsidianTheme.champagne)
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
        appearance.backgroundColor = UIColor(red: 0.035, green: 0.035, blue: 0.043, alpha: 0.98)
        appearance.shadowColor = UIColor(white: 1.0, alpha: 0.07)

        let normalColor = UIColor(red: 0.388, green: 0.388, blue: 0.431, alpha: 1.0)
        let selectedColor = UIColor(red: 0.875, green: 0.714, blue: 0.416, alpha: 1.0)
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
