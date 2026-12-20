import SwiftUI

@MainActor
public struct ContentView: View {
    @ObservedObject var viewModel: MacroPulseViewModel
    @Environment(\.scenePhase) private var scenePhase

    public init(viewModel: MacroPulseViewModel) {
        self.viewModel = viewModel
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
        .sheet(
            item: $viewModel.activeSheet,
            onDismiss: {
                viewModel.handleActiveSheetDismissed()
            }
        ) { sheet in
            activeSheetContent(for: sheet)
                .environment(\.locale, viewModel.locale)
                .preferredColorScheme(viewModel.preferredColorScheme)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(ObsidianTheme.bgDeep)
        }
        .onAppear {
            viewModel.isSheetHostMounted = true
        }
        .onDisappear {
            viewModel.isSheetHostMounted = false
        }
        .task {
            await viewModel.onAppAppear()
        }
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .active:
                Task {
                    await viewModel.handleScenePhaseActive()
                }
            case .inactive:
                HapticsManager.shared.pauseForBackground()
            case .background:
                HapticsManager.shared.pauseForBackground()
                viewModel.cancelInFlightFetches()
            @unknown default:
                HapticsManager.shared.pauseForBackground()
            }
        }
        .onOpenURL { url in
            viewModel.handleDeepLink(url)
        }
    }

    @ViewBuilder
    private func activeSheetContent(for sheet: ActiveAppSheet) -> some View {
        switch sheet {
        case .assetDetail:
            AssetDetailSheet(
                asset: viewModel.selectedAsset ?? viewModel.lastPresentedAsset,
                viewModel: viewModel
            )
        case .v106(let v106Sheet):
            v106SheetContent(for: v106Sheet)
        case .alerts:
            MacroAlertsSheet(viewModel: viewModel)
        case .encyclopedia(let regime):
            QuadrantEncyclopediaSheet(initialRegime: regime, viewModel: viewModel)
        case .regimeLedger:
            RegimeHistoryLedgerSheet(viewModel: viewModel)
        case .briefPosterPreview:
            FullPosterPreviewSheet(viewModel: viewModel)
        case .changelog:
            MacroPulseChangelogSheet(viewModel: viewModel)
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
}
