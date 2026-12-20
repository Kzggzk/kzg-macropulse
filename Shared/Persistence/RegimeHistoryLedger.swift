import Foundation

public struct RegimeLedgerEntry: Codable, Identifiable, Hashable, Sendable {
    public var id: String { dayKey }
    public let dayKey: String
    public let recordedAt: Date
    public let regime: MacroRegime
    public let liquidityScore: Double
    public let growthScore: Double
    public let stressScore: Double
    public let confidence: Double
    public let us10y: Double
    public let vix: Double
    public let dxy: Double
    public let gold: Double
    public let btc: Double

    public init(
        dayKey: String,
        recordedAt: Date,
        regime: MacroRegime,
        liquidityScore: Double,
        growthScore: Double,
        stressScore: Double,
        confidence: Double,
        us10y: Double,
        vix: Double,
        dxy: Double,
        gold: Double,
        btc: Double
    ) {
        self.dayKey = dayKey
        self.recordedAt = recordedAt
        self.regime = regime
        self.liquidityScore = liquidityScore
        self.growthScore = growthScore
        self.stressScore = stressScore
        self.confidence = confidence
        self.us10y = us10y
        self.vix = vix
        self.dxy = dxy
        self.gold = gold
        self.btc = btc
    }
}

public struct SessionDeltaSummary: Hashable, Sendable {
    public let previousEntry: RegimeLedgerEntry
    public let liquidityDelta: Int
    public let growthDelta: Int
    public let stressDelta: Int
    public let regimeChanged: Bool
    public let previousRegime: MacroRegime
    public let currentRegime: MacroRegime
    public let daysBetween: Int

    public init(
        previousEntry: RegimeLedgerEntry,
        liquidityDelta: Int,
        growthDelta: Int,
        stressDelta: Int,
        regimeChanged: Bool,
        previousRegime: MacroRegime,
        currentRegime: MacroRegime,
        daysBetween: Int
    ) {
        self.previousEntry = previousEntry
        self.liquidityDelta = liquidityDelta
        self.growthDelta = growthDelta
        self.stressDelta = stressDelta
        self.regimeChanged = regimeChanged
        self.previousRegime = previousRegime
        self.currentRegime = currentRegime
        self.daysBetween = daysBetween
    }
}

public enum RegimeHistoryStore: Sendable {
    public static let maxEntries = 90

    private static let secondsPerDay: TimeInterval = 86_400

    private static func utcCalendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? TimeZone.current
        return calendar
    }

    public static func dayKey(for date: Date) -> String {
        let comps = utcCalendar().dateComponents([.year, .month, .day], from: date)
        let year = comps.year ?? 2026
        let month = comps.month ?? 1
        let day = comps.day ?? 1
        return String(format: "%04d-%02d-%02d", year, month, day)
    }

    public static func load(defaults: UserDefaults = .standard) -> [RegimeLedgerEntry] {
        guard let data = SnapshotStore.loadRegimeLedgerData(defaults: defaults) else {
            return []
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let decoded = try? decoder.decode([RegimeLedgerEntry].self, from: data) else {
            return []
        }
        return normalize(decoded)
    }

    public static func save(_ entries: [RegimeLedgerEntry], defaults: UserDefaults = .standard) {
        let normalized = normalize(entries)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(normalized) else { return }
        SnapshotStore.saveRegimeLedgerData(data, defaults: defaults)
    }

    public static func record(
        snapshot: MarketSnapshot,
        assessment: RegimeAssessment,
        now: Date = Date(),
        existing: [RegimeLedgerEntry]? = nil,
        defaults: UserDefaults = .standard,
        persist: Bool = true
    ) -> [RegimeLedgerEntry] {
        var working = existing ?? load(defaults: defaults)
        let todayKey = dayKey(for: now)

        if working.isEmpty {
            working = seedPriorCheckpoints(
                snapshot: snapshot,
                assessment: assessment,
                now: now,
                excludingDayKey: todayKey
            )
        }

        let todayEntry = RegimeLedgerEntry(
            dayKey: todayKey,
            recordedAt: now,
            regime: assessment.regime,
            liquidityScore: assessment.liquidityScore,
            growthScore: assessment.growthScore,
            stressScore: assessment.stressScore,
            confidence: assessment.confidence,
            us10y: snapshot.quote(for: .us10y)?.price ?? MacroAssetID.us10y.fallbackPrice,
            vix: snapshot.quote(for: .vix)?.price ?? MacroAssetID.vix.fallbackPrice,
            dxy: snapshot.quote(for: .dxy)?.price ?? MacroAssetID.dxy.fallbackPrice,
            gold: snapshot.quote(for: .gold)?.price ?? MacroAssetID.gold.fallbackPrice,
            btc: snapshot.quote(for: .btc)?.price ?? MacroAssetID.btc.fallbackPrice
        )

        working.removeAll { $0.dayKey == todayKey }
        working.append(todayEntry)

        let finalEntries = normalize(working)
        if persist {
            save(finalEntries, defaults: defaults)
        }
        return finalEntries
    }

    public static func sessionDelta(
        current: RegimeAssessment,
        entries: [RegimeLedgerEntry]
    ) -> SessionDeltaSummary? {
        guard entries.count >= 2 else { return nil }
        let sorted = normalize(entries)
        let currentKey = dayKey(for: current.evaluatedAt)
        guard let previous = sorted.first(where: { $0.dayKey != currentKey }) else {
            return nil
        }

        let liqDelta = MacroFormatting.safeInt(current.liquidityScore) - MacroFormatting.safeInt(previous.liquidityScore)
        let groDelta = MacroFormatting.safeInt(current.growthScore) - MacroFormatting.safeInt(previous.growthScore)
        let strDelta = MacroFormatting.safeInt(current.stressScore) - MacroFormatting.safeInt(previous.stressScore)
        let days = computeDaysBetween(earlierKey: previous.dayKey, laterKey: currentKey, fallbackEarlier: previous.recordedAt, fallbackLater: current.evaluatedAt)

        return SessionDeltaSummary(
            previousEntry: previous,
            liquidityDelta: liqDelta,
            growthDelta: groDelta,
            stressDelta: strDelta,
            regimeChanged: current.regime != previous.regime,
            previousRegime: previous.regime,
            currentRegime: current.regime,
            daysBetween: days
        )
    }

    // MARK: - Private Helpers

    private static func normalize(_ entries: [RegimeLedgerEntry]) -> [RegimeLedgerEntry] {
        var byKey: [String: RegimeLedgerEntry] = [:]
        for entry in entries {
            if let existing = byKey[entry.dayKey] {
                if entry.recordedAt >= existing.recordedAt {
                    byKey[entry.dayKey] = entry
                }
            } else {
                byKey[entry.dayKey] = entry
            }
        }
        let sorted = byKey.values.sorted { $0.dayKey > $1.dayKey }
        return Array(sorted.prefix(maxEntries))
    }

    private static func seedPriorCheckpoints(
        snapshot: MarketSnapshot,
        assessment: RegimeAssessment,
        now: Date,
        excludingDayKey: String
    ) -> [RegimeLedgerEntry] {
        let priorPoints = assessment.trajectory
            .filter { $0.daysAgo > 0 }
            .sorted { $0.daysAgo < $1.daysAgo }
            .prefix(4)

        var seeded: [RegimeLedgerEntry] = []
        var usedKeys: Set<String> = [excludingDayKey]

        for point in priorPoints {
            let pointDate = now.addingTimeInterval(-Double(point.daysAgo) * secondsPerDay)
            let key = dayKey(for: pointDate)
            guard !usedKeys.contains(key) else { continue }
            usedKeys.insert(key)

            let lookbackFraction = min(max(1.0 - (Double(point.daysAgo) / 28.0), 0.0), 1.0)
            let coordDist = hypot(point.coordinate.x, point.coordinate.y)
            let estimatedConfidence = coordDist.isFinite ? min(max(52.0 + coordDist * 38.0, 52.0), 96.0) : 52.0

            seeded.append(
                RegimeLedgerEntry(
                    dayKey: key,
                    recordedAt: pointDate,
                    regime: point.regime,
                    liquidityScore: point.liquidityScore,
                    growthScore: point.growthScore,
                    stressScore: point.stressScore,
                    confidence: estimatedConfidence,
                    us10y: sampledClose(for: .us10y, fraction: lookbackFraction, snapshot: snapshot),
                    vix: sampledClose(for: .vix, fraction: lookbackFraction, snapshot: snapshot),
                    dxy: sampledClose(for: .dxy, fraction: lookbackFraction, snapshot: snapshot),
                    gold: sampledClose(for: .gold, fraction: lookbackFraction, snapshot: snapshot),
                    btc: sampledClose(for: .btc, fraction: lookbackFraction, snapshot: snapshot)
                )
            )
        }

        return seeded
    }

    private static func sampledClose(
        for asset: MacroAssetID,
        fraction: Double,
        snapshot: MarketSnapshot
    ) -> Double {
        let liveSeries = (snapshot.quote(for: asset)?.history ?? [])
            .map(\.close)
            .filter { $0.isFinite && $0 > 0.0 }
        let series = liveSeries.count >= 2 ? liveSeries : asset.fallback30DCloses
        guard !series.isEmpty else {
            return snapshot.quote(for: asset)?.price ?? asset.fallbackPrice
        }
        let safeFraction = fraction.isFinite ? fraction : 0.0
        let clamped = min(max(safeFraction, 0.0), 1.0)
        let scaled = clamped * Double(series.count - 1)
        let lowerIndex = MacroFormatting.safeInt(floor(scaled), min: 0, max: series.count - 1, fallback: 0)
        let upperIndex = min(lowerIndex + 1, series.count - 1)
        let weight = scaled - Double(lowerIndex)
        let value = series[lowerIndex] + (series[upperIndex] - series[lowerIndex]) * weight
        return value.isFinite ? value : (snapshot.quote(for: asset)?.price ?? asset.fallbackPrice)
    }

    private static func utcDate(from dayKey: String) -> Date? {
        let parts = dayKey.split(separator: "-")
        guard parts.count == 3,
              let year = Int(parts[0]),
              let month = Int(parts[1]),
              let day = Int(parts[2]) else {
            return nil
        }
        var comps = DateComponents()
        comps.year = year
        comps.month = month
        comps.day = day
        comps.hour = 0
        comps.minute = 0
        comps.second = 0
        return utcCalendar().date(from: comps)
    }

    private static func computeDaysBetween(
        earlierKey: String,
        laterKey: String,
        fallbackEarlier: Date,
        fallbackLater: Date
    ) -> Int {
        if let earlierDate = utcDate(from: earlierKey),
           let laterDate = utcDate(from: laterKey) {
            let dayDelta = utcCalendar().dateComponents([.day], from: earlierDate, to: laterDate).day ?? 1
            return max(1, abs(dayDelta))
        }
        let rawDelta = fallbackLater.timeIntervalSince(fallbackEarlier)
        guard rawDelta.isFinite else { return 1 }
        let clampedSeconds = Swift.min(Swift.max(abs(rawDelta), 0.0), 31_536_000_000.0)
        let intervalDays = MacroFormatting.safeInt(clampedSeconds / secondsPerDay, min: 1, max: 365_000, fallback: 1)
        return max(1, intervalDays)
    }
}
