import SwiftUI
import UIKit

@MainActor
public struct ContentView: View {
    @ObservedObject var viewModel: MacroPulseViewModel
    @Environment(\.scenePhase) private var scenePhase

    private static var didConfigureAppearance = false

    public init(viewModel: MacroPulseViewModel) {
        self.viewModel = viewModel
        Self.configureAdaptiveTabBarAppearanceIfNeeded()
    }

    private var l10n: L10n { viewModel.l10n }

    public var body: some View {
        TabView(selection: $viewModel.selectedTab) {
            RadarView(viewModel: viewModel)
                .tabItem {
                    Label(l10n.tabRadar, systemImage: "scope")
                }
                .tag(AppTab.radar)
                .toolbarBackground(ObsidianTheme.bgDeep, for: .tabBar)
                .toolbarBackground(.visible, for: .tabBar)

            StressLabView(viewModel: viewModel)
                .tabItem {
                    Label(l10n.tabStress, systemImage: "slider.horizontal.3")
                }
                .tag(AppTab.stress)
                .toolbarBackground(ObsidianTheme.bgDeep, for: .tabBar)
                .toolbarBackground(.visible, for: .tabBar)

            MacroCalendarView(viewModel: viewModel)
                .tabItem {
                    Label(l10n.tabCalendar, systemImage: "calendar.badge.clock")
                }
                .tag(AppTab.calendar)
                .toolbarBackground(ObsidianTheme.bgDeep, for: .tabBar)
                .toolbarBackground(.visible, for: .tabBar)

            BriefPosterView(viewModel: viewModel)
                .tabItem {
                    Label(l10n.tabBrief, systemImage: "doc.richtext")
                }
                .tag(AppTab.brief)
                .toolbarBackground(ObsidianTheme.bgDeep, for: .tabBar)
                .toolbarBackground(.visible, for: .tabBar)
        }
        .tint(ObsidianTheme.champagne)
        .safeAreaInset(edge: .top, spacing: 0) {
            Color.clear
                .frame(height: 1)
                .background(
                    LinearGradient(
                        stops: [
                            .init(color: ObsidianTheme.bgDeep, location: 0.0),
                            .init(color: ObsidianTheme.bgDeep.opacity(0.94), location: 0.78),
                            .init(color: ObsidianTheme.bgDeep.opacity(0.0), location: 1.0)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    ignoresSafeAreaEdges: .top
                )
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .preferredColorScheme(viewModel.preferredColorScheme)
        .sheet(item: $viewModel.selectedAsset) { asset in
            AssetDetailSheet(asset: asset, viewModel: viewModel)
                .environment(\.locale, viewModel.locale)
                .preferredColorScheme(viewModel.preferredColorScheme)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(ObsidianTheme.bgDeep)
        }
        .sheet(item: $viewModel.activeV106Sheet) { sheet in
            v106SheetContent(for: sheet)
                .environment(\.locale, viewModel.locale)
                .preferredColorScheme(viewModel.preferredColorScheme)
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

    @ViewBuilder
    private func v106SheetContent(for sheet: ActiveV106Sheet) -> some View {
        switch sheet {
        case .yieldCurve:
            YieldCurveSheet(
                snapshot: viewModel.snapshot,
                isChinese: l10n.isChinese,
                onSelectAsset: { asset in
                    viewModel.openAssetFromSheet(asset)
                }
            )
        case .spreadRatio(let ratioID):
            SpreadRatioSheet(
                ratioID: ratioID,
                snapshot: viewModel.snapshot,
                isChinese: l10n.isChinese,
                onSelectAsset: { asset in
                    viewModel.openAssetFromSheet(asset)
                }
            )
        case .search:
            MarketSearchSheet(
                snapshot: viewModel.snapshot,
                isChinese: l10n.isChinese,
                onSelectResult: { result in
                    viewModel.handleSearchResult(result)
                }
            )
        case .arcade:
            MacroArcadeSheet(
                snapshot: viewModel.snapshot,
                arcadeState: viewModel.arcadeState,
                isChinese: l10n.isChinese,
                onSubmitCall: { asset, direction, note in
                    viewModel.submitArcadeCall(asset: asset, direction: direction, note: note)
                },
                onAnswerQuiz: { questionID, selectedIndex in
                    viewModel.answerArcadeQuiz(questionID: questionID, selectedIndex: selectedIndex)
                },
                onReplayCrisis: { question in
                    viewModel.replayCrisisFromSheet(question)
                }
            )
        case .ritual:
            MorningRitualSheet(
                slides: viewModel.ritualDeck,
                alreadyCheckedInToday: viewModel.hasCheckedInToday,
                streak: viewModel.arcadeState.currentStreak,
                isChinese: l10n.isChinese,
                onCompleteCheckIn: {
                    viewModel.completeMorningRitualCheckIn()
                }
            )
        case .duel(let assetA, let assetB):
            AssetDuelSheet(
                initialAssetA: assetA,
                initialAssetB: assetB,
                snapshot: viewModel.snapshot,
                isChinese: l10n.isChinese,
                onSelectAsset: { asset in
                    viewModel.openAssetFromSheet(asset)
                }
            )
        case .customDeskComposer:
            CustomDeskComposerSheet(
                existingDesks: viewModel.customDesks,
                isChinese: l10n.isChinese,
                onSaveDesk: { desk in
                    viewModel.saveCustomDesk(desk)
                },
                onDeleteDesk: { id in
                    viewModel.deleteCustomDesk(id: id)
                }
            )
        }
    }

    nonisolated private static func makeAdaptiveTabBarColors() -> (
        background: UIColor,
        shadow: UIColor,
        normal: UIColor,
        selected: UIColor
    ) {
        let background = UIColor { traits in
            traits.userInterfaceStyle == .light
                ? UIColor(red: 0.976, green: 0.965, blue: 0.941, alpha: 0.98)
                : UIColor(red: 0.035, green: 0.035, blue: 0.043, alpha: 0.98)
        }
        let shadow = UIColor { traits in
            traits.userInterfaceStyle == .light
                ? UIColor(red: 0.078, green: 0.082, blue: 0.102, alpha: 0.10)
                : UIColor(white: 1.0, alpha: 0.07)
        }
        let normal = UIColor { traits in
            traits.userInterfaceStyle == .light
                ? UIColor(red: 0.522, green: 0.533, blue: 0.580, alpha: 1.0)
                : UIColor(red: 0.388, green: 0.388, blue: 0.431, alpha: 1.0)
        }
        let selected = UIColor { traits in
            traits.userInterfaceStyle == .light
                ? UIColor(red: 0.604, green: 0.447, blue: 0.157, alpha: 1.0)
                : UIColor(red: 0.875, green: 0.714, blue: 0.416, alpha: 1.0)
        }
        return (background, shadow, normal, selected)
    }

    private static func configureAdaptiveTabBarAppearanceIfNeeded() {
        guard !didConfigureAppearance else { return }
        didConfigureAppearance = true

        let colors = Self.makeAdaptiveTabBarColors()
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = colors.background
        appearance.shadowColor = colors.shadow

        let normalAttrs: [NSAttributedString.Key: Any] = [.foregroundColor: colors.normal]
        let selectedAttrs: [NSAttributedString.Key: Any] = [.foregroundColor: colors.selected]

        for itemAppearance in [
            appearance.stackedLayoutAppearance,
            appearance.inlineLayoutAppearance,
            appearance.compactInlineLayoutAppearance
        ] {
            itemAppearance.normal.iconColor = colors.normal
            itemAppearance.normal.titleTextAttributes = normalAttrs
            itemAppearance.selected.iconColor = colors.selected
            itemAppearance.selected.titleTextAttributes = selectedAttrs
        }

        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }
}
