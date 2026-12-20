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

public enum ActiveV106Sheet: Identifiable, Hashable, Sendable {
    case yieldCurve
    case spreadRatio(MacroRatioID)
    case search
    case arcade
    case ritual
    case duel(assetA: MacroAssetID, assetB: MacroAssetID)
    case customDeskComposer

    public var id: String {
        switch self {
        case .yieldCurve:
            return "yieldCurve"
        case .spreadRatio(let ratioID):
            return "spreadRatio_\(ratioID.rawValue)"
        case .search:
            return "search"
        case .arcade:
            return "arcade"
        case .ritual:
            return "ritual"
        case .duel(let assetA, let assetB):
            return "duel_\(assetA.rawValue)_\(assetB.rawValue)"
        case .customDeskComposer:
            return "customDeskComposer"
        }
    }
}

public enum ActiveAppSheet: Identifiable, Hashable, Sendable {
    case assetDetail
    case v106(ActiveV106Sheet)
    case alerts
    case encyclopedia(MacroRegime)
    case regimeLedger
    case briefPosterPreview
    case changelog

    public var id: String {
        switch self {
        case .assetDetail:
            return "assetDetail"
        case .v106(let sheet):
            return "v106_\(sheet.id)"
        case .alerts:
            return "alerts"
        case .encyclopedia(let regime):
            return "encyclopedia_\(regime.rawValue)"
        case .regimeLedger:
            return "regimeLedger"
        case .briefPosterPreview:
            return "briefPosterPreview"
        case .changelog:
            return "changelog"
        }
    }
}

public enum BriefPosterPage: String, CaseIterable, Identifiable, Hashable, Sendable {
    case executivePulse
    case attributionScorecard
    case yieldAndMovers

    public var id: String { rawValue }

    public func title(isChinese: Bool) -> String {
        let l10n = L10n(isChinese: isChinese)
        switch self {
        case .executivePulse:
            return l10n.briefPagePulseTitle
        case .attributionScorecard:
            return l10n.briefPageScorecardTitle
        case .yieldAndMovers:
            return l10n.briefPageYieldMoversTitle
        }
    }
}

@MainActor
public final class MacroPulseViewModel: ObservableObject {
    @Published public var selectedTab: AppTab = .radar
    @Published public var snapshot: MarketSnapshot {
        didSet {
            snapshotGeneration &+= 1
        }
    }
    @Published public var assessment: RegimeAssessment {
        didSet {
            assessmentGeneration &+= 1
        }
    }
    @Published public var isRefreshing: Bool = false

    /// Single canonical modal router bound to ContentView's sole `.sheet(item:)` modifier.
    /// Eliminates sibling `.sheet` collisions across tabs and nested views.
    @Published public var activeSheet: ActiveAppSheet? = nil {
        didSet {
            guard !isSyncingSheetState else { return }
            if activeSheet != .assetDetail && selectedAsset != nil {
                isSyncingSheetState = true
                selectedAsset = nil
                assetNavigationStack.removeAll()
                isSyncingSheetState = false
            }
        }
    }

    @Published public var selectedAsset: MacroAssetID? = nil {
        didSet {
            if let asset = selectedAsset {
                lastPresentedAsset = asset
            }
            if selectedAsset == nil && !assetNavigationStack.isEmpty {
                assetNavigationStack.removeAll()
            }
            guard !isSyncingSheetState else { return }
            isSyncingSheetState = true
            if selectedAsset != nil {
                if activeSheet != .assetDetail {
                    activeSheet = .assetDetail
                }
            } else if activeSheet == .assetDetail {
                activeSheet = nil
            }
            isSyncingSheetState = false
        }
    }
    public private(set) var lastPresentedAsset: MacroAssetID = .us10y
    @Published public var assetNavigationStack: [MacroAssetID] = []

    public var selectedEncyclopediaRegime: MacroRegime? {
        get {
            if case .encyclopedia(let regime) = activeSheet {
                return regime
            }
            return nil
        }
        set {
            if let regime = newValue {
                setActiveSheetDirectly(.encyclopedia(regime))
            } else if case .encyclopedia = activeSheet {
                setActiveSheetDirectly(nil)
            }
        }
    }

    @Published public var language: AppLanguage {
        didSet {
            guard !isBatchResetting else { return }
            persistLanguage(language)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
    @Published public var themeMode: AppThemeMode {
        didSet {
            guard !isBatchResetting else { return }
            SnapshotStore.saveThemeModeRaw(themeMode.rawValue)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
    @Published public var kzgSignatureEnabled: Bool {
        didSet {
            guard !isBatchResetting else { return }
            SnapshotStore.saveKzgSignatureEnabled(kzgSignatureEnabled)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    // Radar v2 display, Watchlist Pinning, v1.01 Factor Attribution & v1.02 Category Filter / 30D Scrubber
    @Published public var radarDisplayMode: RadarDisplayMode = .grid
    @Published public var radarMetricPeriod: RadarMetricPeriod = .oneDay
    @Published public var radarCategoryFilter: AssetCategory? = nil
    @Published public var pinnedAssets: [MacroAssetID] = [] {
        didSet {
            pinnedAssetsGeneration &+= 1
        }
    }
    @Published public var selectedAttributionDimension: RegimeScoreDimension = .liquidity
    @Published public var isAttributionExpanded: Bool = false
    @Published public var selectedTrajectoryIndex: Int? = nil

    // v1.03 Macro Threshold Alerts
    @Published public var alertRules: [MacroAlertRule] = [] {
        didSet {
            alertRulesGeneration &+= 1
        }
    }
    public var showAlertsSheet: Bool {
        get { activeSheet == .alerts }
        set {
            if newValue {
                setActiveSheetDirectly(.alerts)
            } else if activeSheet == .alerts {
                setActiveSheetDirectly(nil)
            }
        }
    }

    // v1.05 Watchlist Desks, Multi-Currency Overlay, Risk Budget & Regime History Tape
    @Published public var activeWatchlistDesk: MacroWatchlistDesk {
        didSet {
            guard !isBatchResetting else { return }
            SnapshotStore.saveActiveDeskRaw(activeWatchlistDesk.rawValue)
        }
    }
    @Published public var preferredCurrency: DisplayCurrency {
        didSet {
            guard !isBatchResetting else { return }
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
            guard !isBatchResetting else { return }
            SnapshotStore.saveRiskBudgetPercent(clamped)
        }
    }
    @Published public var regimeLedger: [RegimeLedgerEntry] = [] {
        didSet {
            regimeLedgerGeneration &+= 1
        }
    }
    public var showRegimeLedgerSheet: Bool {
        get { activeSheet == .regimeLedger }
        set {
            if newValue {
                setActiveSheetDirectly(.regimeLedger)
            } else if activeSheet == .regimeLedger {
                setActiveSheetDirectly(nil)
            }
        }
    }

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
    public var showBriefPosterPreview: Bool {
        get { activeSheet == .briefPosterPreview }
        set {
            if newValue {
                setActiveSheetDirectly(.briefPosterPreview)
            } else if activeSheet == .briefPosterPreview {
                setActiveSheetDirectly(nil)
            }
        }
    }
    public var showChangelogSheet: Bool {
        get { activeSheet == .changelog }
        set {
            if newValue {
                setActiveSheetDirectly(.changelog)
            } else if activeSheet == .changelog {
                setActiveSheetDirectly(nil)
            }
        }
    }
    @Published public var posterTheme: PosterTheme = .obsidianGold
    @Published public var briefPosterPage: BriefPosterPage = .executivePulse

    // v1.06 Unified Sheet Router, Macro Arena, Personal Desks, Notes & Preferences
    public var activeV106Sheet: ActiveV106Sheet? {
        get {
            if case .v106(let sheet) = activeSheet {
                return sheet
            }
            return nil
        }
        set {
            if let sheet = newValue {
                setActiveSheetDirectly(.v106(sheet))
            } else if case .v106 = activeSheet {
                setActiveSheetDirectly(nil)
            }
        }
    }
    @Published public var arcadeState: MacroArcadeState = .empty
    @Published public var customDesks: [CustomWatchlistDesk] = [] {
        didSet {
            customDesksGeneration &+= 1
        }
    }
    @Published public var activeCustomDeskID: String? = nil
    @Published public var assetNotes: [String: String] = [:]
    @Published public var hapticsEnabled: Bool {
        didSet {
            guard !isBatchResetting else { return }
            if HapticsManager.shared.isEnabled != hapticsEnabled {
                HapticsManager.shared.isEnabled = hapticsEnabled
            }
            SnapshotStore.saveHapticsEnabled(hapticsEnabled)
        }
    }
    @Published public var defaultLandingTab: AppTab {
        didSet {
            guard !isBatchResetting else { return }
            SnapshotStore.saveDefaultTabRaw(defaultLandingTab.rawValue)
        }
    }
    @Published public var calendarTimezone: CalendarTimezone {
        didSet {
            guard !isBatchResetting else { return }
            SnapshotStore.saveCalendarTimezoneRaw(calendarTimezone.rawValue)
        }
    }
    @Published public var isRollingCorrelationMode: Bool = false
    @Published public var moverSortMode: MoverSortMode = .oneDay

    private struct YieldCurveCacheKey: Equatable, Sendable {
        let snapshotGen: UInt64
        let updatedAt: Date
        let quoteCount: Int
    }

    private struct TopMoversCacheKey: Equatable, Sendable {
        let snapshotGen: UInt64
        let updatedAt: Date
        let quoteCount: Int
        let sortMode: MoverSortMode
    }

    private struct TriggeredAlertsCacheKey: Equatable, Sendable {
        let snapshotGen: UInt64
        let assessmentGen: UInt64
        let alertRulesGen: UInt64
    }

    private struct SessionDeltaCacheKey: Equatable, Sendable {
        let assessmentGen: UInt64
        let regimeLedgerGen: UInt64
    }

    private struct FilteredAssetsCacheKey: Equatable, Sendable {
        let activeWatchlistDesk: MacroWatchlistDesk
        let activeCustomDeskID: String?
        let customDesksGen: UInt64
        let radarCategoryFilter: AssetCategory?
        let pinnedAssetsGen: UInt64
    }

    private struct SimulationCacheKey: Equatable, Sendable {
        let snapshotGen: UInt64
        let updatedAt: Date
        let quoteCount: Int
        let shocks: ShockParameters
    }

    private struct CorrelationPairKey: Hashable, Sendable {
        let row: MacroAssetID
        let col: MacroAssetID
    }

    private struct RollingCorrelationCacheKey: Equatable, Sendable {
        let snapshotGen: UInt64
        let updatedAt: Date
        let quoteCount: Int
    }

    private let dataService: MacroDataService
    private let isUITestMode: Bool
    private var hasPerformedInitialLoad = false
    private var isSyncingSheetState = false
    private var isBatchResetting = false
    private var isAwaitingSheetDismissal = false
    private var pendingSheetTransition: (@MainActor () -> Void)? = nil
    private var bannerDismissTask: Task<Void, Never>?
    private var sheetTransitionTask: Task<Void, Never>?

    private var snapshotGeneration: UInt64 = 0
    private var assessmentGeneration: UInt64 = 0
    private var alertRulesGeneration: UInt64 = 0
    private var regimeLedgerGeneration: UInt64 = 0
    private var customDesksGeneration: UInt64 = 0
    private var pinnedAssetsGeneration: UInt64 = 0
    private var cachedYieldCurve: (key: YieldCurveCacheKey, value: YieldCurveSnapshot)?
    private var cachedTopMovers: (key: TopMoversCacheKey, value: TopMoversSummary)?
    private var cachedMarketSessions: (minuteBucket: Int, value: [MarketSessionSnapshot])?
    private var cachedTriggeredAlerts: (key: TriggeredAlertsCacheKey, value: [MacroAlertEvaluation])?
    private var cachedSessionDelta: (key: SessionDeltaCacheKey, value: SessionDeltaSummary?)?
    private var cachedFilteredOrderedAssets: (key: FilteredAssetsCacheKey, value: [MacroAssetID])?
    private var cachedSimulation: (key: SimulationCacheKey, value: StressSimulationResult)?
    private var cachedRollingCorrelations: (key: RollingCorrelationCacheKey, matrix: [CorrelationPairKey: Double])?

    public init(
        dataService: MacroDataService = MacroDataService(),
        initialSnapshot: MarketSnapshot? = nil
    ) {
        self.dataService = dataService
        let args = ProcessInfo.processInfo.arguments
        let uiTestMode = args.contains("-UITestMode")
        self.isUITestMode = uiTestMode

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

        self.arcadeState = MacroArcadeStore.load()
        self.customDesks = PersonalDeskStore.loadDesks()
        self.assetNotes = PersonalDeskStore.loadNotes()
        self.hapticsEnabled = SnapshotStore.loadHapticsEnabled()

        let storedDefaultTabRaw = SnapshotStore.loadDefaultTabRaw()
        let resolvedDefaultTab = storedDefaultTabRaw.flatMap(AppTab.init(rawValue:)) ?? .radar
        self.defaultLandingTab = resolvedDefaultTab

        let storedTimezoneRaw = SnapshotStore.loadCalendarTimezoneRaw()
        self.calendarTimezone = storedTimezoneRaw.flatMap(CalendarTimezone.init(rawValue:)) ?? .local

        if !uiTestMode {
            self.selectedTab = resolvedDefaultTab
        }

        // Seed regime ledger in memory without blocking cold launch on a synchronous UserDefaults write;
        // persisted cleanly once the app finishes appearing.
        self.regimeLedger = RegimeHistoryStore.record(
            snapshot: startSnapshot,
            assessment: evaluated,
            now: startSnapshot.updatedAt,
            persist: false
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

    public var activeCustomDesk: CustomWatchlistDesk? {
        guard let id = activeCustomDeskID else { return nil }
        return customDesks.first(where: { $0.id == id })
    }

    public var yieldCurve: YieldCurveSnapshot {
        let key = YieldCurveCacheKey(
            snapshotGen: snapshotGeneration,
            updatedAt: snapshot.updatedAt,
            quoteCount: snapshot.quotes.count
        )
        if let cached = cachedYieldCurve, cached.key == key {
            return cached.value
        }
        let computed = YieldCurveEngine.analyze(snapshot: snapshot)
        cachedYieldCurve = (key, computed)
        return computed
    }

    public var marketSessions: [MarketSessionSnapshot] {
        let now = Date()
        let rawBucket = now.timeIntervalSince1970 / 60.0
        let bucket = rawBucket.isFinite
            ? Int(min(max(rawBucket, -1_000_000_000_000.0), 1_000_000_000_000.0))
            : 0
        if let cached = cachedMarketSessions, cached.minuteBucket == bucket {
            return cached.value
        }
        let computed = MarketSessionEngine.evaluateAll(at: now)
        cachedMarketSessions = (bucket, computed)
        return computed
    }

    public var topMovers: TopMoversSummary {
        let key = TopMoversCacheKey(
            snapshotGen: snapshotGeneration,
            updatedAt: snapshot.updatedAt,
            quoteCount: snapshot.quotes.count,
            sortMode: moverSortMode
        )
        if let cached = cachedTopMovers, cached.key == key {
            return cached.value
        }
        let computed = TopMoversEngine.rank(snapshot: snapshot, mode: moverSortMode, limit: 5)
        cachedTopMovers = (key, computed)
        return computed
    }

    public var hasCheckedInToday: Bool {
        MacroArcadeEngine.hasCheckedInToday(state: arcadeState)
    }

    public var arcadeRank: MasteryRank {
        MacroArcadeEngine.rank(for: arcadeState.xp)
    }

    public var ritualDeck: [RitualSlide] {
        let nextEvent = nextMajorEvent
        let countdown = nextEvent.map {
            MacroFormatting.countdownString(to: $0.date, isChinese: l10n.isChinese)
        }
        return MorningRitualEngine.buildDeck(
            snapshot: snapshot,
            assessment: assessment,
            nextEventTitleEN: nextEvent?.titleEN,
            nextEventTitleZH: nextEvent?.titleZH,
            nextEventCountdown: countdown,
            streak: arcadeState.currentStreak,
            isChinese: l10n.isChinese
        )
    }

    public var filteredOrderedAssets: [MacroAssetID] {
        let key = FilteredAssetsCacheKey(
            activeWatchlistDesk: activeWatchlistDesk,
            activeCustomDeskID: activeCustomDeskID,
            customDesksGen: customDesksGeneration,
            radarCategoryFilter: radarCategoryFilter,
            pinnedAssetsGen: pinnedAssetsGeneration
        )
        if let cached = cachedFilteredOrderedAssets, cached.key == key {
            return cached.value
        }

        let deskAssets: [MacroAssetID]
        if let custom = activeCustomDesk {
            let pinnedSet = Set(pinnedAssets)
            let customSet = Set(custom.assets)
            let pinnedInCustom = pinnedAssets.filter { customSet.contains($0) }
            let unpinnedInCustom = custom.assets.filter { !pinnedSet.contains($0) }
            deskAssets = pinnedInCustom + unpinnedInCustom
        } else {
            deskAssets = activeWatchlistDesk == .all24
                ? orderedAssets
                : activeWatchlistDesk.assets(pinned: pinnedAssets)
        }
        let result: [MacroAssetID]
        if let filter = radarCategoryFilter {
            result = deskAssets.filter { $0.category == filter }
        } else {
            result = deskAssets
        }
        cachedFilteredOrderedAssets = (key, result)
        return result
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
        let key = SessionDeltaCacheKey(
            assessmentGen: assessmentGeneration,
            regimeLedgerGen: regimeLedgerGeneration
        )
        if let cached = cachedSessionDelta, cached.key == key {
            return cached.value
        }
        let computed = RegimeHistoryStore.sessionDelta(current: assessment, entries: regimeLedger)
        cachedSessionDelta = (key, computed)
        return computed
    }

    public var alertEvaluations: [MacroAlertEvaluation] {
        MacroAlertEngine.evaluate(rules: alertRules, snapshot: snapshot, assessment: assessment)
    }

    public var triggeredAlerts: [MacroAlertEvaluation] {
        let key = TriggeredAlertsCacheKey(
            snapshotGen: snapshotGeneration,
            assessmentGen: assessmentGeneration,
            alertRulesGen: alertRulesGeneration
        )
        if let cached = cachedTriggeredAlerts, cached.key == key {
            return cached.value
        }
        let computed = MacroAlertEngine.triggeredAlerts(rules: alertRules, snapshot: snapshot, assessment: assessment)
        cachedTriggeredAlerts = (key, computed)
        return computed
    }

    public var simulation: StressSimulationResult {
        let key = SimulationCacheKey(
            snapshotGen: snapshotGeneration,
            updatedAt: snapshot.updatedAt,
            quoteCount: snapshot.quotes.count,
            shocks: shocks
        )
        if let cached = cachedSimulation, cached.key == key {
            return cached.value
        }
        let computed = StressEngine.simulate(snapshot: snapshot, shocks: shocks)
        cachedSimulation = (key, computed)
        return computed
    }

    /// Returns memoized 30D realized rolling correlation for the `coreEight × coreEight` matrix
    /// keyed by `snapshot.updatedAt`, computing each pair at most once per snapshot update.
    public func cachedRollingCorrelation(row: MacroAssetID, col: MacroAssetID) -> Double {
        if row == col { return 1.0 }
        let snapshotKey = RollingCorrelationCacheKey(
            snapshotGen: snapshotGeneration,
            updatedAt: snapshot.updatedAt,
            quoteCount: snapshot.quotes.count
        )
        if cachedRollingCorrelations?.key != snapshotKey {
            let core = MacroAssetID.coreEight
            var matrix: [CorrelationPairKey: Double] = [:]
            matrix.reserveCapacity(core.count * core.count)
            for i in 0..<core.count {
                let assetA = core[i]
                matrix[CorrelationPairKey(row: assetA, col: assetA)] = 1.0
                guard i + 1 < core.count else { continue }
                for j in (i + 1)..<core.count {
                    let assetB = core[j]
                    let corr = StressEngine.rollingCorrelation30D(between: assetA, and: assetB, snapshot: snapshot)
                    let safeCorr = corr.isFinite ? corr : 0.0
                    matrix[CorrelationPairKey(row: assetA, col: assetB)] = safeCorr
                    matrix[CorrelationPairKey(row: assetB, col: assetA)] = safeCorr
                }
            }
            cachedRollingCorrelations = (snapshotKey, matrix)
        }
        let pairKey = CorrelationPairKey(row: row, col: col)
        if let cached = cachedRollingCorrelations?.matrix[pairKey] {
            return cached
        }
        let computed = StressEngine.rollingCorrelation30D(between: row, and: col, snapshot: snapshot)
        let safeComputed = computed.isFinite ? computed : 0.0
        cachedRollingCorrelations?.matrix[pairKey] = safeComputed
        cachedRollingCorrelations?.matrix[CorrelationPairKey(row: col, col: row)] = safeComputed
        return safeComputed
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
        if HapticsManager.shared.isEnabled != hapticsEnabled {
            HapticsManager.shared.isEnabled = hapticsEnabled
        }
        HapticsManager.shared.warmUpIfSupported()
        if !regimeLedger.isEmpty {
            RegimeHistoryStore.save(regimeLedger)
        }
        await syncPendingNotifications()
        guard !hasPerformedInitialLoad else { return }
        hasPerformedInitialLoad = true
        if !isUITestMode {
            await refreshLiveMarketData(userInitiated: false)
        }
        gradePendingArcadeCallsIfNeeded(using: snapshot)
    }

    /// Cancels in-flight market network requests when the app transitions to background.
    public func cancelInFlightFetches() {
        Task {
            await dataService.cancelInFlightFetches()
        }
    }

    /// Automatically refreshes stale quotes (>3 min old) and warms tactile generators upon foreground return.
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
        self.snapshot = updated
        self.assessment = evaluated
        self.regimeLedger = updatedLedger
        if let idx = self.selectedTrajectoryIndex, idx >= evaluated.trajectory.count {
            self.selectedTrajectoryIndex = nil
        }
        gradePendingArcadeCallsIfNeeded(using: updated)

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
        if hasAnyModalOtherThanSelectedAsset {
            openAssetFromSheet(asset)
            return
        }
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

    public func recordStressSimulationRun() {
        let updated = MacroArcadeEngine.recordStressRun(state: arcadeState)
        guard updated != arcadeState else { return }
        arcadeState = updated
        MacroArcadeStore.save(updated)
    }

    public func recordPDFExport() {
        let updated = MacroArcadeEngine.recordPDFExport(state: arcadeState)
        guard updated != arcadeState else { return }
        arcadeState = updated
        MacroArcadeStore.save(updated)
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
        recordStressSimulationRun()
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
        recordStressSimulationRun()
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
        recordStressSimulationRun()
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
        recordStressSimulationRun()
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
        recordStressSimulationRun()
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
        recordStressSimulationRun()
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
        recordStressSimulationRun()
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
        posterTheme = theme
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
            activeCustomDeskID = nil
            activeWatchlistDesk = desk
            if desk != .all24 {
                radarCategoryFilter = nil
            }
        }
    }

    public func selectPreferredCurrency(_ currency: DisplayCurrency) {
        guard preferredCurrency != currency else { return }
        HapticsManager.shared.playSelection()
        preferredCurrency = currency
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

    public func applyMixTemplate(_ template: EducationalMixTemplate) {
        HapticsManager.shared.playPresetSnap()
        let normalized = template.mix.normalized()
        withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
            educationalMix = normalized
        }
        normalized.persist()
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

    // MARK: - Unified Sheet Router & Safe onDismiss Handoff

    private func setActiveSheetDirectly(_ sheet: ActiveAppSheet?) {
        isSyncingSheetState = true
        if sheet != .assetDetail {
            selectedAsset = nil
            assetNavigationStack.removeAll()
        }
        activeSheet = sheet
        isSyncingSheetState = false
    }

    private var hasAnyActiveModal: Bool {
        activeSheet != nil || selectedAsset != nil || isAwaitingSheetDismissal
    }

    private var hasAnyModalOtherThanV106Sheet: Bool {
        if isAwaitingSheetDismissal { return true }
        guard let sheet = activeSheet else { return selectedAsset != nil }
        if case .v106 = sheet {
            return false
        }
        return true
    }

    private var hasAnyModalOtherThanSelectedAsset: Bool {
        if isAwaitingSheetDismissal { return true }
        guard let sheet = activeSheet else { return false }
        return sheet != .assetDetail
    }

    private func clearAllActiveModals() {
        isSyncingSheetState = true
        selectedAsset = nil
        assetNavigationStack.removeAll()
        activeSheet = nil
        isSyncingSheetState = false
    }

    /// Set to `true` while `ContentView` mounts the canonical `.sheet(item:onDismiss:)` host so
    /// sheet handoffs wait for UIKit's real `onDismiss` callback instead of racing a short timer.
    public var isSheetHostMounted: Bool = false

    /// Invoked by ContentView's single `.sheet(item:onDismiss:)` modifier when UIKit completes dismissal.
    /// Executes any queued modal transition deterministically after dismissal finishes + a brief UIKit settle window.
    public func handleActiveSheetDismissed() {
        sheetTransitionTask?.cancel()
        sheetTransitionTask = nil

        if activeSheet != .assetDetail && selectedAsset != nil {
            isSyncingSheetState = true
            selectedAsset = nil
            assetNavigationStack.removeAll()
            isSyncingSheetState = false
        }

        guard let pending = pendingSheetTransition else {
            isAwaitingSheetDismissal = false
            return
        }
        pendingSheetTransition = nil
        isAwaitingSheetDismissal = true
        sheetTransitionTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(120))
            guard !Task.isCancelled, let self else { return }
            self.sheetTransitionTask = nil
            self.isAwaitingSheetDismissal = false
            pending()
        }
    }

    private func invalidateDerivedCaches() {
        cachedYieldCurve = nil
        cachedTopMovers = nil
        cachedMarketSessions = nil
        cachedTriggeredAlerts = nil
        cachedSessionDelta = nil
        cachedFilteredOrderedAssets = nil
        cachedSimulation = nil
        cachedRollingCorrelations = nil
    }

    private func presentAppSheet(_ target: ActiveAppSheet) {
        if activeSheet == target && !isAwaitingSheetDismissal {
            return
        }
        if hasAnyActiveModal {
            scheduleSheetTransition { [weak self] in
                self?.setActiveSheetDirectly(target)
            }
            return
        }
        sheetTransitionTask?.cancel()
        sheetTransitionTask = nil
        pendingSheetTransition = nil
        setActiveSheetDirectly(target)
    }

    private func presentV106Sheet(_ sheet: ActiveV106Sheet) {
        if hasAnyModalOtherThanV106Sheet {
            scheduleSheetTransition { [weak self] in
                self?.setActiveSheetDirectly(.v106(sheet))
            }
            return
        }
        sheetTransitionTask?.cancel()
        sheetTransitionTask = nil
        pendingSheetTransition = nil
        setActiveSheetDirectly(.v106(sheet))
    }

    private func scheduleSheetTransition(
        _ action: @escaping @MainActor () -> Void
    ) {
        sheetTransitionTask?.cancel()
        sheetTransitionTask = nil

        let hadActiveModal = hasAnyActiveModal
        if activeSheet != nil || selectedAsset != nil {
            clearAllActiveModals()
        }

        guard hadActiveModal else {
            isAwaitingSheetDismissal = false
            pendingSheetTransition = nil
            action()
            return
        }

        isAwaitingSheetDismissal = true
        pendingSheetTransition = action

        // On live UI hosts (`isSheetHostMounted == true`), `handleActiveSheetDismissed()` fires deterministically
        // once UIKit finishes dismissal and cancels this 900ms safety net. In headless unit tests without a mounted
        // SwiftUI sheet host, the 420ms fallback completes the transition deterministically.
        let fallbackDelayMs = isSheetHostMounted ? 900 : 420
        sheetTransitionTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(fallbackDelayMs))
            guard !Task.isCancelled, let self else { return }
            self.sheetTransitionTask = nil
            self.isAwaitingSheetDismissal = false
            let pending = self.pendingSheetTransition
            self.pendingSheetTransition = nil
            pending?()
        }
    }

    private static func defaultDuelOpponent(for asset: MacroAssetID) -> MacroAssetID {
        asset.correlatedPeers.first(where: { $0 != asset })
            ?? (asset == .gold ? .btc : .gold)
    }

    public func openAlerts() {
        HapticsManager.shared.playSelection()
        presentAppSheet(.alerts)
    }

    public func openRegimeLedger() {
        HapticsManager.shared.playSelection()
        presentAppSheet(.regimeLedger)
    }

    public func openEncyclopedia(_ regime: MacroRegime) {
        HapticsManager.shared.playSelection()
        presentAppSheet(.encyclopedia(regime))
    }

    public func openBriefPosterPreview() {
        HapticsManager.shared.playSelection()
        presentAppSheet(.briefPosterPreview)
    }

    public func openChangelog() {
        HapticsManager.shared.playSelection()
        presentAppSheet(.changelog)
    }

    public func openYieldCurve() {
        HapticsManager.shared.playSelection()
        if activeV106Sheet != .yieldCurve {
            arcadeState.yieldCurveVisits += 1
            MacroArcadeStore.save(arcadeState)
        }
        presentV106Sheet(.yieldCurve)
    }

    public func openSpreadRatio(_ ratioID: MacroRatioID) {
        HapticsManager.shared.playSelection()
        presentV106Sheet(.spreadRatio(ratioID))
    }

    public func openSpreadRatio(breadthID: String) {
        openSpreadRatio(MacroRatioID.from(breadthID: breadthID))
    }

    public func openSearch() {
        HapticsManager.shared.playSelection()
        presentV106Sheet(.search)
    }

    public func openArcade() {
        HapticsManager.shared.playSelection()
        presentV106Sheet(.arcade)
    }

    public func openRitual() {
        HapticsManager.shared.playSelection()
        presentV106Sheet(.ritual)
    }

    public func openDuel(assetA: MacroAssetID, assetB: MacroAssetID) {
        HapticsManager.shared.playSelection()
        presentV106Sheet(.duel(assetA: assetA, assetB: assetB))
    }

    public func openCustomDeskComposer() {
        HapticsManager.shared.playSelection()
        presentV106Sheet(.customDeskComposer)
    }

    public func openAssetFromSheet(_ asset: MacroAssetID) {
        HapticsManager.shared.playSelection()
        scheduleSheetTransition { [weak self] in
            guard let self else { return }
            self.assetNavigationStack.removeAll()
            self.selectedAsset = asset
        }
    }

    public func openDuelFromAssetDetail(_ asset: MacroAssetID) {
        HapticsManager.shared.playSelection()
        let opponent = Self.defaultDuelOpponent(for: asset)
        scheduleSheetTransition { [weak self] in
            self?.setActiveSheetDirectly(.v106(.duel(assetA: asset, assetB: opponent)))
        }
    }

    public func replayCrisisFromSheet(_ question: MacroQuizQuestion) {
        HapticsManager.shared.playPresetSnap()
        let isChinese = l10n.isChinese
        let options = question.options(isChinese: isChinese)
        let crisisTitle: String
        if question.correctIndex >= 0 && question.correctIndex < options.count {
            crisisTitle = options[question.correctIndex]
        } else {
            crisisTitle = "\(question.year) · \(question.clueBadge)"
        }
        let crisisShocks = ShockParameters(
            rateShockBps: question.rateBps,
            oilShockPercent: question.oilPct,
            vixShockPoints: question.vixPts,
            dxyShockPercent: question.dxyPct
        )
        shocks = crisisShocks
        activePresetID = nil
        activeCustomScenarioID = nil
        activeCatalystTitle = crisisTitle
        activeCatalystRationale = question.explanation(isChinese: isChinese)
        isCompareModeEnabled = false
        recordStressSimulationRun()

        scheduleSheetTransition { [weak self] in
            guard let self else { return }
            withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) {
                self.selectedTab = .stress
            }
        }
    }

    public func handleSearchResult(_ result: MacroSearchResult) {
        switch result.category {
        case .asset:
            if let asset = result.assetID {
                openAssetFromSheet(asset)
            } else {
                clearAllActiveModals()
            }
        case .ratio:
            if let breadthID = result.ratioBreadthID {
                scheduleSheetTransition { [weak self] in
                    self?.openSpreadRatio(breadthID: breadthID)
                }
            } else {
                clearAllActiveModals()
            }
        case .quadrant:
            if let regime = result.regime {
                scheduleSheetTransition { [weak self] in
                    guard let self else { return }
                    self.selectedTab = .radar
                    self.setActiveSheetDirectly(.encyclopedia(regime))
                }
            } else {
                clearAllActiveModals()
            }
        case .tool:
            if let path = result.deepLinkPath {
                scheduleSheetTransition { [weak self] in
                    self?.handleDeepLinkPath(path)
                }
            } else {
                clearAllActiveModals()
            }
        }
    }

    // MARK: - v1.06 Macro Arena & Morning Ritual

    public func submitArcadeCall(
        asset: MacroAssetID,
        direction: CallDirection,
        note: String
    ) {
        HapticsManager.shared.playSelection()
        let spot = quote(for: asset).price
        let updated = MacroArcadeEngine.submitCall(
            asset: asset,
            direction: direction,
            entryPrice: spot,
            note: note,
            now: Date(),
            state: arcadeState
        )
        guard updated != arcadeState else { return }
        withAnimation(ObsidianMotion.horologySnap) {
            arcadeState = updated
        }
        MacroArcadeStore.save(updated)
    }

    @discardableResult
    public func answerArcadeQuiz(
        questionID: String,
        selectedIndex: Int
    ) -> Bool {
        let result = MacroArcadeEngine.recordQuizAnswer(
            questionID: questionID,
            selectedIndex: selectedIndex,
            state: arcadeState
        )
        if result.updated != arcadeState {
            withAnimation(ObsidianMotion.horologySnap) {
                arcadeState = result.updated
            }
            MacroArcadeStore.save(result.updated)
        }
        return result.isCorrect
    }

    public func completeMorningRitualCheckIn() {
        let updated = MacroArcadeEngine.recordRitualCheckIn(
            now: Date(),
            state: arcadeState
        )
        guard updated != arcadeState else { return }
        withAnimation(ObsidianMotion.celebrationSpring) {
            arcadeState = updated
        }
        MacroArcadeStore.save(updated)
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func gradePendingArcadeCallsIfNeeded(using marketSnapshot: MarketSnapshot) {
        guard !marketSnapshot.quotes.isEmpty else { return }
        let graded = MacroArcadeEngine.gradePendingCalls(
            snapshot: marketSnapshot,
            now: Date(),
            state: arcadeState
        )
        guard graded != arcadeState else { return }
        arcadeState = graded
        MacroArcadeStore.save(graded)
    }

    // MARK: - v1.06 Custom Watchlist Desks, Private Asset Notes & Reset

    public func selectCustomDesk(_ deskID: String?) {
        HapticsManager.shared.playSelection()
        withAnimation(ObsidianMotion.horologySnap) {
            if let deskID, customDesks.contains(where: { $0.id == deskID }) {
                activeCustomDeskID = deskID
                radarCategoryFilter = nil
            } else {
                activeCustomDeskID = nil
            }
        }
    }

    public func saveCustomDesk(_ desk: CustomWatchlistDesk) {
        HapticsManager.shared.playPresetSnap()
        withAnimation(ObsidianMotion.horologySnap) {
            customDesks = PersonalDeskStore.upsertDesk(desk, existing: customDesks)
        }
    }

    public func deleteCustomDesk(id: String) {
        HapticsManager.shared.playSelection()
        withAnimation(.easeInOut(duration: 0.20)) {
            customDesks = PersonalDeskStore.deleteDesk(id: id, existing: customDesks)
            if activeCustomDeskID == id {
                activeCustomDeskID = nil
            }
        }
    }

    public func note(for asset: MacroAssetID) -> String {
        assetNotes[asset.rawValue] ?? ""
    }

    public func hasNote(for asset: MacroAssetID) -> Bool {
        guard let stored = assetNotes[asset.rawValue] else { return false }
        return !stored.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    public func saveNote(_ text: String, for asset: MacroAssetID) {
        let updated = PersonalDeskStore.saveNote(text, for: asset, existing: assetNotes)
        guard updated != assetNotes else { return }
        HapticsManager.shared.playSelection()
        assetNotes = updated
    }

    public func resetAllLocalPreferences() {
        sheetTransitionTask?.cancel()
        sheetTransitionTask = nil
        pendingSheetTransition = nil
        isAwaitingSheetDismissal = false

        let args = ProcessInfo.processInfo.arguments
        let defaultPair = ScenarioComparisonEngine.defaultPairIDs()

        isBatchResetting = true
        defer { isBatchResetting = false }

        SnapshotStore.resetAllPreferences()
        arcadeState = .empty
        customDesks = []
        activeCustomDeskID = nil
        assetNotes = [:]
        savedScenarios = []
        compareScenarioAID = defaultPair.0
        compareScenarioBID = defaultPair.1
        posterTheme = .obsidianGold
        briefPosterPage = .executivePulse
        hapticsEnabled = true
        defaultLandingTab = .radar
        calendarTimezone = .local
        isRollingCorrelationMode = false
        moverSortMode = .oneDay
        alertRules = MacroAlertEngine.defaultRules
        regimeLedger = []
        pinnedAssets = []
        activeWatchlistDesk = .all24
        radarCategoryFilter = nil
        preferredCurrency = .usd
        maxDrawdownBudgetPercent = 8.0
        educationalMix = .balancedDefault
        kzgSignatureEnabled = true
        themeMode = Self.resolveInitialThemeMode(arguments: args, storedRaw: nil)
        language = Self.resolveInitialLanguage(arguments: args, storedRaw: nil)
        shocks = .neutral
        activePresetID = nil
        activeCustomScenarioID = nil
        activeCatalystTitle = nil
        activeCatalystRationale = nil
        isCompareModeEnabled = false
        selectedTrajectoryIndex = nil
        clearAllActiveModals()

        invalidateDerivedCaches()
        if !HapticsManager.shared.isEnabled {
            HapticsManager.shared.isEnabled = true
        }
        SnapshotStore.resetAllPreferences()
        WidgetCenter.shared.reloadAllTimelines()
    }

    // MARK: - Deep Linking

    public func handleDeepLink(_ url: URL) {
        guard url.scheme?.lowercased() == "macropulse" else { return }
        let host = url.host?.lowercased() ?? ""
        let pathSegments = url.pathComponents.filter { $0 != "/" && !$0.isEmpty }
        routeDeepLink(host: host, pathSegments: pathSegments)
    }

    private func handleDeepLinkPath(_ rawPath: String) {
        let trimmed = rawPath.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.lowercased().hasPrefix("macropulse://"), let url = URL(string: trimmed) {
            handleDeepLink(url)
            return
        }
        let stripped = trimmed.hasPrefix("/") ? String(trimmed.dropFirst()) : trimmed
        let parts = stripped.split(separator: "/").map(String.init).filter { !$0.isEmpty }
        guard let host = parts.first?.lowercased() else {
            selectedTab = .radar
            return
        }
        routeDeepLink(host: host, pathSegments: Array(parts.dropFirst()))
    }

    private func presentAssetFromDeepLink(_ asset: MacroAssetID) {
        if hasAnyModalOtherThanSelectedAsset {
            scheduleSheetTransition { [weak self] in
                guard let self else { return }
                self.assetNavigationStack.removeAll()
                self.selectedAsset = asset
            }
            return
        }
        assetNavigationStack.removeAll()
        selectedAsset = asset
    }

    private func routeDeepLink(host: String, pathSegments: [String]) {
        sheetTransitionTask?.cancel()
        sheetTransitionTask = nil
        pendingSheetTransition = nil
        if activeSheet == nil {
            isAwaitingSheetDismissal = false
        }
        let firstSegmentRaw = pathSegments.first ?? ""
        let firstSegment = firstSegmentRaw.lowercased()

        switch host {
        case "radar":
            clearAllActiveModals()
            selectedTab = .radar
        case "alerts":
            if hasAnyActiveModal && activeSheet != .alerts {
                scheduleSheetTransition { [weak self] in
                    guard let self else { return }
                    self.selectedTab = .radar
                    self.setActiveSheetDirectly(.alerts)
                }
            } else {
                selectedTab = .radar
                setActiveSheetDirectly(.alerts)
            }
        case "ledger":
            if hasAnyActiveModal && activeSheet != .regimeLedger {
                scheduleSheetTransition { [weak self] in
                    guard let self else { return }
                    self.selectedTab = .radar
                    self.setActiveSheetDirectly(.regimeLedger)
                }
            } else {
                selectedTab = .radar
                setActiveSheetDirectly(.regimeLedger)
            }
        case "search":
            openSearch()
        case "curve", "yield-curve", "yieldcurve":
            openYieldCurve()
        case "ratio":
            if firstSegmentRaw.isEmpty {
                openSpreadRatio(.curve10Y3M)
            } else {
                openSpreadRatio(Self.resolveRatioID(firstSegmentRaw))
            }
        case "arcade", "arena":
            openArcade()
        case "ritual":
            openRitual()
        case "duel":
            if pathSegments.count >= 2,
               let assetA = Self.resolveAssetID(pathSegments[0]),
               let assetB = Self.resolveAssetID(pathSegments[1]) {
                let resolvedB = assetB == assetA ? Self.defaultDuelOpponent(for: assetA) : assetB
                openDuel(assetA: assetA, assetB: resolvedB)
            } else if pathSegments.count == 1,
                      let assetA = Self.resolveAssetID(pathSegments[0]) {
                openDuel(assetA: assetA, assetB: Self.defaultDuelOpponent(for: assetA))
            } else {
                openDuel(assetA: .gold, assetB: .btc)
            }
        case "stress":
            clearAllActiveModals()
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
            clearAllActiveModals()
            selectedTab = .calendar
        case "brief", "settings":
            clearAllActiveModals()
            selectedTab = .brief
            if host == "brief" {
                if firstSegment == "scorecard" {
                    briefPosterPage = .attributionScorecard
                } else if firstSegment == "pulse" {
                    briefPosterPage = .executivePulse
                } else if firstSegment == "yield"
                    || firstSegment == "movers"
                    || firstSegment == "yieldandmovers"
                    || firstSegment == "yield-and-movers"
                    || firstSegment == "yield-movers" {
                    briefPosterPage = .yieldAndMovers
                }
            }
        case "asset":
            selectedTab = .radar
            let joinedComponent = pathSegments.joined()
            if let matched = Self.resolveAssetID(firstSegmentRaw, joined: joinedComponent) {
                presentAssetFromDeepLink(matched)
            }
        default:
            if let matched = Self.resolveAssetID(host) {
                selectedTab = .radar
                presentAssetFromDeepLink(matched)
            } else {
                clearAllActiveModals()
                selectedTab = .radar
            }
        }
    }

    private static func resolveAssetID(_ raw: String, joined: String? = nil) -> MacroAssetID? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let decoded = trimmed.removingPercentEncoding ?? trimmed
        guard !decoded.isEmpty else { return nil }
        let upper = decoded.uppercased()
        let rawJoined = (joined ?? decoded).trimmingCharacters(in: .whitespacesAndNewlines)
        let decodedJoined = rawJoined.removingPercentEncoding ?? rawJoined
        let normalizedQuery = normalizeAssetDeepLinkToken(decodedJoined)
        guard !normalizedQuery.isEmpty else { return nil }

        return MacroAssetID.allCases.first(where: { asset in
            asset.shortTicker.uppercased() == upper
                || asset.rawValue.uppercased() == upper
                || normalizeAssetDeepLinkToken(asset.shortTicker) == normalizedQuery
                || normalizeAssetDeepLinkToken(asset.rawValue) == normalizedQuery
                || normalizeAssetDeepLinkToken(String(describing: asset)) == normalizedQuery
        })
    }

    private static func resolveRatioID(_ raw: String) -> MacroRatioID {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let decoded = trimmed.removingPercentEncoding ?? trimmed
        let lower = decoded.lowercased()
        let compact = lower
            .replacingOccurrences(of: "_", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: "/", with: "")
        if let matched = MacroRatioID.allCases.first(where: {
            $0.rawValue.lowercased() == lower
                || $0.breadthMetricID.lowercased() == lower
                || $0.rawValue.lowercased() == compact
        }) {
            return matched
        }
        return MacroRatioID.from(breadthID: decoded)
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

