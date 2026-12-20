import Foundation

public enum SnapshotStore: Sendable {
    public static let appGroupIdentifier = "group.com.kzg.macropulse"
    private static let snapshotStorageKey = "com.kzg.macropulse.lastGoodSnapshot.v1"

    public static func save(_ snapshot: MarketSnapshot) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(snapshot) else { return }

        UserDefaults.standard.set(data, forKey: snapshotStorageKey)
        if let sharedDefaults = provisionedSharedDefaults() {
            sharedDefaults.set(data, forKey: snapshotStorageKey)
        }
    }

    public static func loadCached() -> MarketSnapshot? {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        if let sharedDefaults = provisionedSharedDefaults(),
           let data = sharedDefaults.data(forKey: snapshotStorageKey),
           let decoded = try? decoder.decode(MarketSnapshot.self, from: data),
           !decoded.quotes.isEmpty {
            return sanitizeSnapshot(decoded)
        }

        if let data = UserDefaults.standard.data(forKey: snapshotStorageKey),
           let decoded = try? decoder.decode(MarketSnapshot.self, from: data),
           !decoded.quotes.isEmpty {
            return sanitizeSnapshot(decoded)
        }

        return nil
    }

    /// Sanitizes any decoded or externally supplied snapshot so NaN/Inf values, non-positive prices,
    /// or duplicate/unsorted history timestamps can never corrupt charts or quantitative engines.
    public static func sanitizeSnapshot(_ snapshot: MarketSnapshot, now: Date = Date()) -> MarketSnapshot {
        var latestByAsset: [MacroAssetID: AssetQuote] = [:]
        var orderedAssets: [MacroAssetID] = []
        latestByAsset.reserveCapacity(snapshot.quotes.count)
        orderedAssets.reserveCapacity(snapshot.quotes.count)
        for quote in snapshot.quotes {
            if latestByAsset[quote.asset] == nil {
                orderedAssets.append(quote.asset)
            }
            latestByAsset[quote.asset] = sanitizeQuote(quote, now: now)
        }
        let sanitizedQuotes = orderedAssets.compactMap { latestByAsset[$0] }
        let safeUpdatedAt: Date = snapshot.updatedAt.timeIntervalSince1970.isFinite ? snapshot.updatedAt : now
        let liveCount = sanitizedQuotes.reduce(0) { $0 + ($1.source.isLive ? 1 : 0) }
        return MarketSnapshot(
            quotes: sanitizedQuotes,
            updatedAt: safeUpdatedAt,
            freshness: snapshot.freshness,
            liveCount: min(max(snapshot.liveCount, 0), sanitizedQuotes.count) == 0 ? liveCount : min(max(snapshot.liveCount, 0), sanitizedQuotes.count),
            totalCount: sanitizedQuotes.count
        )
    }

    /// Sanitizes a single `AssetQuote`, repairing non-finite metrics and deduplicating/sorting `history`.
    public static func sanitizeQuote(_ quote: AssetQuote, now: Date = Date()) -> AssetQuote {
        let fallback = baselineQuote(for: quote.asset, now: now)
        let safePrice = (quote.price.isFinite && quote.price > 0) ? quote.price : fallback.price
        let safePrev = (quote.previousClose.isFinite && quote.previousClose > 0) ? quote.previousClose : fallback.previousClose
        let safeChange1D = quote.change1D.isFinite ? quote.change1D : (safePrice - safePrev)
        let safeChange1DPct = quote.change1DPercent.isFinite
            ? quote.change1DPercent
            : (safePrev > 0 ? ((safePrice - safePrev) / safePrev) * 100.0 : 0.0)

        var byTimestamp: [TimeInterval: PricePoint] = [:]
        byTimestamp.reserveCapacity(quote.history.count)
        for point in quote.history where point.timestamp.isFinite && point.close.isFinite && point.close > 0 {
            byTimestamp[point.timestamp] = point
        }
        let cleanedHistory = byTimestamp.values.sorted { $0.timestamp < $1.timestamp }
        let finalHistory = cleanedHistory.count >= 2 ? cleanedHistory : fallback.history

        let firstClose = finalHistory.first?.close ?? safePrev
        let safeChange30DPct = quote.change30DPercent.isFinite
            ? quote.change30DPercent
            : (firstClose > 0 ? ((safePrice - firstClose) / firstClose) * 100.0 : 0.0)

        let rawHigh = (quote.high30D.isFinite && quote.high30D > 0)
            ? quote.high30D
            : (finalHistory.map(\.close).max() ?? safePrice)
        let rawLow = (quote.low30D.isFinite && quote.low30D > 0)
            ? quote.low30D
            : (finalHistory.map(\.close).min() ?? safePrice)
        let safeHigh = max(max(rawHigh, rawLow), safePrice)
        let safeLow = min(min(rawHigh, rawLow), safePrice)
        let safeMarketTS = quote.marketTimestamp.timeIntervalSince1970.isFinite ? quote.marketTimestamp : now

        return AssetQuote(
            asset: quote.asset,
            price: safePrice,
            previousClose: safePrev,
            change1D: safeChange1D,
            change1DPercent: safeChange1DPct,
            change30DPercent: safeChange30DPct,
            high30D: safeHigh,
            low30D: safeLow,
            history: finalHistory,
            source: quote.source,
            marketTimestamp: safeMarketTS
        )
    }

    /// Loads the latest persisted snapshot marked as cached, backfilling any newly introduced benchmarks
    /// from the embedded baseline so upgrades render all 36 instruments cleanly with zero blank tiles.
    public static func loadInitialSnapshot(now: Date = Date()) -> MarketSnapshot {
        if let cached = loadCached() {
            let map = cached.quoteMap
            let mergedQuotes = MacroAssetID.allCases.map { asset in
                map[asset] ?? baselineQuote(for: asset, now: now)
            }
            return MarketSnapshot(
                quotes: mergedQuotes,
                updatedAt: cached.updatedAt,
                freshness: .cached,
                liveCount: 0,
                totalCount: mergedQuotes.count
            )
        }
        return baselineSnapshot(now: now)
    }

    /// Embedded Dec-2026 baseline snapshot so the app and widgets render instantaneously with zero blank state.
    public static func baselineSnapshot(now: Date = Date()) -> MarketSnapshot {
        let quotes: [AssetQuote] = MacroAssetID.allCases.map { asset in
            baselineQuote(for: asset, now: now)
        }
        return MarketSnapshot(
            quotes: quotes,
            updatedAt: now,
            freshness: .baseline,
            liveCount: 0,
            totalCount: quotes.count
        )
    }

    public static func baselineQuote(for asset: MacroAssetID, now: Date = Date()) -> AssetQuote {
        let closes = asset.fallback30DCloses
        let price = asset.fallbackPrice
        let prev = asset.fallbackPreviousClose
        let change1D = price - prev
        let change1DPct = prev > 0 ? (change1D / prev) * 100.0 : 0.0
        let first = closes.first ?? prev
        let change30DPct = first > 0 ? ((price - first) / first) * 100.0 : 0.0
        let high30D = max(closes.max() ?? price, price)
        let low30D = min(closes.min() ?? price, price)

        let daySeconds: TimeInterval = 86_400
        let count = closes.count
        let history: [PricePoint] = closes.enumerated().map { index, value in
            let offsetDays = Double(count - 1 - index)
            let pointDate = now.addingTimeInterval(-offsetDays * daySeconds)
            return PricePoint(date: pointDate, close: value)
        }

        return AssetQuote(
            asset: asset,
            price: price,
            previousClose: prev,
            change1D: change1D,
            change1DPercent: change1DPct,
            change30DPercent: change30DPct,
            high30D: high30D,
            low30D: low30D,
            history: history,
            source: .embeddedBaseline,
            marketTimestamp: now
        )
    }

    private static let languageStorageKey = "com.kzg.macropulse.language.v1"
    private static let pinnedAssetsStorageKey = "com.kzg.macropulse.pinnedAssets.v1"
    private static let educationalMixStorageKey = "com.kzg.macropulse.educationalMix.v1"
    private static let themeModeStorageKey = "com.kzg.macropulse.themeMode.v1"
    private static let kzgSignatureStorageKey = "com.kzg.macropulse.kzgSignature.v1"
    private static let alertRulesStorageKey = "com.kzg.macropulse.alertRules.v1"
    private static let preferredCurrencyStorageKey = "com.kzg.macropulse.preferredCurrency.v1"
    private static let activeDeskStorageKey = "com.kzg.macropulse.activeDesk.v1"
    private static let riskBudgetPercentStorageKey = "com.kzg.macropulse.riskBudgetPercent.v1"
    private static let regimeLedgerStorageKey = "com.kzg.macropulse.regimeLedger.v1"
    private static let hapticsEnabledStorageKey = "com.kzg.macropulse.hapticsEnabled.v1"
    private static let defaultTabStorageKey = "com.kzg.macropulse.defaultTab.v1"
    private static let calendarTimezoneStorageKey = "com.kzg.macropulse.calendarTimezone.v1"
    private static let arcadeDataStorageKey = "com.kzg.macropulse.arcadeData.v1"
    private static let customDesksDataStorageKey = "com.kzg.macropulse.customDesksData.v1"
    private static let assetNotesDataStorageKey = "com.kzg.macropulse.assetNotesData.v1"

    public static func saveLanguageRaw(_ rawValue: String) {
        UserDefaults.standard.set(rawValue, forKey: languageStorageKey)
        if let sharedDefaults = provisionedSharedDefaults() {
            sharedDefaults.set(rawValue, forKey: languageStorageKey)
        }
    }

    public static func loadLanguageRaw() -> String? {
        if let sharedDefaults = provisionedSharedDefaults(),
           let stored = sharedDefaults.string(forKey: languageStorageKey) {
            return stored
        }
        return UserDefaults.standard.string(forKey: languageStorageKey)
    }

    public static func saveThemeModeRaw(
        _ rawValue: String,
        defaults: UserDefaults = .standard
    ) {
        defaults.set(rawValue, forKey: themeModeStorageKey)
        if defaults === UserDefaults.standard, let sharedDefaults = provisionedSharedDefaults() {
            sharedDefaults.set(rawValue, forKey: themeModeStorageKey)
        }
    }

    public static func loadThemeModeRaw(
        defaults: UserDefaults = .standard
    ) -> String? {
        if defaults === UserDefaults.standard,
           let sharedDefaults = provisionedSharedDefaults(),
           let stored = sharedDefaults.string(forKey: themeModeStorageKey) {
            return stored
        }
        return defaults.string(forKey: themeModeStorageKey)
    }

    public static func saveKzgSignatureEnabled(
        _ enabled: Bool,
        defaults: UserDefaults = .standard
    ) {
        defaults.set(enabled, forKey: kzgSignatureStorageKey)
        if defaults === UserDefaults.standard, let sharedDefaults = provisionedSharedDefaults() {
            sharedDefaults.set(enabled, forKey: kzgSignatureStorageKey)
        }
    }

    public static func loadKzgSignatureEnabled(
        defaults: UserDefaults = .standard
    ) -> Bool {
        if defaults === UserDefaults.standard,
           let sharedDefaults = provisionedSharedDefaults(),
           sharedDefaults.object(forKey: kzgSignatureStorageKey) != nil {
            return sharedDefaults.bool(forKey: kzgSignatureStorageKey)
        }
        if defaults.object(forKey: kzgSignatureStorageKey) != nil {
            return defaults.bool(forKey: kzgSignatureStorageKey)
        }
        return true
    }

    public static func savePinnedAssets(
        _ assets: [MacroAssetID],
        defaults: UserDefaults = .standard
    ) {
        var seen = Set<MacroAssetID>()
        let unique = assets.filter { seen.insert($0).inserted }
        let raw = unique.map(\.rawValue)
        defaults.set(raw, forKey: pinnedAssetsStorageKey)
        if defaults === UserDefaults.standard, let sharedDefaults = provisionedSharedDefaults() {
            sharedDefaults.set(raw, forKey: pinnedAssetsStorageKey)
        }
    }

    public static func loadPinnedAssets(
        defaults: UserDefaults = .standard
    ) -> [MacroAssetID] {
        let rawList: [String]?
        if defaults === UserDefaults.standard,
           let sharedDefaults = provisionedSharedDefaults(),
           let shared = sharedDefaults.stringArray(forKey: pinnedAssetsStorageKey) {
            rawList = shared
        } else {
            rawList = defaults.stringArray(forKey: pinnedAssetsStorageKey)
        }
        guard let rawList else { return [] }
        var seen = Set<MacroAssetID>()
        return rawList.compactMap { MacroAssetID(rawValue: $0) }.filter { seen.insert($0).inserted }
    }

    public static func saveEducationalMixWeights(
        _ weights: [Double],
        defaults: UserDefaults = .standard
    ) {
        guard weights.count == 4,
              weights.allSatisfy({ $0.isFinite && $0 >= 0.0 }),
              weights.reduce(0.0, +) > 1e-6 else {
            return
        }
        defaults.set(weights, forKey: educationalMixStorageKey)
        if defaults === UserDefaults.standard, let sharedDefaults = provisionedSharedDefaults() {
            sharedDefaults.set(weights, forKey: educationalMixStorageKey)
        }
    }

    public static func loadEducationalMixWeights(
        defaults: UserDefaults = .standard
    ) -> [Double]? {
        let rawArray: [Any]?
        if defaults === UserDefaults.standard,
           let sharedDefaults = provisionedSharedDefaults(),
           let shared = sharedDefaults.array(forKey: educationalMixStorageKey) {
            rawArray = shared
        } else {
            rawArray = defaults.array(forKey: educationalMixStorageKey)
        }

        guard let weights = rawArray as? [Double],
              weights.count == 4,
              weights.allSatisfy({ $0.isFinite && $0 >= 0.0 }),
              weights.reduce(0.0, +) > 1e-6 else {
            return nil
        }
        return weights
    }

    public static func saveAlertRulesData(
        _ data: Data,
        defaults: UserDefaults = .standard
    ) {
        defaults.set(data, forKey: alertRulesStorageKey)
        if defaults === UserDefaults.standard, let sharedDefaults = provisionedSharedDefaults() {
            sharedDefaults.set(data, forKey: alertRulesStorageKey)
        }
    }

    public static func loadAlertRulesData(
        defaults: UserDefaults = .standard
    ) -> Data? {
        if defaults === UserDefaults.standard,
           let sharedDefaults = provisionedSharedDefaults(),
           let shared = sharedDefaults.data(forKey: alertRulesStorageKey) {
            return shared
        }
        return defaults.data(forKey: alertRulesStorageKey)
    }

    public static func savePreferredCurrencyRaw(
        _ rawValue: String,
        defaults: UserDefaults = .standard
    ) {
        defaults.set(rawValue, forKey: preferredCurrencyStorageKey)
        if defaults === UserDefaults.standard, let sharedDefaults = provisionedSharedDefaults() {
            sharedDefaults.set(rawValue, forKey: preferredCurrencyStorageKey)
        }
    }

    public static func loadPreferredCurrencyRaw(
        defaults: UserDefaults = .standard
    ) -> String? {
        if defaults === UserDefaults.standard,
           let sharedDefaults = provisionedSharedDefaults(),
           let stored = sharedDefaults.string(forKey: preferredCurrencyStorageKey) {
            return stored
        }
        return defaults.string(forKey: preferredCurrencyStorageKey)
    }

    public static func saveActiveDeskRaw(
        _ rawValue: String,
        defaults: UserDefaults = .standard
    ) {
        defaults.set(rawValue, forKey: activeDeskStorageKey)
        if defaults === UserDefaults.standard, let sharedDefaults = provisionedSharedDefaults() {
            sharedDefaults.set(rawValue, forKey: activeDeskStorageKey)
        }
    }

    public static func loadActiveDeskRaw(
        defaults: UserDefaults = .standard
    ) -> String? {
        if defaults === UserDefaults.standard,
           let sharedDefaults = provisionedSharedDefaults(),
           let stored = sharedDefaults.string(forKey: activeDeskStorageKey) {
            return stored
        }
        return defaults.string(forKey: activeDeskStorageKey)
    }

    public static func saveRiskBudgetPercent(
        _ percent: Double,
        defaults: UserDefaults = .standard
    ) {
        guard percent.isFinite, percent >= 0.5, percent <= 100.0 else { return }
        defaults.set(percent, forKey: riskBudgetPercentStorageKey)
        if defaults === UserDefaults.standard, let sharedDefaults = provisionedSharedDefaults() {
            sharedDefaults.set(percent, forKey: riskBudgetPercentStorageKey)
        }
    }

    public static func loadRiskBudgetPercent(
        defaults: UserDefaults = .standard
    ) -> Double? {
        if defaults === UserDefaults.standard,
           let sharedDefaults = provisionedSharedDefaults(),
           sharedDefaults.object(forKey: riskBudgetPercentStorageKey) != nil {
            let value = sharedDefaults.double(forKey: riskBudgetPercentStorageKey)
            if value.isFinite, value >= 0.5, value <= 100.0 {
                return value
            }
        }
        guard defaults.object(forKey: riskBudgetPercentStorageKey) != nil else {
            return nil
        }
        let value = defaults.double(forKey: riskBudgetPercentStorageKey)
        guard value.isFinite, value >= 0.5, value <= 100.0 else {
            return nil
        }
        return value
    }

    public static func saveRegimeLedgerData(
        _ data: Data,
        defaults: UserDefaults = .standard
    ) {
        defaults.set(data, forKey: regimeLedgerStorageKey)
        if defaults === UserDefaults.standard, let sharedDefaults = provisionedSharedDefaults() {
            sharedDefaults.set(data, forKey: regimeLedgerStorageKey)
        }
    }

    public static func loadRegimeLedgerData(
        defaults: UserDefaults = .standard
    ) -> Data? {
        if defaults === UserDefaults.standard,
           let sharedDefaults = provisionedSharedDefaults(),
           let shared = sharedDefaults.data(forKey: regimeLedgerStorageKey) {
            return shared
        }
        return defaults.data(forKey: regimeLedgerStorageKey)
    }

    public static func saveHapticsEnabled(
        _ enabled: Bool,
        defaults: UserDefaults = .standard
    ) {
        defaults.set(enabled, forKey: hapticsEnabledStorageKey)
        if defaults === UserDefaults.standard, let sharedDefaults = provisionedSharedDefaults() {
            sharedDefaults.set(enabled, forKey: hapticsEnabledStorageKey)
        }
    }

    public static func loadHapticsEnabled(
        defaults: UserDefaults = .standard
    ) -> Bool {
        if defaults === UserDefaults.standard,
           let sharedDefaults = provisionedSharedDefaults(),
           sharedDefaults.object(forKey: hapticsEnabledStorageKey) != nil {
            return sharedDefaults.bool(forKey: hapticsEnabledStorageKey)
        }
        if defaults.object(forKey: hapticsEnabledStorageKey) != nil {
            return defaults.bool(forKey: hapticsEnabledStorageKey)
        }
        return true
    }

    public static func saveDefaultTabRaw(
        _ rawValue: String,
        defaults: UserDefaults = .standard
    ) {
        defaults.set(rawValue, forKey: defaultTabStorageKey)
        if defaults === UserDefaults.standard, let sharedDefaults = provisionedSharedDefaults() {
            sharedDefaults.set(rawValue, forKey: defaultTabStorageKey)
        }
    }

    public static func loadDefaultTabRaw(
        defaults: UserDefaults = .standard
    ) -> String? {
        if defaults === UserDefaults.standard,
           let sharedDefaults = provisionedSharedDefaults(),
           let stored = sharedDefaults.string(forKey: defaultTabStorageKey) {
            return stored
        }
        return defaults.string(forKey: defaultTabStorageKey)
    }

    public static func saveCalendarTimezoneRaw(
        _ rawValue: String,
        defaults: UserDefaults = .standard
    ) {
        defaults.set(rawValue, forKey: calendarTimezoneStorageKey)
        if defaults === UserDefaults.standard, let sharedDefaults = provisionedSharedDefaults() {
            sharedDefaults.set(rawValue, forKey: calendarTimezoneStorageKey)
        }
    }

    public static func loadCalendarTimezoneRaw(
        defaults: UserDefaults = .standard
    ) -> String? {
        if defaults === UserDefaults.standard,
           let sharedDefaults = provisionedSharedDefaults(),
           let stored = sharedDefaults.string(forKey: calendarTimezoneStorageKey) {
            return stored
        }
        return defaults.string(forKey: calendarTimezoneStorageKey)
    }

    public static func saveArcadeData(
        _ data: Data,
        defaults: UserDefaults = .standard
    ) {
        defaults.set(data, forKey: arcadeDataStorageKey)
        if defaults === UserDefaults.standard, let sharedDefaults = provisionedSharedDefaults() {
            sharedDefaults.set(data, forKey: arcadeDataStorageKey)
        }
    }

    public static func loadArcadeData(
        defaults: UserDefaults = .standard
    ) -> Data? {
        if defaults === UserDefaults.standard,
           let sharedDefaults = provisionedSharedDefaults(),
           let shared = sharedDefaults.data(forKey: arcadeDataStorageKey) {
            return shared
        }
        return defaults.data(forKey: arcadeDataStorageKey)
    }

    public static func saveCustomDesksData(
        _ data: Data,
        defaults: UserDefaults = .standard
    ) {
        defaults.set(data, forKey: customDesksDataStorageKey)
        if defaults === UserDefaults.standard, let sharedDefaults = provisionedSharedDefaults() {
            sharedDefaults.set(data, forKey: customDesksDataStorageKey)
        }
    }

    public static func loadCustomDesksData(
        defaults: UserDefaults = .standard
    ) -> Data? {
        if defaults === UserDefaults.standard,
           let sharedDefaults = provisionedSharedDefaults(),
           let shared = sharedDefaults.data(forKey: customDesksDataStorageKey) {
            return shared
        }
        return defaults.data(forKey: customDesksDataStorageKey)
    }

    public static func saveAssetNotesData(
        _ data: Data,
        defaults: UserDefaults = .standard
    ) {
        defaults.set(data, forKey: assetNotesDataStorageKey)
        if defaults === UserDefaults.standard, let sharedDefaults = provisionedSharedDefaults() {
            sharedDefaults.set(data, forKey: assetNotesDataStorageKey)
        }
    }

    public static func loadAssetNotesData(
        defaults: UserDefaults = .standard
    ) -> Data? {
        if defaults === UserDefaults.standard,
           let sharedDefaults = provisionedSharedDefaults(),
           let shared = sharedDefaults.data(forKey: assetNotesDataStorageKey) {
            return shared
        }
        return defaults.data(forKey: assetNotesDataStorageKey)
    }

    private static let savedStressScenariosStorageKey = "com.kzg.macropulse.savedStressScenarios.v1"

    /// Clears persisted user preferences, saved stress scenarios, arena progress, custom desks,
    /// asset notes, alert rules, and regime ledger entries while keeping the cached market snapshot intact.
    public static func resetAllPreferences(
        defaults: UserDefaults = .standard
    ) {
        let keys = [
            languageStorageKey,
            pinnedAssetsStorageKey,
            educationalMixStorageKey,
            themeModeStorageKey,
            kzgSignatureStorageKey,
            alertRulesStorageKey,
            preferredCurrencyStorageKey,
            activeDeskStorageKey,
            riskBudgetPercentStorageKey,
            regimeLedgerStorageKey,
            hapticsEnabledStorageKey,
            defaultTabStorageKey,
            calendarTimezoneStorageKey,
            arcadeDataStorageKey,
            customDesksDataStorageKey,
            assetNotesDataStorageKey,
            savedStressScenariosStorageKey
        ]
        let sharedDefaults = defaults === UserDefaults.standard ? provisionedSharedDefaults() : nil
        for key in keys {
            defaults.removeObject(forKey: key)
            sharedDefaults?.removeObject(forKey: key)
        }
    }

    private final class SharedDefaultsBox: @unchecked Sendable {
        let defaults: UserDefaults?

        init() {
            // App Group container entitlement is not provisioned in this build; avoid calling
            // FileManager.containerURL(forSecurityApplicationGroupIdentifier:) so launch never
            // triggers unentitled containermanagerd IPC or privacy-manifest mismatch warnings.
            self.defaults = nil
        }
    }

    private static let cachedSharedDefaults = SharedDefaultsBox()

    /// Returns a provisioned App Group suite when enabled; nil on standard single-container builds.
    private static func provisionedSharedDefaults() -> UserDefaults? {
        cachedSharedDefaults.defaults
    }
}

