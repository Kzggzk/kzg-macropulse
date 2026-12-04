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

@MainActor
public final class MacroPulseViewModel: ObservableObject {
    @Published public var selectedTab: AppTab = .radar
    @Published public var snapshot: MarketSnapshot
    @Published public var assessment: RegimeAssessment
    @Published public var isRefreshing: Bool = false
    @Published public var selectedAsset: MacroAssetID? = nil
    @Published public var language: AppLanguage {
        didSet {
            persistLanguage(language)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    // Stress Lab state
    @Published public var shocks: ShockParameters = .neutral
    @Published public var activePresetID: String? = nil
    @Published public var selectedCorrRow: MacroAssetID = .us10y
    @Published public var selectedCorrCol: MacroAssetID = .gold

    // Calendar state
    @Published public var eventTierFilter: EventTier? = nil
    @Published public var scheduledEventIDs: Set<String> = []
    @Published public var notificationBanner: String? = nil

    // Brief Poster full-screen sheet
    @Published public var showBriefPosterPreview: Bool = false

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

        let startSnapshot = initialSnapshot ?? SnapshotStore.loadInitialSnapshot()
        self.snapshot = startSnapshot
        self.assessment = RegimeEngine.evaluate(snapshot: startSnapshot)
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

    public var simulation: StressSimulationResult {
        StressEngine.simulate(snapshot: snapshot, shocks: shocks)
    }

    public var selectedCorrelationInsight: CorrelationInsight {
        StressEngine.correlationInsight(row: selectedCorrRow, col: selectedCorrCol)
    }

    public var filteredEvents: [MacroEvent] {
        MacroEventSchedule.upcomingEvents(tierFilter: eventTierFilter)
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
        withAnimation(.easeInOut(duration: 0.3)) {
            self.snapshot = updated
            self.assessment = RegimeEngine.evaluate(snapshot: updated)
        }

        WidgetCenter.shared.reloadAllTimelines()

        if userInitiated {
            HapticsManager.shared.playRefreshComplete(isLive: updated.freshness.isLiveAny)
        }
    }

    public func selectAsset(_ asset: MacroAssetID) {
        HapticsManager.shared.playSelection()
        selectedAsset = asset
    }

    public func applyPreset(_ preset: StressScenarioPreset) {
        HapticsManager.shared.playPresetSnap()
        withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) {
            shocks = preset.shocks
            activePresetID = preset.id
        }
    }

    public func resetShocks() {
        HapticsManager.shared.playSelection()
        withAnimation(.spring(response: 0.34, dampingFraction: 0.85)) {
            shocks = .neutral
            activePresetID = nil
        }
    }

    public func setRateShock(_ bps: Double) {
        let clamped = min(max(bps, -150.0), 150.0)
        guard abs(clamped - shocks.rateShockBps) >= 0.5 else { return }
        shocks.rateShockBps = clamped
        activePresetID = nil
        HapticsManager.shared.playSliderDetent(intensity: 0.55, sharpness: 0.78)
    }

    public func setOilShock(_ percent: Double) {
        let clamped = min(max(percent, -40.0), 60.0)
        guard abs(clamped - shocks.oilShockPercent) >= 0.5 else { return }
        shocks.oilShockPercent = clamped
        activePresetID = nil
        HapticsManager.shared.playSliderDetent(intensity: 0.52, sharpness: 0.75)
    }

    public func setVixShock(_ points: Double) {
        let clamped = min(max(points, -10.0), 35.0)
        guard abs(clamped - shocks.vixShockPoints) >= 0.25 else { return }
        shocks.vixShockPoints = clamped
        activePresetID = nil
        HapticsManager.shared.playSliderDetent(intensity: 0.60, sharpness: 0.84)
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

    public func handleDeepLink(_ url: URL) {
        guard url.scheme?.lowercased() == "macropulse" else { return }
        let host = url.host?.lowercased() ?? ""
        let pathComponent = url.pathComponents.dropFirst().first?.uppercased() ?? ""

        switch host {
        case "radar":
            selectedTab = .radar
        case "stress":
            selectedTab = .stress
        case "calendar":
            selectedTab = .calendar
        case "brief", "settings":
            selectedTab = .brief
        case "asset":
            selectedTab = .radar
            if let matched = MacroAssetID.allCases.first(where: {
                $0.shortTicker.uppercased() == pathComponent || $0.rawValue.uppercased() == pathComponent
            }) {
                selectedAsset = matched
            }
        default:
            selectedTab = .radar
        }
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
