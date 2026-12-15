import Foundation
import SwiftUI
import WidgetKit

public enum AppTab: String, CaseIterable, Identifiable, Hashable, Sendable {
    case radar
    case stress
    case calendar
    case brief

    public var id: String { rawValue }
}

public enum RadarDisplayMode: String, CaseIterable, Identifiable, Hashable, Sendable {
    case grid
    case heatmap

    public var id: String { rawValue }
}

public enum RadarMetricPeriod: String, CaseIterable, Identifiable, Hashable, Sendable {
    case oneDay
    case thirtyDay

    public var id: String { rawValue }
}

public enum BriefPosterPage: String, CaseIterable, Identifiable, Hashable, Sendable {
    case executivePulse
    case attributionScorecard

    public var id: String { rawValue }

    public func title(isChinese: Bool) -> String {
        let l10n = L10n(isChinese: isChinese)
        switch self {
        case .executivePulse:
            return l10n.briefPagePulseTitle
        case .attributionScorecard:
            return l10n.briefPageScorecardTitle
        }
    }
}

@MainActor
public final class MacroPulseViewModel: ObservableObject {
    @Published public var selectedTab: AppTab = .radar
    @Published public var snapshot: MarketSnapshot
    @Published public var assessment: RegimeAssessment
    @Published public var isRefreshing: Bool = false
    @Published public var selectedAsset: MacroAssetID? = nil {
        didSet {
            if selectedAsset == nil && !assetNavigationStack.isEmpty {
                assetNavigationStack.removeAll()
            }
        }
    }
    @Published public var assetNavigationStack: [MacroAssetID] = []
    @Published public var selectedEncyclopediaRegime: MacroRegime? = nil
    @Published public var language: AppLanguage {
        didSet {
            persistLanguage(language)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
    @Published public var themeMode: AppThemeMode {
        didSet {
            SnapshotStore.saveThemeModeRaw(themeMode.rawValue)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
    @Published public var kzgSignatureEnabled: Bool {
        didSet {
            SnapshotStore.saveKzgSignatureEnabled(kzgSignatureEnabled)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    // Radar v2 display, Watchlist Pinning, v1.01 Factor Attribution & v1.02 Category Filter / 30D Scrubber
    @Published public var radarDisplayMode: RadarDisplayMode = .grid
    @Published public var radarMetricPeriod: RadarMetricPeriod = .oneDay
    @Published public var radarCategoryFilter: AssetCategory? = nil
    @Published public var pinnedAssets: [MacroAssetID] = []
    @Published public var selectedAttributionDimension: RegimeScoreDimension = .liquidity
    @Published public var isAttributionExpanded: Bool = false
    @Published public var selectedTrajectoryIndex: Int? = nil

    // v1.03 Macro Threshold Alerts
    @Published public var alertRules: [MacroAlertRule] = []
    @Published public var showAlertsSheet: Bool = false

    // v1.05 Watchlist Desks, Multi-Currency Overlay, Risk Budget & Regime History Tape
    @Published public var activeWatchlistDesk: MacroWatchlistDesk {
        didSet {
            SnapshotStore.saveActiveDeskRaw(activeWatchlistDesk.rawValue)
        }
    }
    @Published public var preferredCurrency: DisplayCurrency {
        didSet {
            SnapshotStore.savePreferredCurrencyRaw(preferredCurrency.rawValue)
        }
    }
    @Published public var maxDrawdownBudgetPercent: Double {
        didSet {
            let clamped = maxDrawdownBudgetPercent.isFinite
                ? min(max(maxDrawdownBudgetPercent, 2.0), 25.0)
                : 8.0
            if clamped != maxDrawdownBudgetPercent {
                maxDrawdownBudgetPercent = clamped
            }
            SnapshotStore.saveRiskBudgetPercent(clamped)
        }
    }
    @Published public var regimeLedger: [RegimeLedgerEntry] = []
    @Published public var showRegimeLedgerSheet: Bool = false

    // Stress Lab v2 state (4-factor + Custom Scenarios + Educational Mix + Catalyst Simulation + v1.03 Compare A vs B)
    @Published public var shocks: ShockParameters = .neutral
    @Published public var activePresetID: String? = nil
    @Published public var activeCustomScenarioID: String? = nil
    @Published public var activeCatalystTitle: String? = nil
    @Published public var activeCatalystRationale: String? = nil
    @Published public var savedScenarios: [SavedStressScenario] = []
    @Published public var educationalMix: EducationalAssetMix = .balancedDefault
    @Published public var selectedCorrRow: MacroAssetID = .us10y
    @Published public var selectedCorrCol: MacroAssetID = .gold
    @Published public var isCompareModeEnabled: Bool = false
    @Published public var compareScenarioAID: String
    @Published public var compareScenarioBID: String

    // Calendar state
    @Published public var eventTierFilter: EventTier? = nil
    @Published public var eventCategoryFilter: EventCategory? = nil
    @Published public var scheduledEventIDs: Set<String> = []
    @Published public var notificationBanner: String? = nil

    // Brief Poster Studio v2, v1.03 2-Page Edition & Evolution Log
    @Published public var showBriefPosterPreview: Bool = false
    @Published public var showChangelogSheet: Bool = false
    @Published public var posterTheme: PosterTheme = .obsidianGold
    @Published public var briefPosterPage: BriefPosterPage = .executivePulse

    private let dataService: MacroDataService
    private let isUITestMode: Bool
    private var hasPerformedInitialLoad = false
    private var bannerDismissTask: Task<Void, Never>?

    public init(
        dataService: MacroDataService = MacroDataService(),
        initialSnapshot: MarketSnapshot? = nil
    ) {
        self.dataService = dataService
        let args = ProcessInfo.processInfo.arguments
        self.isUITestMode = args.contains("-UITestMode")

        let storedRaw = SnapshotStore.loadLanguageRaw()
        self.language = Self.resolveInitialLanguage(arguments: args, storedRaw: storedRaw)

        let storedThemeRaw = SnapshotStore.loadThemeModeRaw()
        self.themeMode = Self.resolveInitialThemeMode(arguments: args, storedRaw: storedThemeRaw)
        self.kzgSignatureEnabled = SnapshotStore.loadKzgSignatureEnabled()

        let startSnapshot = initialSnapshot ?? SnapshotStore.loadInitialSnapshot()
        let evaluated = RegimeEngine.evaluate(snapshot: startSnapshot)
        self.snapshot = startSnapshot
        self.assessment = evaluated
        self.pinnedAssets = SnapshotStore.loadPinnedAssets()
        self.savedScenarios = CustomScenarioStore.load()
        self.educationalMix = EducationalAssetMix.loadPersisted()
        self.alertRules = MacroAlertStore.load()

        let storedDeskRaw = SnapshotStore.loadActiveDeskRaw()
        self.activeWatchlistDesk = storedDeskRaw.flatMap(MacroWatchlistDesk.init(rawValue:)) ?? .all24

        let storedCurrencyRaw = SnapshotStore.loadPreferredCurrencyRaw()
        self.preferredCurrency = storedCurrencyRaw.flatMap(DisplayCurrency.init(rawValue:)) ?? .usd

        let initialBudget: Double
        if let storedBudget = SnapshotStore.loadRiskBudgetPercent(), storedBudget.isFinite {
            initialBudget = min(max(storedBudget, 2.0), 25.0)
        } else {
            initialBudget = 8.0
        }
        self.maxDrawdownBudgetPercent = initialBudget

        let defaultPair = ScenarioComparisonEngine.defaultPairIDs()
        self.compareScenarioAID = defaultPair.0
        self.compareScenarioBID = defaultPair.1

        self.regimeLedger = RegimeHistoryStore.record(
            snapshot: startSnapshot,
            assessment: evaluated,
            now: startSnapshot.updatedAt
        )
    }

    public static func resolveInitialLanguage(arguments: [String], storedRaw: String?) -> AppLanguage {
        if arguments.contains("-UITestEnglish") {
            return .en
        }
        if arguments.contains("-UITestChinese") {
            return .zhHans
        }
        if let idx = arguments.firstIndex(of: "-appLanguage"), idx + 1 < arguments.count {
            let value = arguments[idx + 1].trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if value.hasPrefix("zh") {
                return .zhHans
            } else if value.hasPrefix("en") {
                return .en
            }
        }
        if let storedRaw, let parsed = AppLanguage(rawValue: storedRaw) {
            return parsed
        }
        return .system
    }

    public static func resolveInitialThemeMode(arguments: [String], storedRaw: String?) -> AppThemeMode {
        if arguments.contains("-UITestLight") {
            return .light
        }
        if arguments.contains("-UITestDark") {
            return .dark
        }
        if let storedRaw, let parsed = AppThemeMode(rawValue: storedRaw) {
            return parsed
        }
        return .dark
    }

    public var preferredColorScheme: ColorScheme? {
        switch themeMode {
        case .dark:
            return .dark
        case .light:
            return .light
        case .system:
            return nil
        }
    }

    public func cycleThemeMode() {
        HapticsManager.shared.playSelection()
        withAnimation(.easeInOut(duration: 0.24)) {
            switch themeMode {
            case .dark:
                themeMode = .light
            case .light:
                themeMode = .system
            case .system:
                themeMode = .dark
            }
        }
    }

    public var locale: Locale {
        switch language {
        case .zhHans:
            return Locale(identifier: "zh_Hans")
        case .en:
            return Locale(identifier: "en_US")
        case .system:
            return Locale.autoupdatingCurrent
        }
    }

    public var l10n: L10n {
        L10n(language: language)
    }

    public var orderedAssets: [MacroAssetID] {
        let pinnedSet = Set(pinnedAssets)
        let unpinned = MacroAssetID.allCases.filter { !pinnedSet.contains($0) }
        return pinnedAssets + unpinned
    }

    public var filteredOrderedAssets: [MacroAssetID] {
        let deskAssets: [MacroAssetID] = activeWatchlistDesk == .all24
            ? orderedAssets
            : activeWatchlistDesk.assets(pinned: pinnedAssets)
        guard let filter = radarCategoryFilter else {
            return deskAssets
        }
        return deskAssets.filter { $0.category == filter }
    }

    public var inspectedTrajectoryPoint: RegimeTrajectoryPoint? {
        guard let idx = selectedTrajectoryIndex,
              idx >= 0,
              idx < assessment.trajectory.count else {
            return nil
        }
        return assessment.trajectory[idx]
    }

    public func selectTrajectoryCheckpoint(_ index: Int?) {
        HapticsManager.shared.playSelection()
        withAnimation(.spring(response: 0.30, dampingFraction: 0.84)) {
            guard let index, index >= 0, index < assessment.trajectory.count else {
                selectedTrajectoryIndex = nil
                return
            }
            if index == assessment.trajectory.count - 1 || selectedTrajectoryIndex == index {
                selectedTrajectoryIndex = nil
            } else {
                selectedTrajectoryIndex = index
            }
        }
    }

    public func isPinned(_ asset: MacroAssetID) -> Bool {
        pinnedAssets.contains(asset)
    }

    public func togglePin(_ asset: MacroAssetID) {
        HapticsManager.shared.playSelection()
        withAnimation(.spring(response: 0.30, dampingFraction: 0.84)) {
            if let idx = pinnedAssets.firstIndex(of: asset) {
                pinnedAssets.remove(at: idx)
            } else {
                pinnedAssets.insert(asset, at: 0)
            }
        }
        SnapshotStore.savePinnedAssets(pinnedAssets)
    }

    public var regimeAttribution: RegimeAttributionReport {
        RegimeAttributionEngine.analyze(snapshot: snapshot, assessment: assessment)
    }

    public var sessionDelta: SessionDeltaSummary? {
        RegimeHistoryStore.sessionDelta(current: assessment, entries: regimeLedger)
    }

    public var alertEvaluations: [MacroAlertEvaluation] {
        MacroAlertEngine.evaluate(rules: alertRules, snapshot: snapshot, assessment: assessment)
    }

    public var triggeredAlerts: [MacroAlertEvaluation] {
        MacroAlertEngine.triggeredAlerts(rules: alertRules, snapshot: snapshot, assessment: assessment)
    }

    public var simulation: StressSimulationResult {
        StressEngine.simulate(snapshot: snapshot, shocks: shocks)
    }

    public var educationalMixResult: EducationalMixSensitivityResult {
        StressEngine.simulateEducationalMix(mix: educationalMix, simulation: simulation)
    }

    public var riskBudgetEvaluation: RiskBudgetEvaluation {
        StressEngine.evaluateRiskBudget(
            maxDrawdownPercent: maxDrawdownBudgetPercent,
            mix: educationalMix,
            simulation: simulation
        )
    }

    public var historicalAnalogs: [HistoricalAnalogMatch] {
        StressEngine.matchHistoricalAnalogs(for: shocks)
    }

    public var transmissionChain: [TransmissionNode] {
        StressEngine.causalTransmissionChain(for: shocks, simulation: simulation)
    }

    public var portfolioTiltSolutions: [PortfolioTiltSolution] {
        StressEngine.portfolioTiltSolutions(currentMix: educationalMix, simulation: simulation)
    }

    public var comparisonOptions: [ComparisonScenarioOption] {
        ScenarioComparisonEngine.allOptions(currentShocks: shocks, savedScenarios: savedScenarios)
    }

    public var scenarioComparison: ScenarioComparisonResult {
        let options = comparisonOptions
        let fallbackOption = ComparisonScenarioOption(
            id: ScenarioComparisonEngine.currentFadersOptionID,
            titleEN: "Live Faders",
            titleZH: "当前推杆",
            shortCode: "LIVE",
            shocks: shocks,
            isCustom: true
        )
        let optionA = options.first(where: { $0.id == compareScenarioAID })
            ?? options.first
            ?? fallbackOption
        let optionB = options.first(where: { $0.id == compareScenarioBID })
            ?? options.first(where: { $0.id != optionA.id })
            ?? optionA
        return ScenarioComparisonEngine.compare(
            snapshot: snapshot,
            mix: educationalMix,
            optionA: optionA,
            optionB: optionB
        )
    }

    public var selectedCorrelationInsight: CorrelationInsight {
        StressEngine.correlationInsight(row: selectedCorrRow, col: selectedCorrCol)
    }

    public var filteredEvents: [MacroEvent] {
        MacroEventSchedule.upcomingEvents(
            tierFilter: eventTierFilter,
            categoryFilter: eventCategoryFilter
        )
    }

    public var recentEvents: [MacroEvent] {
        MacroEventSchedule.recentEvents(withinHours: 168)
    }

    public var nextMajorEvent: MacroEvent? {
        MacroEventSchedule.upcomingEvents(tierFilter: .tier1).first
            ?? MacroEventSchedule.upcomingEvents().first
    }

    public func onAppAppear() async {
        await syncPendingNotifications()
        guard !hasPerformedInitialLoad else { return }
        hasPerformedInitialLoad = true
        if !isUITestMode {
            await refreshLiveMarketData(userInitiated: false)
        }
    }

    /// Automatically refreshes stale quotes (>3 min old) and warms CoreHaptics upon foreground return.
    public func handleScenePhaseActive() async {
        HapticsManager.shared.warmUpIfSupported()
        await syncPendingNotifications()
        guard !isUITestMode, hasPerformedInitialLoad else { return }
        let age = Date().timeIntervalSince(snapshot.updatedAt)
        if age >= 180 || !snapshot.freshness.isLiveAny {
            await refreshLiveMarketData(userInitiated: false)
        }
    }

    public func refreshLiveMarketData(userInitiated: Bool = false) async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        let updated = await dataService.fetchLiveSnapshot(fallbackSnapshot: snapshot)
        let evaluated = RegimeEngine.evaluate(snapshot: updated)
        let updatedLedger = RegimeHistoryStore.record(
            snapshot: updated,
            assessment: evaluated,
            now: updated.updatedAt,
            existing: regimeLedger
        )
        withAnimation(.easeInOut(duration: 0.3)) {
            self.snapshot = updated
            self.assessment = evaluated
            self.regimeLedger = updatedLedger
            if let idx = self.selectedTrajectoryIndex, idx >= evaluated.trajectory.count {
                self.selectedTrajectoryIndex = nil
            }
        }

        WidgetCenter.shared.reloadAllTimelines()

        if userInitiated {
            HapticsManager.shared.playRefreshComplete(isLive: updated.freshness.isLiveAny)
        }
    }

    public func loadTimeframeHistory(
        for asset: MacroAssetID,
        timeframe: ChartTimeframe
    ) async -> (points: [PricePoint], isLive: Bool) {
        let baseQuote = quote(for: asset)
        if isUITestMode {
            let synthetic = MacroDataService.synthesizedFallbackHistory(
                for: asset,
                timeframe: timeframe,
                anchorQuote: baseQuote
            )
            return (synthetic, false)
        }
        return await dataService.fetchTimeframeHistory(
            for: asset,
            timeframe: timeframe,
            fallbackQuote: baseQuote
        )
    }

    public func selectAsset(_ asset: MacroAssetID) {
        HapticsManager.shared.playSelection()
        assetNavigationStack.removeAll()
        selectedAsset = asset
    }

    public func drillIntoPeerAsset(_ peer: MacroAssetID) {
        guard peer != selectedAsset else { return }
        HapticsManager.shared.playSelection()
        withAnimation(.spring(response: 0.30, dampingFraction: 0.86)) {
            if let current = selectedAsset {
                assetNavigationStack.append(current)
            }
            selectedAsset = peer
        }
    }

    public func popPeerAsset() {
        guard let previous = assetNavigationStack.popLast() else { return }
        HapticsManager.shared.playSelection()
        withAnimation(.spring(response: 0.30, dampingFraction: 0.86)) {
            selectedAsset = previous
        }
    }

    public func selectAttributionDimension(_ dimension: RegimeScoreDimension) {
        HapticsManager.shared.playSelection()
        withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
            if isAttributionExpanded && selectedAttributionDimension == dimension {
                isAttributionExpanded = false
            } else {
                selectedAttributionDimension = dimension
                isAttributionExpanded = true
            }
        }
    }

    public func toggleAttributionDrawer() {
        HapticsManager.shared.playSelection()
        withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
            isAttributionExpanded.toggle()
        }
    }

    public func applyCatalystShock(_ event: MacroEvent) {
        HapticsManager.shared.playPresetSnap()
        let profile = event.shockProfile
        withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) {
            shocks = profile.shocks
            activePresetID = nil
            activeCustomScenarioID = nil
            activeCatalystTitle = "\(event.eyebrowTag) · \(profile.scenarioTitle(isChinese: l10n.isChinese))"
            activeCatalystRationale = profile.rationale(isChinese: l10n.isChinese)
            isCompareModeEnabled = false
            selectedTab = .stress
        }
    }

    public func applyAssetDriverStress(_ asset: MacroAssetID) {
        HapticsManager.shared.playPresetSnap()
        let driverShock = StressEngine.driverShock(for: asset)
        withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) {
            shocks = driverShock
            activePresetID = nil
            activeCustomScenarioID = nil
            activeCatalystTitle = "\(asset.shortTicker) · \(l10n.isChinese ? "\(asset.chineseName)主导冲击" : "\(asset.englishName) Driver Shock")"
            activeCatalystRationale = l10n.driverSummary(asset)
            selectedAsset = nil
            isCompareModeEnabled = false
            selectedTab = .stress
        }
    }

    public func applyFactorSensitivityShock(_ sensitivity: MacroFactorSensitivity, for asset: MacroAssetID) {
        HapticsManager.shared.playPresetSnap()
        let factorLabel = l10n.isChinese ? sensitivity.factorZH : sensitivity.factorEN
        withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) {
            shocks = sensitivity.shockParams
            activePresetID = nil
            activeCustomScenarioID = nil
            activeCatalystTitle = "\(asset.shortTicker) · \(factorLabel) (\(sensitivity.shockBadge))"
            activeCatalystRationale = l10n.driverSummary(asset)
            selectedAsset = nil
            isCompareModeEnabled = false
            selectedTab = .stress
        }
    }

    public func applyFlipTriggerShock(_ trigger: RegimeFlipTrigger) {
        HapticsManager.shared.playPresetSnap()
        withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) {
            shocks = ShockParameters(
                rateShockBps: trigger.suggestedRateBps,
                oilShockPercent: trigger.suggestedOilPct,
                vixShockPoints: trigger.suggestedVixPts,
                dxyShockPercent: trigger.suggestedDxyPct
            )
            activePresetID = nil
            activeCustomScenarioID = nil
            activeCatalystTitle = trigger.headline(isChinese: l10n.isChinese)
            activeCatalystRationale = trigger.condition(isChinese: l10n.isChinese)
            isCompareModeEnabled = false
            selectedTab = .stress
        }
    }

    public func applyPreset(_ preset: StressScenarioPreset) {
        HapticsManager.shared.playPresetSnap()
        withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) {
            shocks = preset.shocks
            activePresetID = preset.id
            activeCustomScenarioID = nil
            activeCatalystTitle = nil
            activeCatalystRationale = nil
        }
    }

    public func applyHistoricalAnalog(_ analog: HistoricalAnalogMatch) {
        HapticsManager.shared.playPresetSnap()
        withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) {
            shocks = analog.referenceShocks
            activePresetID = nil
            activeCustomScenarioID = nil
            activeCatalystTitle = "\(analog.yearLabel) · \(analog.title(isChinese: l10n.isChinese))"
            activeCatalystRationale = analog.lesson(isChinese: l10n.isChinese)
            isCompareModeEnabled = false
        }
    }

    public func applySavedScenario(_ scenario: SavedStressScenario) {
        HapticsManager.shared.playPresetSnap()
        withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) {
            shocks = scenario.shocks
            activePresetID = nil
            activeCustomScenarioID = scenario.id
            activeCatalystTitle = nil
            activeCatalystRationale = nil
        }
    }

    public func saveCurrentScenario(named rawName: String) {
        guard !shocks.isNeutral else { return }
        HapticsManager.shared.playPresetSnap()
        let fallbackName = "\(l10n.customScenarioDefaultPrefix) #\(savedScenarios.count + 1)"
        let chosen = rawName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? fallbackName : rawName
        let updated = CustomScenarioStore.upsert(
            name: chosen,
            shocks: shocks,
            existing: savedScenarios
        )
        withAnimation(.spring(response: 0.30, dampingFraction: 0.85)) {
            savedScenarios = updated
            activePresetID = nil
            activeCustomScenarioID = updated.first?.id
        }
    }

    public func deleteSavedScenario(id: String) {
        HapticsManager.shared.playSelection()
        let defaultPair = ScenarioComparisonEngine.defaultPairIDs()
        withAnimation(.easeInOut(duration: 0.20)) {
            savedScenarios = CustomScenarioStore.delete(id: id, existing: savedScenarios)
            if activeCustomScenarioID == id {
                activeCustomScenarioID = nil
            }
            if compareScenarioAID == id {
                compareScenarioAID = defaultPair.0
            }
            if compareScenarioBID == id {
                compareScenarioBID = defaultPair.1
            }
        }
    }

    public func resetShocks() {
        HapticsManager.shared.playSelection()
        withAnimation(.spring(response: 0.34, dampingFraction: 0.85)) {
            shocks = .neutral
            activePresetID = nil
            activeCustomScenarioID = nil
            activeCatalystTitle = nil
            activeCatalystRationale = nil
        }
    }

    public func setRateShock(_ bps: Double) {
        let clamped = min(max(bps, -150.0), 150.0)
        guard abs(clamped - shocks.rateShockBps) >= 0.5 else { return }
        shocks.rateShockBps = clamped
        activePresetID = nil
        activeCustomScenarioID = nil
        activeCatalystTitle = nil
        activeCatalystRationale = nil
        HapticsManager.shared.playSliderDetent(intensity: 0.55, sharpness: 0.78)
    }

    public func setOilShock(_ percent: Double) {
        let clamped = min(max(percent, -40.0), 60.0)
        guard abs(clamped - shocks.oilShockPercent) >= 0.5 else { return }
        shocks.oilShockPercent = clamped
        activePresetID = nil
        activeCustomScenarioID = nil
        activeCatalystTitle = nil
        activeCatalystRationale = nil
        HapticsManager.shared.playSliderDetent(intensity: 0.52, sharpness: 0.75)
    }

    public func setVixShock(_ points: Double) {
        let clamped = min(max(points, -10.0), 35.0)
        guard abs(clamped - shocks.vixShockPoints) >= 0.25 else { return }
        shocks.vixShockPoints = clamped
        activePresetID = nil
        activeCustomScenarioID = nil
        activeCatalystTitle = nil
        activeCatalystRationale = nil
        HapticsManager.shared.playSliderDetent(intensity: 0.60, sharpness: 0.84)
    }

    public func setDxyShock(_ percent: Double) {
        let clamped = min(max(percent, -10.0), 10.0)
        guard abs(clamped - shocks.dxyShockPercent) >= 0.25 else { return }
        shocks.dxyShockPercent = clamped
        activePresetID = nil
        activeCustomScenarioID = nil
        activeCatalystTitle = nil
        activeCatalystRationale = nil
        HapticsManager.shared.playSliderDetent(intensity: 0.56, sharpness: 0.80)
    }

    public func setCreditShock(_ bps: Double) {
        let clamped = min(max(bps, -100.0), 250.0)
        guard abs(clamped - shocks.creditShockBps) >= 0.5 else { return }
        shocks.creditShockBps = clamped
        activePresetID = nil
        activeCustomScenarioID = nil
        activeCatalystTitle = nil
        activeCatalystRationale = nil
        HapticsManager.shared.playSliderDetent(intensity: 0.56, sharpness: 0.78)
    }

    public func setFxCarryShock(_ percent: Double) {
        let clamped = min(max(percent, -10.0), 10.0)
        guard abs(clamped - shocks.fxCarryShockPercent) >= 0.25 else { return }
        shocks.fxCarryShockPercent = clamped
        activePresetID = nil
        activeCustomScenarioID = nil
        activeCatalystTitle = nil
        activeCatalystRationale = nil
        HapticsManager.shared.playSliderDetent(intensity: 0.54, sharpness: 0.80)
    }

    public func updateEducationalMix(_ bucket: EducationalMixBucket, to newWeight: Double) {
        let current = educationalMix.weight(for: bucket)
        guard abs(newWeight - current) >= 0.5 else { return }
        educationalMix = educationalMix.updating(bucket, to: newWeight)
        educationalMix.persist()
        HapticsManager.shared.playSliderDetent(intensity: 0.42, sharpness: 0.82)
    }

    public func applyEducationalMixSolution(_ solution: PortfolioTiltSolution) {
        HapticsManager.shared.playPresetSnap()
        withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
            educationalMix = solution.suggestedMix
        }
        educationalMix.persist()
    }

    public func resetEducationalMix() {
        HapticsManager.shared.playSelection()
        withAnimation(.spring(response: 0.30, dampingFraction: 0.85)) {
            educationalMix = .balancedDefault
        }
        educationalMix.persist()
    }

    public func selectPosterTheme(_ theme: PosterTheme) {
        guard posterTheme != theme else { return }
        HapticsManager.shared.playSelection()
        withAnimation(.easeInOut(duration: 0.20)) {
            posterTheme = theme
        }
    }

    public func selectCorrelation(row: MacroAssetID, col: MacroAssetID) {
        HapticsManager.shared.playSelection()
        withAnimation(.easeInOut(duration: 0.18)) {
            selectedCorrRow = row
            selectedCorrCol = col
        }
    }

    public func syncPendingNotifications() async {
        scheduledEventIDs = await MacroNotificationHelper.pendingEventIDs()
    }

    public func toggleEventReminder(_ event: MacroEvent) async {
        HapticsManager.shared.playSelection()
        let currentlyOn = scheduledEventIDs.contains(event.id)
        let result = await MacroNotificationHelper.toggleReminder(
            for: event,
            isChinese: l10n.isChinese,
            currentlyScheduled: currentlyOn
        )
        await syncPendingNotifications()

        switch result {
        case .scheduled:
            showTransientBanner(l10n.reminderScheduledBanner)
        case .removed:
            showTransientBanner(l10n.reminderRemovedBanner)
        case .denied:
            showTransientBanner(l10n.reminderDeniedBanner)
        case .tooSoonOrPast:
            showTransientBanner(l10n.reminderPastBanner)
        }
    }

    // MARK: - v1.03 Macro Threshold Alert Controls

    public func toggleAlertRule(id: String) {
        HapticsManager.shared.playSelection()
        withAnimation(.easeInOut(duration: 0.20)) {
            alertRules = MacroAlertStore.toggle(id: id, existing: alertRules)
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    public func addCustomAlertRule(
        metric: MacroAlertMetric,
        direction: MacroAlertDirection,
        threshold: Double,
        title: String = ""
    ) {
        guard threshold.isFinite else { return }
        HapticsManager.shared.playPresetSnap()
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let formattedThreshold = metric.formatValue(threshold)
        let titleEN = trimmed.isEmpty
            ? "\(metric.shortCode) \(direction.symbol) \(formattedThreshold)"
            : String(trimmed.prefix(40))
        let titleZH = trimmed.isEmpty
            ? "\(metric.displayName(isChinese: true)) \(direction.symbol) \(formattedThreshold)"
            : String(trimmed.prefix(40))

        let rule = MacroAlertRule(
            id: "custom_\(UUID().uuidString)",
            metric: metric,
            direction: direction,
            threshold: threshold,
            isEnabled: true,
            titleEN: titleEN,
            titleZH: titleZH
        )
        withAnimation(.spring(response: 0.30, dampingFraction: 0.85)) {
            alertRules = MacroAlertStore.upsert(rule, existing: alertRules)
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    public func deleteAlertRule(id: String) {
        HapticsManager.shared.playSelection()
        withAnimation(.easeInOut(duration: 0.20)) {
            alertRules = MacroAlertStore.delete(id: id, existing: alertRules)
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    public func resetAlertRules() {
        HapticsManager.shared.playPresetSnap()
        withAnimation(.spring(response: 0.30, dampingFraction: 0.85)) {
            alertRules = MacroAlertStore.resetDefaults()
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: - v1.03 Stress Lab Scenario Comparison Controls

    public func setCompareMode(_ enabled: Bool) {
        guard isCompareModeEnabled != enabled else { return }
        HapticsManager.shared.playSelection()
        withAnimation(ObsidianTheme.horologySpring) {
            isCompareModeEnabled = enabled
        }
    }

    public func selectCompareScenarioA(_ id: String) {
        guard compareScenarioAID != id else { return }
        HapticsManager.shared.playSelection()
        withAnimation(.easeInOut(duration: 0.20)) {
            compareScenarioAID = id
        }
    }

    public func selectCompareScenarioB(_ id: String) {
        guard compareScenarioBID != id else { return }
        HapticsManager.shared.playSelection()
        withAnimation(.easeInOut(duration: 0.20)) {
            compareScenarioBID = id
        }
    }

    public func pinCurrentShocksToCompareA() {
        HapticsManager.shared.playPresetSnap()
        withAnimation(.easeInOut(duration: 0.20)) {
            compareScenarioAID = ScenarioComparisonEngine.currentFadersOptionID
            if compareScenarioBID == ScenarioComparisonEngine.currentFadersOptionID {
                let fallbackB = comparisonOptions
                    .first(where: { $0.id != ScenarioComparisonEngine.currentFadersOptionID })?.id
                    ?? ScenarioComparisonEngine.defaultPairIDs().1
                compareScenarioBID = fallbackB
            }
        }
    }

    // MARK: - v1.05 Watchlist Desks, Multi-Currency Overlay & Risk Budget Controls

    public func selectWatchlistDesk(_ desk: MacroWatchlistDesk) {
        HapticsManager.shared.playSelection()
        withAnimation(ObsidianMotion.horologySnap) {
            activeWatchlistDesk = desk
            if desk != .all24 {
                radarCategoryFilter = nil
            }
        }
    }

    public func selectPreferredCurrency(_ currency: DisplayCurrency) {
        guard preferredCurrency != currency else { return }
        HapticsManager.shared.playSelection()
        withAnimation(ObsidianMotion.numericRoll) {
            preferredCurrency = currency
        }
    }

    public func setMaxDrawdownBudget(_ percent: Double) {
        guard percent.isFinite else { return }
        let clamped = min(max(percent, 2.0), 25.0)
        guard abs(clamped - maxDrawdownBudgetPercent) >= 0.05 else { return }
        HapticsManager.shared.playSliderDetent(intensity: 0.46, sharpness: 0.80)
        withAnimation(ObsidianMotion.horologySnap) {
            maxDrawdownBudgetPercent = clamped
        }
    }

    public func applyRiskBudgetAutoFit() {
        HapticsManager.shared.playPresetSnap()
        let fittedMix = riskBudgetEvaluation.autoFitMix
        withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
            educationalMix = fittedMix
        }
        educationalMix.persist()
    }

    public func convertedValuation(for asset: MacroAssetID) -> CurrencyConversionResult? {
        guard CurrencyConversionEngine.supports(asset) else { return nil }
        let spot = quote(for: asset).price
        return CurrencyConversionEngine.convert(
            asset: asset,
            priceUSD: spot,
            snapshot: snapshot,
            to: preferredCurrency
        )
    }

    public func handleDeepLink(_ url: URL) {
        guard url.scheme?.lowercased() == "macropulse" else { return }
        let host = url.host?.lowercased() ?? ""
        let pathSegments = url.pathComponents.filter { $0 != "/" && !$0.isEmpty }
        let firstSegment = pathSegments.first?.lowercased() ?? ""
        let pathComponent = firstSegment.uppercased()

        switch host {
        case "radar":
            selectedTab = .radar
        case "alerts":
            selectedTab = .radar
            showAlertsSheet = true
        case "ledger":
            selectedTab = .radar
            showRegimeLedgerSheet = true
        case "stress":
            selectedTab = .stress
            if firstSegment == "compare" {
                isCompareModeEnabled = true
            } else if firstSegment == "crisis", pathSegments.count >= 2 {
                isCompareModeEnabled = false
                let targetID = pathSegments[1].lowercased()
                let matched = StressEngine.historicalCrises.first(where: { $0.id.lowercased() == targetID })
                    ?? StressEngine.historicalCrises.first(where: { $0.id.lowercased() == "crisis_\(targetID)" })
                    ?? StressEngine.historicalCrises.first(where: { $0.id.lowercased().contains(targetID) })
                if let matched {
                    applyPreset(matched)
                }
            }
        case "calendar":
            selectedTab = .calendar
        case "brief", "settings":
            selectedTab = .brief
            if host == "brief" {
                if firstSegment == "scorecard" {
                    briefPosterPage = .attributionScorecard
                } else if firstSegment == "pulse" {
                    briefPosterPage = .executivePulse
                }
            }
        case "asset":
            selectedTab = .radar
            let joinedComponent = pathSegments.joined().uppercased()
            let normalizedQuery = Self.normalizeAssetDeepLinkToken(joinedComponent)
            if let matched = MacroAssetID.allCases.first(where: { asset in
                asset.shortTicker.uppercased() == pathComponent
                    || asset.rawValue.uppercased() == pathComponent
                    || Self.normalizeAssetDeepLinkToken(asset.shortTicker) == normalizedQuery
                    || Self.normalizeAssetDeepLinkToken(asset.rawValue) == normalizedQuery
                    || Self.normalizeAssetDeepLinkToken(String(describing: asset)) == normalizedQuery
            }) {
                assetNavigationStack.removeAll()
                selectedAsset = matched
            }
        default:
            selectedTab = .radar
        }
    }

    private static func normalizeAssetDeepLinkToken(_ raw: String) -> String {
        raw.uppercased()
            .replacingOccurrences(of: "/", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: "^", with: "")
            .replacingOccurrences(of: "=X", with: "")
            .replacingOccurrences(of: "=F", with: "")
            .replacingOccurrences(of: " ", with: "")
    }

    public func quote(for asset: MacroAssetID) -> AssetQuote {
        snapshot.quote(for: asset) ?? SnapshotStore.baselineQuote(for: asset)
    }

    private func showTransientBanner(_ message: String) {
        bannerDismissTask?.cancel()
        withAnimation(.easeInOut(duration: 0.22)) {
            notificationBanner = message
        }
        bannerDismissTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 3_200_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.25)) {
                self?.notificationBanner = nil
            }
        }
    }

    private func persistLanguage(_ value: AppLanguage) {
        SnapshotStore.saveLanguageRaw(value.rawValue)
    }
}

