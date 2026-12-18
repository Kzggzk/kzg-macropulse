import Foundation

private enum StressMath: Sendable {
    static func clamp(_ value: Double, min lower: Double, max upper: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return upper }
            if value == -.infinity { return lower }
            return Swift.min(Swift.max(0.0, lower), upper)
        }
        return Swift.min(Swift.max(value, lower), upper)
    }

    static func finite(_ value: Double, fallback: Double = 0.0) -> Double {
        value.isFinite ? value : fallback
    }
}

public struct ShockParameters: Codable, Equatable, Hashable, Sendable {
    /// Exogenous US 10Y Treasury yield shock in basis points (-150 ... +150 bps).
    public var rateShockBps: Double
    /// Exogenous WTI crude oil shock in percent (-40 ... +60%).
    public var oilShockPercent: Double
    /// Exogenous VIX implied volatility shock in index points (-10 ... +35 pts).
    public var vixShockPoints: Double
    /// Exogenous US Dollar Index (DXY) shock in percent (-10 ... +10%).
    public var dxyShockPercent: Double
    /// Exogenous US High-Yield credit spread shock in basis points (-100 ... +250 bps).
    public var creditShockBps: Double
    /// Exogenous USD/JPY FX carry shock in percent (-10 ... +10%; negative = violent JPY appreciation / carry unwind).
    public var fxCarryShockPercent: Double

    public static let neutral = ShockParameters(
        rateShockBps: 0,
        oilShockPercent: 0,
        vixShockPoints: 0,
        dxyShockPercent: 0,
        creditShockBps: 0,
        fxCarryShockPercent: 0
    )

    public init(
        rateShockBps: Double,
        oilShockPercent: Double,
        vixShockPoints: Double,
        dxyShockPercent: Double = 0,
        creditShockBps: Double = 0,
        fxCarryShockPercent: Double = 0
    ) {
        self.rateShockBps = StressMath.clamp(rateShockBps, min: -150.0, max: 150.0)
        self.oilShockPercent = StressMath.clamp(oilShockPercent, min: -40.0, max: 60.0)
        self.vixShockPoints = StressMath.clamp(vixShockPoints, min: -10.0, max: 35.0)
        self.dxyShockPercent = StressMath.clamp(dxyShockPercent, min: -10.0, max: 10.0)
        self.creditShockBps = StressMath.clamp(creditShockBps, min: -100.0, max: 250.0)
        self.fxCarryShockPercent = StressMath.clamp(fxCarryShockPercent, min: -10.0, max: 10.0)
    }

    fileprivate var sanitized: ShockParameters {
        ShockParameters(
            rateShockBps: rateShockBps,
            oilShockPercent: oilShockPercent,
            vixShockPoints: vixShockPoints,
            dxyShockPercent: dxyShockPercent,
            creditShockBps: creditShockBps,
            fxCarryShockPercent: fxCarryShockPercent
        )
    }

    private enum CodingKeys: String, CodingKey {
        case rateShockBps
        case oilShockPercent
        case vixShockPoints
        case dxyShockPercent
        case creditShockBps
        case fxCarryShockPercent
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let rate = try container.decode(Double.self, forKey: .rateShockBps)
        let oil = try container.decode(Double.self, forKey: .oilShockPercent)
        let vix = try container.decode(Double.self, forKey: .vixShockPoints)
        let dxy = try container.decodeIfPresent(Double.self, forKey: .dxyShockPercent) ?? 0.0
        let credit = try container.decodeIfPresent(Double.self, forKey: .creditShockBps) ?? 0.0
        let fxCarry = try container.decodeIfPresent(Double.self, forKey: .fxCarryShockPercent) ?? 0.0
        self.init(
            rateShockBps: rate,
            oilShockPercent: oil,
            vixShockPoints: vix,
            dxyShockPercent: dxy,
            creditShockBps: credit,
            fxCarryShockPercent: fxCarry
        )
    }

    public var isNeutral: Bool {
        let clean = sanitized
        return abs(clean.rateShockBps) < 0.01
            && abs(clean.oilShockPercent) < 0.01
            && abs(clean.vixShockPoints) < 0.01
            && abs(clean.dxyShockPercent) < 0.01
            && abs(clean.creditShockBps) < 0.01
            && abs(clean.fxCarryShockPercent) < 0.01
    }

    public var hasProShocks: Bool {
        let clean = sanitized
        return abs(clean.creditShockBps) >= 0.01 || abs(clean.fxCarryShockPercent) >= 0.01
    }

    public var compactSummary: String {
        let clean = sanitized
        var parts: [String] = []
        if abs(clean.rateShockBps) >= 0.5 {
            parts.append(String(format: "%+.0fbp", clean.rateShockBps))
        }
        if abs(clean.oilShockPercent) >= 0.5 {
            parts.append(String(format: "WTI %+.0f%%", clean.oilShockPercent))
        }
        if abs(clean.vixShockPoints) >= 0.5 {
            parts.append(String(format: "VIX %+.0f", clean.vixShockPoints))
        }
        if abs(clean.dxyShockPercent) >= 0.25 {
            parts.append(String(format: "DXY %+.1f%%", clean.dxyShockPercent))
        }
        if abs(clean.creditShockBps) >= 1.0 {
            parts.append(String(format: "HY %+.0fbp", clean.creditShockBps))
        }
        if abs(clean.fxCarryShockPercent) >= 0.25 {
            parts.append(String(format: "JPY %+.1f%%", clean.fxCarryShockPercent))
        }
        return parts.isEmpty ? "NEUTRAL" : parts.prefix(2).joined(separator: " · ")
    }
}

public struct SavedStressScenario: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let shocks: ShockParameters
    public let createdAt: Date

    public init(
        id: String = UUID().uuidString,
        name: String,
        shocks: ShockParameters,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.shocks = shocks
        self.createdAt = createdAt
    }

    public var summaryTag: String {
        shocks.compactSummary
    }
}

public enum CustomScenarioStore: Sendable {
    public static let maxSavedCount = 5
    private static let storageKey = "com.kzg.macropulse.savedStressScenarios.v1"

    public static func load(defaults: UserDefaults = .standard) -> [SavedStressScenario] {
        guard let data = defaults.data(forKey: storageKey) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let decoded = try? decoder.decode([SavedStressScenario].self, from: data) else {
            return []
        }
        return Array(decoded.prefix(maxSavedCount))
    }

    public static func save(_ scenarios: [SavedStressScenario], defaults: UserDefaults = .standard) {
        let capped = Array(scenarios.prefix(maxSavedCount))
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(capped) else { return }
        defaults.set(data, forKey: storageKey)
    }

    public static func upsert(
        name: String,
        shocks: ShockParameters,
        existing: [SavedStressScenario],
        defaults: UserDefaults = .standard,
        now: Date = Date()
    ) -> [SavedStressScenario] {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedName = trimmed.isEmpty ? "Custom #\(existing.count + 1)" : String(trimmed.prefix(28))
        let scenario = SavedStressScenario(name: resolvedName, shocks: shocks, createdAt: now)
        var updated = existing.filter { $0.name.lowercased() != resolvedName.lowercased() }
        updated.insert(scenario, at: 0)
        if updated.count > maxSavedCount {
            updated = Array(updated.prefix(maxSavedCount))
        }
        save(updated, defaults: defaults)
        return updated
    }

    public static func delete(
        id: String,
        existing: [SavedStressScenario],
        defaults: UserDefaults = .standard
    ) -> [SavedStressScenario] {
        let updated = existing.filter { $0.id != id }
        save(updated, defaults: defaults)
        return updated
    }
}

public enum EducationalMixBucket: String, CaseIterable, Identifiable, Hashable, Sendable {
    case equitiesTech
    case goldCommodities
    case treasuriesCash
    case digitalAssets

    public var id: String { rawValue }

    public func shortLabel(isChinese: Bool) -> String {
        switch self {
        case .equitiesTech: return isChinese ? "权益科技" : "Equities/Tech"
        case .goldCommodities: return isChinese ? "黄金商品" : "Gold/Cmdty"
        case .treasuriesCash: return isChinese ? "美债现金" : "Treasuries"
        case .digitalAssets: return isChinese ? "数字资产" : "Digital"
        }
    }
}

public enum EducationalDrawdownSeverity: String, Codable, Hashable, Sendable {
    case benign
    case moderate
    case elevated
    case severe

    public func label(isChinese: Bool) -> String {
        switch self {
        case .benign: return isChinese ? "温和可控" : "BENIGN"
        case .moderate: return isChinese ? "轻度回撤" : "MODERATE"
        case .elevated: return isChinese ? "显著承压" : "ELEVATED"
        case .severe: return isChinese ? "深度回撤" : "SEVERE"
        }
    }
}

public struct EducationalAssetMix: Codable, Equatable, Hashable, Sendable {
    public var equitiesTech: Double
    public var goldCommodities: Double
    public var treasuriesCash: Double
    public var digitalAssets: Double

    public static let balancedDefault = EducationalAssetMix(
        equitiesTech: 40.0,
        goldCommodities: 20.0,
        treasuriesCash: 30.0,
        digitalAssets: 10.0
    )

    public init(
        equitiesTech: Double,
        goldCommodities: Double,
        treasuriesCash: Double,
        digitalAssets: Double
    ) {
        self.equitiesTech = equitiesTech.isFinite ? max(0.0, equitiesTech) : 0.0
        self.goldCommodities = goldCommodities.isFinite ? max(0.0, goldCommodities) : 0.0
        self.treasuriesCash = treasuriesCash.isFinite ? max(0.0, treasuriesCash) : 0.0
        self.digitalAssets = digitalAssets.isFinite ? max(0.0, digitalAssets) : 0.0
    }

    public static func loadPersisted(defaults: UserDefaults = .standard) -> EducationalAssetMix {
        guard let weights = SnapshotStore.loadEducationalMixWeights(defaults: defaults),
              weights.count == 4 else {
            return .balancedDefault
        }
        return EducationalAssetMix(
            equitiesTech: weights[0],
            goldCommodities: weights[1],
            treasuriesCash: weights[2],
            digitalAssets: weights[3]
        ).normalized()
    }

    public func persist(defaults: UserDefaults = .standard) {
        SnapshotStore.saveEducationalMixWeights(
            [equitiesTech, goldCommodities, treasuriesCash, digitalAssets],
            defaults: defaults
        )
    }

    public var totalWeight: Double {
        let eq = (equitiesTech.isFinite && equitiesTech > 0.0) ? equitiesTech : 0.0
        let cmd = (goldCommodities.isFinite && goldCommodities > 0.0) ? goldCommodities : 0.0
        let trs = (treasuriesCash.isFinite && treasuriesCash > 0.0) ? treasuriesCash : 0.0
        let dig = (digitalAssets.isFinite && digitalAssets > 0.0) ? digitalAssets : 0.0
        let sum = eq + cmd + trs + dig
        return sum.isFinite ? sum : 0.0
    }

    public func weight(for bucket: EducationalMixBucket) -> Double {
        switch bucket {
        case .equitiesTech: return equitiesTech
        case .goldCommodities: return goldCommodities
        case .treasuriesCash: return treasuriesCash
        case .digitalAssets: return digitalAssets
        }
    }

    public func normalized() -> EducationalAssetMix {
        let eq = (equitiesTech.isFinite && equitiesTech > 0.0) ? equitiesTech : 0.0
        let cmd = (goldCommodities.isFinite && goldCommodities > 0.0) ? goldCommodities : 0.0
        let trs = (treasuriesCash.isFinite && treasuriesCash > 0.0) ? treasuriesCash : 0.0
        let dig = (digitalAssets.isFinite && digitalAssets > 0.0) ? digitalAssets : 0.0
        let sum = eq + cmd + trs + dig
        guard sum.isFinite && sum > 1e-6 else {
            return EducationalAssetMix(
                equitiesTech: 25.0,
                goldCommodities: 25.0,
                treasuriesCash: 25.0,
                digitalAssets: 25.0
            )
        }
        let scale = 100.0 / sum
        guard scale.isFinite else {
            return EducationalAssetMix(
                equitiesTech: 25.0,
                goldCommodities: 25.0,
                treasuriesCash: 25.0,
                digitalAssets: 25.0
            )
        }
        return EducationalAssetMix(
            equitiesTech: StressMath.clamp(eq * scale, min: 0.0, max: 100.0),
            goldCommodities: StressMath.clamp(cmd * scale, min: 0.0, max: 100.0),
            treasuriesCash: StressMath.clamp(trs * scale, min: 0.0, max: 100.0),
            digitalAssets: StressMath.clamp(dig * scale, min: 0.0, max: 100.0)
        )
    }

    /// Adjusts a single bucket to `newValue` (0...100) and proportionally re-normalizes
    /// the remaining 3 buckets so total weight always equals exact 100%.
    public func updating(_ bucket: EducationalMixBucket, to newValue: Double) -> EducationalAssetMix {
        let clamped = StressMath.clamp(newValue, min: 0.0, max: 100.0)
        let remainingBudget = max(0.0, 100.0 - clamped)

        var values: [EducationalMixBucket: Double] = [
            .equitiesTech: (equitiesTech.isFinite && equitiesTech > 0.0) ? equitiesTech : 0.0,
            .goldCommodities: (goldCommodities.isFinite && goldCommodities > 0.0) ? goldCommodities : 0.0,
            .treasuriesCash: (treasuriesCash.isFinite && treasuriesCash > 0.0) ? treasuriesCash : 0.0,
            .digitalAssets: (digitalAssets.isFinite && digitalAssets > 0.0) ? digitalAssets : 0.0
        ]
        let others = EducationalMixBucket.allCases.filter { $0 != bucket }
        let otherSum = others.reduce(0.0) { $0 + (values[$1] ?? 0.0) }

        values[bucket] = clamped
        if otherSum.isFinite && otherSum > 1e-6 {
            for other in others {
                let share = (values[other] ?? 0.0) / otherSum
                values[other] = StressMath.clamp(remainingBudget * share, min: 0.0, max: 100.0)
            }
        } else {
            let equalShare = remainingBudget / Double(others.count)
            for other in others {
                values[other] = equalShare
            }
        }

        return EducationalAssetMix(
            equitiesTech: values[.equitiesTech] ?? 0.0,
            goldCommodities: values[.goldCommodities] ?? 0.0,
            treasuriesCash: values[.treasuriesCash] ?? 0.0,
            digitalAssets: values[.digitalAssets] ?? 0.0
        )
    }
}

public struct EducationalMixSensitivityResult: Hashable, Sendable {
    public let normalizedMix: EducationalAssetMix
    public let totalImpactPercent: Double
    public let equitiesContribution: Double
    public let commoditiesContribution: Double
    public let treasuriesContribution: Double
    public let digitalContribution: Double

    public init(
        normalizedMix: EducationalAssetMix,
        totalImpactPercent: Double,
        equitiesContribution: Double,
        commoditiesContribution: Double,
        treasuriesContribution: Double,
        digitalContribution: Double
    ) {
        self.normalizedMix = normalizedMix
        self.totalImpactPercent = totalImpactPercent
        self.equitiesContribution = equitiesContribution
        self.commoditiesContribution = commoditiesContribution
        self.treasuriesContribution = treasuriesContribution
        self.digitalContribution = digitalContribution
    }

    public func contribution(for bucket: EducationalMixBucket) -> Double {
        switch bucket {
        case .equitiesTech: return equitiesContribution
        case .goldCommodities: return commoditiesContribution
        case .treasuriesCash: return treasuriesContribution
        case .digitalAssets: return digitalContribution
        }
    }

    public var primaryRiskBucket: EducationalMixBucket? {
        let ranked = EducationalMixBucket.allCases.map { ($0, contribution(for: $0)) }
        guard let worst = ranked.min(by: { $0.1 < $1.1 }), worst.1 < -0.05 else {
            return nil
        }
        return worst.0
    }

    public var bestHedgeBucket: EducationalMixBucket? {
        let ranked = EducationalMixBucket.allCases.map { ($0, contribution(for: $0)) }
        guard let best = ranked.max(by: { $0.1 < $1.1 }), best.1 > 0.05 else {
            return nil
        }
        return best.0
    }

    public var drawdownSeverity: EducationalDrawdownSeverity {
        if totalImpactPercent <= -4.0 {
            return .severe
        } else if totalImpactPercent <= -2.0 {
            return .elevated
        } else if totalImpactPercent <= -0.5 {
            return .moderate
        } else {
            return .benign
        }
    }

    public func riskSummaryLine(isChinese: Bool) -> String? {
        let risk = primaryRiskBucket
        let hedge = bestHedgeBucket
        guard risk != nil || hedge != nil else { return nil }

        var parts: [String] = []
        if let risk {
            let formatted = MacroFormatting.signedPercent(contribution(for: risk), decimals: 1)
            if isChinese {
                parts.append("主拖累 \(risk.shortLabel(isChinese: true)) (\(formatted))")
            } else {
                parts.append("Primary Drag \(risk.shortLabel(isChinese: false)) (\(formatted))")
            }
        }
        if let hedge {
            let formatted = MacroFormatting.signedPercent(contribution(for: hedge), decimals: 1)
            if isChinese {
                parts.append("最佳缓冲 \(hedge.shortLabel(isChinese: true)) (\(formatted))")
            } else {
                parts.append("Best Cushion \(hedge.shortLabel(isChinese: false)) (\(formatted))")
            }
        }
        return parts.joined(separator: " · ")
    }
}

public struct EducationalMixTemplate: Identifiable, Hashable, Sendable {
    public let id: String
    public let titleEN: String
    public let titleZH: String
    public let mix: EducationalAssetMix

    public init(
        id: String,
        titleEN: String,
        titleZH: String,
        mix: EducationalAssetMix
    ) {
        self.id = id
        self.titleEN = titleEN
        self.titleZH = titleZH
        self.mix = mix
    }

    public func title(isChinese: Bool) -> String {
        isChinese ? titleZH : titleEN
    }
}

public struct StressScenarioPreset: Identifiable, Hashable, Sendable {
    public let id: String
    public let titleEN: String
    public let titleZH: String
    public let subtitleEN: String
    public let subtitleZH: String
    public let tagEN: String
    public let tagZH: String
    public let shocks: ShockParameters

    public func title(isChinese: Bool) -> String { isChinese ? titleZH : titleEN }
    public func subtitle(isChinese: Bool) -> String { isChinese ? subtitleZH : subtitleEN }
    public func tag(isChinese: Bool) -> String { isChinese ? tagZH : tagEN }
}

public struct AssetImpulseResult: Identifiable, Hashable, Sendable {
    public let asset: MacroAssetID
    public let baselinePrice: Double
    public let projectedPrice: Double
    public let projectedReturnPercent: Double
    public let projectedAbsoluteChange: Double
    public let rateContribution: Double
    public let oilContribution: Double
    public let vixContribution: Double
    public let dxyContribution: Double
    public let creditContribution: Double
    public let fxCarryContribution: Double

    public init(
        asset: MacroAssetID,
        baselinePrice: Double,
        projectedPrice: Double,
        projectedReturnPercent: Double,
        projectedAbsoluteChange: Double,
        rateContribution: Double,
        oilContribution: Double,
        vixContribution: Double,
        dxyContribution: Double,
        creditContribution: Double = 0.0,
        fxCarryContribution: Double = 0.0
    ) {
        self.asset = asset
        self.baselinePrice = baselinePrice
        self.projectedPrice = projectedPrice
        self.projectedReturnPercent = projectedReturnPercent
        self.projectedAbsoluteChange = projectedAbsoluteChange
        self.rateContribution = rateContribution
        self.oilContribution = oilContribution
        self.vixContribution = vixContribution
        self.dxyContribution = dxyContribution
        self.creditContribution = creditContribution
        self.fxCarryContribution = fxCarryContribution
    }

    public var id: MacroAssetID { asset }

    /// For Treasury yields (`US10Y`, `US3M`, `US5Y`, `US30Y`), represents basis point move; nil for non-rate assets.
    public var projectedYieldBpsChange: Double? {
        guard asset == .us10y || asset == .us3m || asset == .us5y || asset == .us30y else { return nil }
        return StressMath.finite(projectedAbsoluteChange * 100.0)
    }
}

public struct StressSimulationResult: Hashable, Sendable {
    public let shocks: ShockParameters
    public let impulses: [AssetImpulseResult]
    public let projectedRegime: RegimeAssessment
    public let hardestHit: AssetImpulseResult?
    public let topBeneficiary: AssetImpulseResult?

    public var impulsesSortedByReturn: [AssetImpulseResult] {
        impulses.sorted { lhs, rhs in
            let lhsVal = lhs.projectedReturnPercent.isFinite ? lhs.projectedReturnPercent : 0.0
            let rhsVal = rhs.projectedReturnPercent.isFinite ? rhs.projectedReturnPercent : 0.0
            return lhsVal > rhsVal
        }
    }

    public func impactHeadline(isChinese: Bool) -> String? {
        guard !shocks.isNeutral, let worst = hardestHit, let best = topBeneficiary else {
            return nil
        }
        let bestStr = MacroFormatting.signedPercent(best.projectedReturnPercent, decimals: 1)
        let worstStr = MacroFormatting.signedPercent(worst.projectedReturnPercent, decimals: 1)
        if isChinese {
            return "受益居前 \(best.asset.shortTicker) (\(bestStr)) · 承压最大 \(worst.asset.shortTicker) (\(worstStr))"
        } else {
            return "Top Lift \(best.asset.shortTicker) (\(bestStr)) · Largest Drag \(worst.asset.shortTicker) (\(worstStr))"
        }
    }
}

public struct CorrelationInsight: Identifiable, Hashable, Sendable {
    public let row: MacroAssetID
    public let col: MacroAssetID
    public let coefficient: Double
    public let explanationEN: String
    public let explanationZH: String

    public var id: String { "\(row.rawValue)_\(col.rawValue)" }

    public func explanation(isChinese: Bool) -> String {
        isChinese ? explanationZH : explanationEN
    }
}

public struct MacroFactorSensitivity: Identifiable, Hashable, Sendable {
    public let id: String
    public let factorEN: String
    public let factorZH: String
    public let shockBadge: String
    public let estimatedMovePercent: Double
    public let shockParams: ShockParameters

    public init(
        id: String,
        factorEN: String,
        factorZH: String,
        shockBadge: String,
        estimatedMovePercent: Double,
        shockParams: ShockParameters
    ) {
        self.id = id
        self.factorEN = factorEN
        self.factorZH = factorZH
        self.shockBadge = shockBadge
        self.estimatedMovePercent = estimatedMovePercent
        self.shockParams = shockParams
    }

    public func factor(isChinese: Bool) -> String {
        isChinese ? factorZH : factorEN
    }
}

public struct HistoricalAnalogMatch: Identifiable, Hashable, Sendable {
    public let id: String
    public let yearLabel: String
    public let titleEN: String
    public let titleZH: String
    public let matchPercent: Int
    public let regime: MacroRegime
    public let lessonEN: String
    public let lessonZH: String
    public let keyWinners: [MacroAssetID]
    public let keyLosers: [MacroAssetID]
    public let referenceShocks: ShockParameters

    public init(
        id: String,
        yearLabel: String,
        titleEN: String,
        titleZH: String,
        matchPercent: Int,
        regime: MacroRegime,
        lessonEN: String,
        lessonZH: String,
        keyWinners: [MacroAssetID],
        keyLosers: [MacroAssetID],
        referenceShocks: ShockParameters
    ) {
        self.id = id
        self.yearLabel = yearLabel
        self.titleEN = titleEN
        self.titleZH = titleZH
        self.matchPercent = min(max(matchPercent, 0), 99)
        self.regime = regime
        self.lessonEN = lessonEN
        self.lessonZH = lessonZH
        self.keyWinners = keyWinners
        self.keyLosers = keyLosers
        self.referenceShocks = referenceShocks
    }

    public func title(isChinese: Bool) -> String {
        isChinese ? titleZH : titleEN
    }

    public func lesson(isChinese: Bool) -> String {
        isChinese ? lessonZH : lessonEN
    }
}

public struct TransmissionNode: Identifiable, Hashable, Sendable {
    public let id: String
    public let stageIndex: Int
    public let titleEN: String
    public let titleZH: String
    public let detailEN: String
    public let detailZH: String
    public let linkedAssets: [MacroAssetID]

    public init(
        id: String,
        stageIndex: Int,
        titleEN: String,
        titleZH: String,
        detailEN: String,
        detailZH: String,
        linkedAssets: [MacroAssetID]
    ) {
        self.id = id
        self.stageIndex = stageIndex
        self.titleEN = titleEN
        self.titleZH = titleZH
        self.detailEN = detailEN
        self.detailZH = detailZH
        self.linkedAssets = linkedAssets
    }

    public func title(isChinese: Bool) -> String {
        isChinese ? titleZH : titleEN
    }

    public func detail(isChinese: Bool) -> String {
        isChinese ? detailZH : detailEN
    }
}

public struct PortfolioTiltSolution: Identifiable, Hashable, Sendable {
    public let id: String
    public let styleEN: String
    public let styleZH: String
    public let rationaleEN: String
    public let rationaleZH: String
    public let suggestedMix: EducationalAssetMix
    public let projectedImpactPercent: Double
    public let improvementVsCurrentPercent: Double

    public init(
        id: String,
        styleEN: String,
        styleZH: String,
        rationaleEN: String,
        rationaleZH: String,
        suggestedMix: EducationalAssetMix,
        projectedImpactPercent: Double,
        improvementVsCurrentPercent: Double
    ) {
        self.id = id
        self.styleEN = styleEN
        self.styleZH = styleZH
        self.rationaleEN = rationaleEN
        self.rationaleZH = rationaleZH
        self.suggestedMix = suggestedMix
        self.projectedImpactPercent = projectedImpactPercent
        self.improvementVsCurrentPercent = improvementVsCurrentPercent
    }

    public func style(isChinese: Bool) -> String {
        isChinese ? styleZH : styleEN
    }

    public func rationale(isChinese: Bool) -> String {
        isChinese ? rationaleZH : rationaleEN
    }
}

public struct RiskBudgetEvaluation: Hashable, Sendable {
    public let maxDrawdownPercent: Double
    public let currentImpactPercent: Double
    public let isBreached: Bool
    public let excessLossPercent: Double
    public let utilizationRatio: Double
    public let autoFitMix: EducationalAssetMix
    public let autoFitImpactPercent: Double
    public let guidanceEN: String
    public let guidanceZH: String

    public init(
        maxDrawdownPercent: Double,
        currentImpactPercent: Double,
        isBreached: Bool,
        excessLossPercent: Double,
        utilizationRatio: Double,
        autoFitMix: EducationalAssetMix,
        autoFitImpactPercent: Double,
        guidanceEN: String,
        guidanceZH: String
    ) {
        self.maxDrawdownPercent = maxDrawdownPercent
        self.currentImpactPercent = currentImpactPercent
        self.isBreached = isBreached
        self.excessLossPercent = excessLossPercent
        self.utilizationRatio = utilizationRatio
        self.autoFitMix = autoFitMix
        self.autoFitImpactPercent = autoFitImpactPercent
        self.guidanceEN = guidanceEN
        self.guidanceZH = guidanceZH
    }

    public func guidance(isChinese: Bool) -> String {
        isChinese ? guidanceZH : guidanceEN
    }
}

public enum StressEngine: Sendable {
    /// Five empirically crafted institutional macro stress scenarios (4-factor calibrated).
    public static let presets: [StressScenarioPreset] = [
        StressScenarioPreset(
            id: "hawkish_repricing",
            titleEN: "Hawkish Repricing",
            titleZH: "鹰派利率重定价",
            subtitleEN: "Sticky inflation lifts yields +75 bps & DXY +3%, compressing multiples.",
            subtitleZH: "通胀粘性推升美债 +75 bps 与美元 +3%，长久期科技与黄金承压。",
            tagEN: "+75bp · DXY +3%",
            tagZH: "+75bp · 美元+3%",
            shocks: ShockParameters(rateShockBps: 75, oilShockPercent: 8, vixShockPoints: 7, dxyShockPercent: 3.0)
        ),
        StressScenarioPreset(
            id: "oil_supply_shock",
            titleEN: "Oil Supply Shock",
            titleZH: "原油断供滞胀冲击",
            subtitleEN: "Crude spike (+45%) taxes growth while lifting inflation & dollar bids.",
            subtitleZH: "地缘原油飙升 +45% 形成增长税，推高通胀预期与波动率。",
            tagEN: "WTI +45% · +35bp",
            tagZH: "原油 +45% · +35bp",
            shocks: ShockParameters(rateShockBps: 35, oilShockPercent: 45, vixShockPoints: 11, dxyShockPercent: 2.0)
        ),
        StressScenarioPreset(
            id: "liquidity_flush",
            titleEN: "Liquidity Flush",
            titleZH: "流动性恐慌出清",
            subtitleEN: "VIX jumps +26 pts & USD surges +4.5% as risk beta unwinds swiftly.",
            subtitleZH: "VIX 骤升 +26 点叠加美元走强 +4.5%，高 Beta 资产同步去杠杆。",
            tagEN: "VIX +26 · DXY +4.5%",
            tagZH: "VIX +26 · 美元+4.5%",
            shocks: ShockParameters(rateShockBps: -45, oilShockPercent: -18, vixShockPoints: 26, dxyShockPercent: 4.5)
        ),
        StressScenarioPreset(
            id: "soft_landing_pivot",
            titleEN: "Soft-Landing Pivot",
            titleZH: "软着陆降息转向",
            subtitleEN: "Orderly -75 bps easing & softer USD (-3.5%) lift equities and gold.",
            subtitleZH: "美债回落 -75 bps 与弱美元 -3.5% 共振，科技成长与黄金扩张。",
            tagEN: "-75bp · DXY -3.5%",
            tagZH: "-75bp · 美元-3.5%",
            shocks: ShockParameters(rateShockBps: -75, oilShockPercent: -10, vixShockPoints: -5, dxyShockPercent: -3.5)
        ),
        StressScenarioPreset(
            id: "goldilocks_disinflation",
            titleEN: "Goldilocks Relief",
            titleZH: "金发姑娘去通胀",
            subtitleEN: "Lower oil (-24%), calmer VIX (-6), and softer DXY fuel expansion.",
            subtitleZH: "油价回落 -24%、波动率收敛与美元走软共振，驱动流动性扩张。",
            tagEN: "WTI -24% · -50bp",
            tagZH: "原油 -24% · -50bp",
            shocks: ShockParameters(rateShockBps: -50, oilShockPercent: -24, vixShockPoints: -6, dxyShockPercent: -3.0)
        )
    ]

    /// Three iconic historical cross-asset crisis replays calibrated to 4-factor shocks.
    public static let historicalCrises: [StressScenarioPreset] = [
        StressScenarioPreset(
            id: "crisis_2020_covid",
            titleEN: "2020 Liquidity Freeze",
            titleZH: "2020 疫情流动性冻结",
            subtitleEN: "Mar-2020 dash for cash: yields -90bp, WTI -38%, VIX +32, USD +5%.",
            subtitleZH: "2020年3月现金挤兑：美债骤降 -90bp、原油 -38%、VIX 飙升 +32、美元 +5%。",
            tagEN: "-90bp · VIX +32",
            tagZH: "-90bp · VIX +32",
            shocks: ShockParameters(rateShockBps: -90, oilShockPercent: -38, vixShockPoints: 32, dxyShockPercent: 5.0)
        ),
        StressScenarioPreset(
            id: "crisis_2022_rates",
            titleEN: "2022 Inflation Tightening",
            titleZH: "2022 激进加息通胀冲击",
            subtitleEN: "Aggressive Fed tightening: yields +135bp, oil +35%, VIX +12, DXY +8%.",
            subtitleZH: "美联储暴力加息与能源通胀：利率 +135bp、原油 +35%、VIX +12、美元 +8%。",
            tagEN: "+135bp · DXY +8%",
            tagZH: "+135bp · 美元+8%",
            shocks: ShockParameters(rateShockBps: 135, oilShockPercent: 35, vixShockPoints: 12, dxyShockPercent: 8.0)
        ),
        StressScenarioPreset(
            id: "crisis_2024_yen_carry",
            titleEN: "2024 Yen Carry Unwind",
            titleZH: "2024 日元套息平仓风暴",
            subtitleEN: "Aug-2024 BOJ shock: VIX +22, DXY -4.5%, yields -25bp, WTI -8%.",
            subtitleZH: "2024年8月日央行加息冲击：VIX 急升 +22、美元回落 -4.5%、美债 -25bp。",
            tagEN: "VIX +22 · DXY -4.5%",
            tagZH: "VIX +22 · 美元-4.5%",
            shocks: ShockParameters(rateShockBps: -25, oilShockPercent: -8, vixShockPoints: 22, dxyShockPercent: -4.5)
        )
    ]

    /// Returns a calibrated non-neutral 6-factor macro shock tailored to each benchmark's primary risk driver
    /// for 1-tap Stress Lab launch from Asset Detail across all 36 benchmarks.
    public static func driverShock(for asset: MacroAssetID) -> ShockParameters {
        switch asset {
        case .us10y:
            return ShockParameters(rateShockBps: 75, oilShockPercent: 6, vixShockPoints: 6, dxyShockPercent: 2.5)
        case .us3m:
            return ShockParameters(rateShockBps: 50, oilShockPercent: 4, vixShockPoints: 4, dxyShockPercent: 2.0)
        case .dxy:
            return ShockParameters(rateShockBps: 45, oilShockPercent: -4, vixShockPoints: 6, dxyShockPercent: 5.5)
        case .vix:
            return ShockParameters(rateShockBps: -30, oilShockPercent: -12, vixShockPoints: 20, dxyShockPercent: 3.0)
        case .gold:
            return ShockParameters(rateShockBps: -65, oilShockPercent: 14, vixShockPoints: 8, dxyShockPercent: -4.0)
        case .wti:
            return ShockParameters(rateShockBps: 35, oilShockPercent: 40, vixShockPoints: 10, dxyShockPercent: 1.5)
        case .ndx:
            return ShockParameters(rateShockBps: 65, oilShockPercent: 4, vixShockPoints: 10, dxyShockPercent: 2.5)
        case .sox:
            return ShockParameters(rateShockBps: 50, oilShockPercent: 6, vixShockPoints: 14, dxyShockPercent: 3.0)
        case .btc:
            return ShockParameters(rateShockBps: 55, oilShockPercent: -6, vixShockPoints: 15, dxyShockPercent: 4.5)
        case .spx:
            return ShockParameters(rateShockBps: 40, oilShockPercent: 10, vixShockPoints: 12, dxyShockPercent: 2.5)
        case .hstech:
            return ShockParameters(rateShockBps: 45, oilShockPercent: -4, vixShockPoints: 10, dxyShockPercent: 5.0)
        case .hyg:
            return ShockParameters(rateShockBps: 55, oilShockPercent: -10, vixShockPoints: 18, dxyShockPercent: 3.5, creditShockBps: 150)
        case .copper:
            return ShockParameters(rateShockBps: -35, oilShockPercent: -22, vixShockPoints: 12, dxyShockPercent: 4.0)
        case .usdjpy:
            return ShockParameters(rateShockBps: -25, oilShockPercent: -8, vixShockPoints: 20, dxyShockPercent: -4.5, fxCarryShockPercent: -7.5)
        case .eth:
            return ShockParameters(rateShockBps: 60, oilShockPercent: -6, vixShockPoints: 16, dxyShockPercent: 4.5)
        case .tlt:
            return ShockParameters(rateShockBps: 90, oilShockPercent: 12, vixShockPoints: 6, dxyShockPercent: 2.5)
        case .tip:
            return ShockParameters(rateShockBps: 70, oilShockPercent: 18, vixShockPoints: 6, dxyShockPercent: 2.0)
        case .lqd:
            return ShockParameters(rateShockBps: 65, oilShockPercent: -4, vixShockPoints: 10, dxyShockPercent: 2.5, creditShockBps: 110)
        case .eurusd:
            return ShockParameters(rateShockBps: 50, oilShockPercent: 12, vixShockPoints: 8, dxyShockPercent: 5.5)
        case .usdcny:
            return ShockParameters(rateShockBps: 45, oilShockPercent: 6, vixShockPoints: 10, dxyShockPercent: 5.0, fxCarryShockPercent: 3.0)
        case .silver:
            return ShockParameters(rateShockBps: -55, oilShockPercent: 18, vixShockPoints: -4, dxyShockPercent: -4.5)
        case .natgas:
            return ShockParameters(rateShockBps: 25, oilShockPercent: 35, vixShockPoints: 8, dxyShockPercent: 1.0)
        case .rut:
            return ShockParameters(rateShockBps: 65, oilShockPercent: 6, vixShockPoints: 16, dxyShockPercent: 2.5, creditShockBps: 145)
        case .nikkei:
            return ShockParameters(rateShockBps: -25, oilShockPercent: -6, vixShockPoints: 20, dxyShockPercent: -4.0, fxCarryShockPercent: -7.5)
        case .us5y:
            return ShockParameters(rateShockBps: 70, oilShockPercent: 5, vixShockPoints: 6, dxyShockPercent: 2.5)
        case .us30y:
            return ShockParameters(rateShockBps: 85, oilShockPercent: 12, vixShockPoints: 6, dxyShockPercent: 2.0)
        case .dax:
            return ShockParameters(rateShockBps: 35, oilShockPercent: 22, vixShockPoints: 14, dxyShockPercent: 4.0, creditShockBps: 90)
        case .eem:
            return ShockParameters(rateShockBps: 60, oilShockPercent: -6, vixShockPoints: 14, dxyShockPercent: 6.0, creditShockBps: 110)
        case .xlf:
            return ShockParameters(rateShockBps: -40, oilShockPercent: -10, vixShockPoints: 18, dxyShockPercent: 2.5, creditShockBps: 175)
        case .sol:
            return ShockParameters(rateShockBps: 65, oilShockPercent: -8, vixShockPoints: 18, dxyShockPercent: 5.0, creditShockBps: 120, fxCarryShockPercent: -5.0)
        case .nvda:
            return ShockParameters(rateShockBps: 55, oilShockPercent: 4, vixShockPoints: 16, dxyShockPercent: 3.0, fxCarryShockPercent: -5.5)
        case .aapl:
            return ShockParameters(rateShockBps: 55, oilShockPercent: 8, vixShockPoints: 10, dxyShockPercent: 4.5, fxCarryShockPercent: -2.0)
        case .msft:
            return ShockParameters(rateShockBps: 65, oilShockPercent: 4, vixShockPoints: 10, dxyShockPercent: 3.5)
        case .tsla:
            return ShockParameters(rateShockBps: 80, oilShockPercent: -10, vixShockPoints: 18, dxyShockPercent: 3.0, creditShockBps: 120)
        case .tsm:
            return ShockParameters(rateShockBps: 50, oilShockPercent: 10, vixShockPoints: 15, dxyShockPercent: 4.5, fxCarryShockPercent: -5.0)
        case .amzn:
            return ShockParameters(rateShockBps: 65, oilShockPercent: 16, vixShockPoints: 12, dxyShockPercent: 3.0, creditShockBps: 85)
        }
    }

    /// Empirically calibrated 6-factor sensitivity betas per unit shock:
    /// - rateUnit:    per +100 bps US10Y rate shock
    /// - oilUnit:     per +10% WTI crude oil shock
    /// - vixUnit:     per +10 pt VIX shock
    /// - dxyUnit:     per +5% US Dollar Index (DXY) shock
    /// - creditUnit:  per +100 bps HY credit spread widening shock
    /// - fxCarryUnit: per +5% USD/JPY carry expansion shock (negative = violent JPY appreciation / carry unwind)
    private struct BetaVector: Sendable {
        let per100BpsRate: Double
        let per10PctOil: Double
        let per10PtVix: Double
        let per5PctDxy: Double
        let per100BpsCredit: Double
        let per5PctFxCarry: Double
    }

    private static let betas: [MacroAssetID: BetaVector] = [
        // Return-based sensitivities (%) for all 31 price-anchored benchmarks
        .dxy:    BetaVector(per100BpsRate:   2.40, per10PctOil:  0.45, per10PtVix:   1.35, per5PctDxy:  5.00, per100BpsCredit:  1.80, per5PctFxCarry:  1.45),
        .gold:   BetaVector(per100BpsRate:  -4.80, per10PctOil:  1.35, per10PtVix:   2.10, per5PctDxy: -5.80, per100BpsCredit:  2.20, per5PctFxCarry: -1.40),
        .wti:    BetaVector(per100BpsRate:  -1.20, per10PctOil: 10.00, per10PtVix:  -3.40, per5PctDxy: -2.60, per100BpsCredit: -3.20, per5PctFxCarry:  1.40),
        .ndx:    BetaVector(per100BpsRate:  -7.80, per10PctOil: -1.40, per10PtVix:  -8.20, per5PctDxy: -3.90, per100BpsCredit: -3.90, per5PctFxCarry:  3.40),
        .sox:    BetaVector(per100BpsRate:  -9.20, per10PctOil: -1.90, per10PtVix: -10.40, per5PctDxy: -4.40, per100BpsCredit: -4.80, per5PctFxCarry:  4.20),
        .btc:    BetaVector(per100BpsRate: -11.50, per10PctOil: -1.10, per10PtVix: -12.80, per5PctDxy: -7.50, per100BpsCredit: -6.50, per5PctFxCarry:  5.20),
        .spx:    BetaVector(per100BpsRate:  -5.20, per10PctOil: -1.20, per10PtVix:  -6.80, per5PctDxy: -3.10, per100BpsCredit: -3.60, per5PctFxCarry:  2.20),
        .hstech: BetaVector(per100BpsRate:  -8.60, per10PctOil: -1.50, per10PtVix:  -8.90, per5PctDxy: -6.80, per100BpsCredit: -4.20, per5PctFxCarry:  1.80),
        .hyg:    BetaVector(per100BpsRate:  -3.60, per10PctOil: -0.85, per10PtVix:  -4.60, per5PctDxy: -1.80, per100BpsCredit: -5.80, per5PctFxCarry:  1.60),
        .copper: BetaVector(per100BpsRate:  -2.40, per10PctOil:  2.10, per10PtVix:  -5.20, per5PctDxy: -4.20, per100BpsCredit: -4.10, per5PctFxCarry:  2.10),
        .usdjpy: BetaVector(per100BpsRate:   3.80, per10PctOil:  0.55, per10PtVix:  -3.40, per5PctDxy:  4.40, per100BpsCredit: -2.10, per5PctFxCarry:  5.00),
        .eth:    BetaVector(per100BpsRate: -13.80, per10PctOil: -1.30, per10PtVix: -15.20, per5PctDxy: -8.80, per100BpsCredit: -7.80, per5PctFxCarry:  6.40),
        .tlt:    BetaVector(per100BpsRate: -15.50, per10PctOil: -1.40, per10PtVix:   3.20, per5PctDxy: -1.90, per100BpsCredit:  3.40, per5PctFxCarry: -2.20),
        // v1.04 Expanded 8 global benchmarks (TIPS, IG Credit, EUR, CNY, Silver, NatGas, Russell 2000, Nikkei 225)
        .tip:    BetaVector(per100BpsRate:  -6.40, per10PctOil:  1.10, per10PtVix:   1.85, per5PctDxy: -1.20, per100BpsCredit:  1.60, per5PctFxCarry: -1.00),
        .lqd:    BetaVector(per100BpsRate:  -8.20, per10PctOil: -0.90, per10PtVix:  -1.60, per5PctDxy: -1.40, per100BpsCredit: -2.40, per5PctFxCarry:  0.60),
        .eurusd: BetaVector(per100BpsRate:  -2.35, per10PctOil: -0.65, per10PtVix:  -1.40, per5PctDxy: -4.85, per100BpsCredit: -1.60, per5PctFxCarry: -0.90),
        .usdcny: BetaVector(per100BpsRate:   1.65, per10PctOil:  0.45, per10PtVix:   1.15, per5PctDxy:  2.60, per100BpsCredit:  1.10, per5PctFxCarry:  1.25),
        .silver: BetaVector(per100BpsRate:  -6.40, per10PctOil:  2.20, per10PtVix:  -1.60, per5PctDxy: -7.20, per100BpsCredit: -1.40, per5PctFxCarry:  0.90),
        .natgas: BetaVector(per100BpsRate:  -0.90, per10PctOil:  6.80, per10PtVix:  -2.40, per5PctDxy: -2.10, per100BpsCredit: -1.50, per5PctFxCarry:  0.60),
        .rut:    BetaVector(per100BpsRate:  -7.10, per10PctOil: -1.60, per10PtVix:  -8.80, per5PctDxy: -2.60, per100BpsCredit: -7.40, per5PctFxCarry:  2.60),
        .nikkei: BetaVector(per100BpsRate:  -3.20, per10PctOil: -1.80, per10PtVix:  -7.40, per5PctDxy:  1.10, per100BpsCredit: -3.50, per5PctFxCarry:  4.60),
        // v1.06 Expanded 10 price-anchored benchmarks (DAX, EEM, XLF, SOL, AI Mega-Caps)
        .dax:    BetaVector(per100BpsRate:  -4.40, per10PctOil: -2.60, per10PtVix:  -7.60, per5PctDxy: -3.20, per100BpsCredit: -4.20, per5PctFxCarry:  2.40),
        .eem:    BetaVector(per100BpsRate:  -6.80, per10PctOil: -0.90, per10PtVix:  -8.40, per5PctDxy: -6.90, per100BpsCredit: -5.40, per5PctFxCarry:  2.80),
        .xlf:    BetaVector(per100BpsRate:   2.20, per10PctOil: -1.10, per10PtVix:  -7.80, per5PctDxy: -1.80, per100BpsCredit: -6.80, per5PctFxCarry:  2.10),
        .sol:    BetaVector(per100BpsRate: -16.50, per10PctOil: -1.50, per10PtVix: -18.50, per5PctDxy: -10.40, per100BpsCredit: -9.20, per5PctFxCarry:  7.80),
        .nvda:   BetaVector(per100BpsRate: -11.40, per10PctOil: -1.80, per10PtVix: -12.60, per5PctDxy: -5.10, per100BpsCredit: -5.20, per5PctFxCarry:  5.40),
        .aapl:   BetaVector(per100BpsRate:  -6.40, per10PctOil: -1.10, per10PtVix:  -6.50, per5PctDxy: -4.60, per100BpsCredit: -2.80, per5PctFxCarry:  2.40),
        .msft:   BetaVector(per100BpsRate:  -7.20, per10PctOil: -0.90, per10PtVix:  -6.90, per5PctDxy: -3.80, per100BpsCredit: -2.60, per5PctFxCarry:  2.80),
        .tsla:   BetaVector(per100BpsRate: -12.80, per10PctOil:  1.40, per10PtVix: -14.20, per5PctDxy: -4.80, per100BpsCredit: -6.80, per5PctFxCarry:  5.20),
        .tsm:    BetaVector(per100BpsRate:  -8.40, per10PctOil: -2.10, per10PtVix:  -9.80, per5PctDxy: -5.40, per100BpsCredit: -4.40, per5PctFxCarry:  4.60),
        .amzn:   BetaVector(per100BpsRate:  -8.60, per10PctOil: -2.40, per10PtVix:  -8.50, per5PctDxy: -3.60, per100BpsCredit: -4.10, per5PctFxCarry:  3.20),
        // Direct-level anchors (computed in native yield/index units, included here for completeness)
        .us10y:  BetaVector(per100BpsRate:  20.00, per10PctOil:  1.60, per10PtVix:  -2.40, per5PctDxy:  2.00, per100BpsCredit: -3.60, per5PctFxCarry:  2.40),
        .us3m:   BetaVector(per100BpsRate:  13.00, per10PctOil:  0.70, per10PtVix:  -1.40, per5PctDxy:  1.40, per100BpsCredit: -2.40, per5PctFxCarry:  1.40),
        .us5y:   BetaVector(per100BpsRate:  19.10, per10PctOil:  1.15, per10PtVix:  -2.00, per5PctDxy:  1.90, per100BpsCredit: -3.40, per5PctFxCarry:  2.10),
        .us30y:  BetaVector(per100BpsRate:  16.80, per10PctOil:  1.65, per10PtVix:  -1.60, per5PctDxy:  1.55, per100BpsCredit: -2.85, per5PctFxCarry:  2.10),
        .vix:    BetaVector(per100BpsRate:  11.00, per10PctOil:  5.50, per10PtVix:  50.00, per5PctDxy:  7.00, per100BpsCredit: 22.00, per5PctFxCarry: -21.00)
    ]

    private static func computeImpulse(
        for asset: MacroAssetID,
        basePrice: Double,
        shocks rawShocks: ShockParameters
    ) -> AssetImpulseResult {
        let shocks = rawShocks.sanitized
        let fallbackBase = (asset.fallbackPrice.isFinite && asset.fallbackPrice > 1e-6) ? asset.fallbackPrice : 1.0
        let safeBase = (basePrice.isFinite && basePrice > 1e-6) ? basePrice : fallbackBase
        if shocks.isNeutral {
            return AssetImpulseResult(
                asset: asset,
                baselinePrice: safeBase,
                projectedPrice: safeBase,
                projectedReturnPercent: 0.0,
                projectedAbsoluteChange: 0.0,
                rateContribution: 0.0,
                oilContribution: 0.0,
                vixContribution: 0.0,
                dxyContribution: 0.0,
                creditContribution: 0.0,
                fxCarryContribution: 0.0
            )
        }

        let rateUnit = shocks.rateShockBps / 100.0
        let oilUnit = shocks.oilShockPercent / 10.0
        let vixUnit = shocks.vixShockPoints / 10.0
        let dxyUnit = shocks.dxyShockPercent / 5.0
        let creditUnit = shocks.creditShockBps / 100.0
        let fxCarryUnit = shocks.fxCarryShockPercent / 5.0

        if asset == .us10y {
            // Direct additive yield shock (in percentage points) + inflation, flight-to-safety, dollar, credit & carry pass-through
            let directYieldDelta = shocks.rateShockBps / 100.0
            let oilPassThrough = oilUnit * 0.07
            let vixFlightToSafety = vixUnit * -0.10
            let dxySpillover = dxyUnit * 0.10
            let creditFlightToSafety = creditUnit * -0.18
            let carrySpillover = fxCarryUnit * 0.12
            let totalYieldDelta = directYieldDelta
                + oilPassThrough
                + vixFlightToSafety
                + dxySpillover
                + creditFlightToSafety
                + carrySpillover
            let projectedYield = StressMath.clamp(safeBase + totalYieldDelta, min: 0.50, max: 12.0)
            let realizedDelta = StressMath.finite(projectedYield - safeBase)
            let returnPct = StressMath.finite((realizedDelta / safeBase) * 100.0)
            return AssetImpulseResult(
                asset: asset,
                baselinePrice: safeBase,
                projectedPrice: projectedYield,
                projectedReturnPercent: returnPct,
                projectedAbsoluteChange: realizedDelta,
                rateContribution: StressMath.finite((directYieldDelta / safeBase) * 100.0),
                oilContribution: StressMath.finite((oilPassThrough / safeBase) * 100.0),
                vixContribution: StressMath.finite((vixFlightToSafety / safeBase) * 100.0),
                dxyContribution: StressMath.finite((dxySpillover / safeBase) * 100.0),
                creditContribution: StressMath.finite((creditFlightToSafety / safeBase) * 100.0),
                fxCarryContribution: StressMath.finite((carrySpillover / safeBase) * 100.0)
            )
        } else if asset == .us3m {
            // Front-end 3M T-bill tracks ~55% of parallel rate repricing plus inflation/safe-haven/credit pass-through
            let directBillDelta = (shocks.rateShockBps / 100.0) * 0.55
            let oilPassThrough = oilUnit * 0.03
            let vixFlightToSafety = vixUnit * -0.06
            let dxySpillover = dxyUnit * 0.06
            let creditEasingPricing = creditUnit * -0.10
            let carrySpillover = fxCarryUnit * 0.06
            let totalBillDelta = directBillDelta
                + oilPassThrough
                + vixFlightToSafety
                + dxySpillover
                + creditEasingPricing
                + carrySpillover
            let projectedBill = StressMath.clamp(safeBase + totalBillDelta, min: 0.10, max: 10.0)
            let realizedDelta = StressMath.finite(projectedBill - safeBase)
            let returnPct = StressMath.finite((realizedDelta / safeBase) * 100.0)
            return AssetImpulseResult(
                asset: asset,
                baselinePrice: safeBase,
                projectedPrice: projectedBill,
                projectedReturnPercent: returnPct,
                projectedAbsoluteChange: realizedDelta,
                rateContribution: StressMath.finite((directBillDelta / safeBase) * 100.0),
                oilContribution: StressMath.finite((oilPassThrough / safeBase) * 100.0),
                vixContribution: StressMath.finite((vixFlightToSafety / safeBase) * 100.0),
                dxyContribution: StressMath.finite((dxySpillover / safeBase) * 100.0),
                creditContribution: StressMath.finite((creditEasingPricing / safeBase) * 100.0),
                fxCarryContribution: StressMath.finite((carrySpillover / safeBase) * 100.0)
            )
        } else if asset == .us5y {
            // Belly 5Y Treasury tracks ~90% of parallel rate repricing plus inflation/safe-haven/credit pass-through
            let directYieldDelta = (shocks.rateShockBps / 100.0) * 0.90
            let oilPassThrough = oilUnit * 0.055
            let vixFlightToSafety = vixUnit * -0.095
            let dxySpillover = dxyUnit * 0.09
            let creditFlightToSafety = creditUnit * -0.16
            let carrySpillover = fxCarryUnit * 0.10
            let totalYieldDelta = directYieldDelta
                + oilPassThrough
                + vixFlightToSafety
                + dxySpillover
                + creditFlightToSafety
                + carrySpillover
            let projectedYield = StressMath.clamp(safeBase + totalYieldDelta, min: 0.25, max: 11.5)
            let realizedDelta = StressMath.finite(projectedYield - safeBase)
            let returnPct = StressMath.finite((realizedDelta / safeBase) * 100.0)
            return AssetImpulseResult(
                asset: asset,
                baselinePrice: safeBase,
                projectedPrice: projectedYield,
                projectedReturnPercent: returnPct,
                projectedAbsoluteChange: realizedDelta,
                rateContribution: StressMath.finite((directYieldDelta / safeBase) * 100.0),
                oilContribution: StressMath.finite((oilPassThrough / safeBase) * 100.0),
                vixContribution: StressMath.finite((vixFlightToSafety / safeBase) * 100.0),
                dxyContribution: StressMath.finite((dxySpillover / safeBase) * 100.0),
                creditContribution: StressMath.finite((creditFlightToSafety / safeBase) * 100.0),
                fxCarryContribution: StressMath.finite((carrySpillover / safeBase) * 100.0)
            )
        } else if asset == .us30y {
            // Long-end 30Y Treasury tracks ~88% of parallel rate repricing with heavier inflation/term-premium sensitivity
            let directYieldDelta = (shocks.rateShockBps / 100.0) * 0.88
            let oilPassThrough = oilUnit * 0.085
            let vixFlightToSafety = vixUnit * -0.085
            let dxySpillover = dxyUnit * 0.08
            let creditFlightToSafety = creditUnit * -0.15
            let carrySpillover = fxCarryUnit * 0.11
            let totalYieldDelta = directYieldDelta
                + oilPassThrough
                + vixFlightToSafety
                + dxySpillover
                + creditFlightToSafety
                + carrySpillover
            let projectedYield = StressMath.clamp(safeBase + totalYieldDelta, min: 0.75, max: 12.5)
            let realizedDelta = StressMath.finite(projectedYield - safeBase)
            let returnPct = StressMath.finite((realizedDelta / safeBase) * 100.0)
            return AssetImpulseResult(
                asset: asset,
                baselinePrice: safeBase,
                projectedPrice: projectedYield,
                projectedReturnPercent: returnPct,
                projectedAbsoluteChange: realizedDelta,
                rateContribution: StressMath.finite((directYieldDelta / safeBase) * 100.0),
                oilContribution: StressMath.finite((oilPassThrough / safeBase) * 100.0),
                vixContribution: StressMath.finite((vixFlightToSafety / safeBase) * 100.0),
                dxyContribution: StressMath.finite((dxySpillover / safeBase) * 100.0),
                creditContribution: StressMath.finite((creditFlightToSafety / safeBase) * 100.0),
                fxCarryContribution: StressMath.finite((carrySpillover / safeBase) * 100.0)
            )
        } else if asset == .vix {
            // Direct additive VIX point shock + secondary rate/oil/dollar/credit/carry volatility spillover
            let directVixDelta = shocks.vixShockPoints
            let rateSpillover = rateUnit * 1.8
            let oilSpillover = oilUnit * 0.85
            let dxySpillover = dxyUnit * 1.40
            let creditSpillover = creditUnit * 4.50
            let carrySpillover = fxCarryUnit * -4.20
            let totalVixDelta = directVixDelta
                + rateSpillover
                + oilSpillover
                + dxySpillover
                + creditSpillover
                + carrySpillover
            let projectedVix = StressMath.clamp(safeBase + totalVixDelta, min: 9.0, max: 85.0)
            let realizedDelta = StressMath.finite(projectedVix - safeBase)
            let returnPct = StressMath.finite((realizedDelta / safeBase) * 100.0)
            return AssetImpulseResult(
                asset: asset,
                baselinePrice: safeBase,
                projectedPrice: projectedVix,
                projectedReturnPercent: returnPct,
                projectedAbsoluteChange: realizedDelta,
                rateContribution: StressMath.finite((rateSpillover / safeBase) * 100.0),
                oilContribution: StressMath.finite((oilSpillover / safeBase) * 100.0),
                vixContribution: StressMath.finite((directVixDelta / safeBase) * 100.0),
                dxyContribution: StressMath.finite((dxySpillover / safeBase) * 100.0),
                creditContribution: StressMath.finite((creditSpillover / safeBase) * 100.0),
                fxCarryContribution: StressMath.finite((carrySpillover / safeBase) * 100.0)
            )
        } else {
            let beta = betas[asset] ?? BetaVector(
                per100BpsRate: 0,
                per10PctOil: 0,
                per10PtVix: 0,
                per5PctDxy: 0,
                per100BpsCredit: 0,
                per5PctFxCarry: 0
            )
            let ratePart = StressMath.finite(rateUnit * beta.per100BpsRate)
            let oilPart = StressMath.finite(oilUnit * beta.per10PctOil)
            let vixPart = StressMath.finite(vixUnit * beta.per10PtVix)
            let dxyPart = StressMath.finite(dxyUnit * beta.per5PctDxy)
            let creditPart = StressMath.finite(creditUnit * beta.per100BpsCredit)
            let carryPart = StressMath.finite(fxCarryUnit * beta.per5PctFxCarry)
            let rawReturnPct = ratePart + oilPart + vixPart + dxyPart + creditPart + carryPart
            // Smooth convexity damping prevents implausible <-65% or >+90% artifacts under extreme 6-factor shocks
            let dampedReturnPct = dampReturnPercent(rawReturnPct)
            let minProjected = safeBase * 0.15
            let rawProjectedPrice = safeBase * (1.0 + dampedReturnPct / 100.0)
            let projectedPrice: Double
            if rawProjectedPrice.isFinite {
                projectedPrice = max(rawProjectedPrice, minProjected.isFinite ? minProjected : safeBase)
            } else {
                projectedPrice = safeBase
            }
            let absChange = StressMath.finite(projectedPrice - safeBase)
            let actualReturnPct = StressMath.finite((absChange / safeBase) * 100.0, fallback: dampedReturnPct)

            return AssetImpulseResult(
                asset: asset,
                baselinePrice: safeBase,
                projectedPrice: projectedPrice,
                projectedReturnPercent: actualReturnPct,
                projectedAbsoluteChange: absChange,
                rateContribution: ratePart,
                oilContribution: oilPart,
                vixContribution: vixPart,
                dxyContribution: dxyPart,
                creditContribution: creditPart,
                fxCarryContribution: carryPart
            )
        }
    }

    public static func simulate(
        snapshot: MarketSnapshot,
        shocks: ShockParameters,
        now: Date = Date()
    ) -> StressSimulationResult {
        let cleanShocks = shocks.sanitized
        let map = snapshot.quoteMap
        var impulses: [AssetImpulseResult] = []
        var stressedQuotes: [AssetQuote] = []

        for asset in MacroAssetID.allCases {
            let baseQuote = map[asset] ?? SnapshotStore.baselineQuote(for: asset, now: now)
            let impulse = computeImpulse(for: asset, basePrice: baseQuote.price, shocks: cleanShocks)
            impulses.append(impulse)

            let safePrevClose = (baseQuote.previousClose.isFinite && baseQuote.previousClose > 0.0)
                ? baseQuote.previousClose
                : impulse.baselinePrice
            let safeBaseChange1D = StressMath.finite(baseQuote.change1D)
            let safeBaseChange1DPct = StressMath.finite(baseQuote.change1DPercent)
            let safeBaseChange30DPct = StressMath.finite(baseQuote.change30DPercent)
            let safeBaseHigh30D = (baseQuote.high30D.isFinite && baseQuote.high30D > 0.0)
                ? baseQuote.high30D
                : impulse.projectedPrice
            let safeBaseLow30D = (baseQuote.low30D.isFinite && baseQuote.low30D > 0.0)
                ? baseQuote.low30D
                : impulse.projectedPrice

            let stressedChange1D = StressMath.finite(safeBaseChange1D + impulse.projectedAbsoluteChange)
            let stressedChange1DPct = StressMath.finite(safeBaseChange1DPct + impulse.projectedReturnPercent)
            let stressedChange30DPct = StressMath.finite(safeBaseChange30DPct + impulse.projectedReturnPercent)
            stressedQuotes.append(AssetQuote(
                asset: asset,
                price: impulse.projectedPrice,
                previousClose: safePrevClose,
                change1D: stressedChange1D,
                change1DPercent: stressedChange1DPct,
                change30DPercent: stressedChange30DPct,
                high30D: max(safeBaseHigh30D, impulse.projectedPrice),
                low30D: min(safeBaseLow30D, impulse.projectedPrice),
                history: baseQuote.history,
                source: baseQuote.source,
                marketTimestamp: now
            ))
        }

        let stressedSnapshot = MarketSnapshot(
            quotes: stressedQuotes,
            updatedAt: now,
            freshness: snapshot.freshness,
            liveCount: snapshot.liveCount,
            totalCount: stressedQuotes.count
        )
        let projectedRegime = RegimeEngine.evaluate(snapshot: stressedSnapshot, now: now)

        let nonZeroSorted = impulses.sorted { lhs, rhs in
            let lhsVal = lhs.projectedReturnPercent.isFinite ? lhs.projectedReturnPercent : 0.0
            let rhsVal = rhs.projectedReturnPercent.isFinite ? rhs.projectedReturnPercent : 0.0
            return lhsVal < rhsVal
        }
        let hardestHit = cleanShocks.isNeutral ? nil : nonZeroSorted.first
        let topBeneficiary = cleanShocks.isNeutral ? nil : nonZeroSorted.last

        return StressSimulationResult(
            shocks: cleanShocks,
            impulses: impulses,
            projectedRegime: projectedRegime,
            hardestHit: hardestHit,
            topBeneficiary: topBeneficiary
        )
    }

    /// Returns the asset's modeled response to 4 canonical standardized single-factor shocks
    /// (`+50bp US10Y`, `+10% WTI Oil`, `+5 pts VIX`, `+2% DXY`), sorted by sensitivity magnitude.
    public static func singleFactorSensitivity(for asset: MacroAssetID) -> [MacroFactorSensitivity] {
        let specs: [(id: String, en: String, zh: String, badge: String, shocks: ShockParameters)] = [
            (
                id: "rate_50bp",
                en: "US 10Y Yield",
                zh: "美债10年利率",
                badge: "+50bp",
                shocks: ShockParameters(rateShockBps: 50, oilShockPercent: 0, vixShockPoints: 0, dxyShockPercent: 0)
            ),
            (
                id: "oil_10pct",
                en: "WTI Crude Oil",
                zh: "WTI 原油",
                badge: "+10%",
                shocks: ShockParameters(rateShockBps: 0, oilShockPercent: 10, vixShockPoints: 0, dxyShockPercent: 0)
            ),
            (
                id: "vix_5pts",
                en: "Volatility (VIX)",
                zh: "恐慌指数 VIX",
                badge: "+5 pts",
                shocks: ShockParameters(rateShockBps: 0, oilShockPercent: 0, vixShockPoints: 5, dxyShockPercent: 0)
            ),
            (
                id: "dxy_2pct",
                en: "US Dollar (DXY)",
                zh: "美元指数 DXY",
                badge: "+2%",
                shocks: ShockParameters(rateShockBps: 0, oilShockPercent: 0, vixShockPoints: 0, dxyShockPercent: 2.0)
            )
        ]

        let indexed = specs.enumerated().map { idx, spec -> (Int, MacroFactorSensitivity) in
            let impulse = computeImpulse(for: asset, basePrice: asset.fallbackPrice, shocks: spec.shocks)
            let item = MacroFactorSensitivity(
                id: spec.id,
                factorEN: spec.en,
                factorZH: spec.zh,
                shockBadge: spec.badge,
                estimatedMovePercent: impulse.projectedReturnPercent,
                shockParams: spec.shocks
            )
            return (idx, item)
        }

        return indexed.sorted { lhs, rhs in
            let rawL = abs(lhs.1.estimatedMovePercent)
            let rawR = abs(rhs.1.estimatedMovePercent)
            let magL = rawL.isFinite ? rawL : 0.0
            let magR = rawR.isFinite ? rawR : 0.0
            if abs(magL - magR) > 1e-6 {
                return magL > magR
            }
            return lhs.0 < rhs.0
        }.map(\.1)
    }

    // MARK: - v1.04 Historical Analog Cosine Matcher, Causal Transmission Chain & Portfolio Tilt Solutions

    private struct AnalogTemplate: Sendable {
        let id: String
        let yearLabel: String
        let titleEN: String
        let titleZH: String
        let regime: MacroRegime
        let lessonEN: String
        let lessonZH: String
        let keyWinners: [MacroAssetID]
        let keyLosers: [MacroAssetID]
        let referenceShocks: ShockParameters
    }

    private static let canonicalAnalogs: [AnalogTemplate] = [
        AnalogTemplate(
            id: "analog_2008_gfc",
            yearLabel: "2008",
            titleEN: "2008 GFC Liquidity Shock",
            titleZH: "2008 全球金融流动性危机",
            regime: .panicFlush,
            lessonEN: "Systemic credit freezing triggers violent USD funding squeezes and sovereign Treasury rallies while HY credit and small caps liquidate.",
            lessonZH: "系统性信用冻结引发美元融资挤兑与长端美债大涨，高收益信用债、小盘股与周期商品同步深度去杠杆。",
            keyWinners: [.tlt, .dxy, .gold],
            keyLosers: [.hyg, .rut, .wti],
            referenceShocks: ShockParameters(
                rateShockBps: -110,
                oilShockPercent: -40,
                vixShockPoints: 35,
                dxyShockPercent: 8.5,
                creditShockBps: 240,
                fxCarryShockPercent: -7.5
            )
        ),
        AnalogTemplate(
            id: "analog_2013_taper",
            yearLabel: "2013",
            titleEN: "2013 Taper Tantrum",
            titleZH: "2013 缩表恐慌重定价",
            regime: .reflation,
            lessonEN: "Abrupt central-bank balance-sheet repricing drives real yields and DXY sharply higher, punishing long duration and precious metals.",
            lessonZH: "央行退出宽松预期引发实际利率与美元同步抬升，长久期美债、黄金与白银首当其冲承压。",
            keyWinners: [.dxy, .usdjpy, .usdcny],
            keyLosers: [.tlt, .silver, .gold],
            referenceShocks: ShockParameters(
                rateShockBps: 105,
                oilShockPercent: 4,
                vixShockPoints: 6,
                dxyShockPercent: 3.5,
                creditShockBps: 45,
                fxCarryShockPercent: 3.5
            )
        ),
        AnalogTemplate(
            id: "analog_2020_covid",
            yearLabel: "2020",
            titleEN: "2020 COVID Liquidity Freeze",
            titleZH: "2020 疫情流动性冻结",
            regime: .panicFlush,
            lessonEN: "Global dash-for-cash collapses oil and risk beta simultaneously; sovereign duration and USD cash provide the sharpest shock absorption.",
            lessonZH: "全球现金挤兑令原油与风险资产同步急挫，主权长债、通胀保护债与美元现金构成最强避险缓冲。",
            keyWinners: [.tlt, .tip, .dxy],
            keyLosers: [.wti, .btc, .rut],
            referenceShocks: ShockParameters(
                rateShockBps: -90,
                oilShockPercent: -38,
                vixShockPoints: 32,
                dxyShockPercent: 5.0,
                creditShockBps: 195,
                fxCarryShockPercent: -3.5
            )
        ),
        AnalogTemplate(
            id: "analog_2022_inflation",
            yearLabel: "2022",
            titleEN: "2022 Inflation Tightening",
            titleZH: "2022 激进加息通胀冲击",
            regime: .panicFlush,
            lessonEN: "Simultaneous rate hikes and energy spikes break the classic 60/40 bond hedge; energy commodities and USD dominate while duration and crypto slide.",
            lessonZH: "激进加息与能源通胀冲击打破传统股债跷跷板，原油、天然气与美元领涨，长债与高久期成长股双杀。",
            keyWinners: [.wti, .natgas, .dxy],
            keyLosers: [.tlt, .eth, .btc],
            referenceShocks: ShockParameters(
                rateShockBps: 135,
                oilShockPercent: 35,
                vixShockPoints: 12,
                dxyShockPercent: 8.0,
                creditShockBps: 95,
                fxCarryShockPercent: 6.5
            )
        ),
        AnalogTemplate(
            id: "analog_2023_banks",
            yearLabel: "2023",
            titleEN: "2023 Regional Bank Credit Crunch",
            titleZH: "2023 区域银行信用紧缩",
            regime: .stagflation,
            lessonEN: "Funding-stress credit widening sparks rapid front-end easing repricing: Treasuries and gold surge while small caps and HY credit lag.",
            lessonZH: "银行体系信用利差走阔倒逼市场押注降息，美债与黄金迅速走强，高收益信用债与罗素小盘股显著承压。",
            keyWinners: [.tlt, .gold, .tip],
            keyLosers: [.rut, .hyg, .wti],
            referenceShocks: ShockParameters(
                rateShockBps: -65,
                oilShockPercent: -10,
                vixShockPoints: 13,
                dxyShockPercent: -1.5,
                creditShockBps: 165,
                fxCarryShockPercent: -3.0
            )
        ),
        AnalogTemplate(
            id: "analog_2024_yen_carry",
            yearLabel: "2024",
            titleEN: "2024 Yen Carry Unwind",
            titleZH: "2024 日元套息平仓风暴",
            regime: .panicFlush,
            lessonEN: "Violent JPY appreciation forces crowded funding-trade liquidation across Nikkei, semiconductors, and crypto while Treasuries and gold catch bids.",
            lessonZH: "日元急剧升值触发全球套息资金去杠杆，日经、半导体与加密资产剧烈回调，长债与黄金发挥避险对冲。",
            keyWinners: [.tlt, .gold, .eurusd],
            keyLosers: [.nikkei, .usdjpy, .sox],
            referenceShocks: ShockParameters(
                rateShockBps: -25,
                oilShockPercent: -8,
                vixShockPoints: 22,
                dxyShockPercent: -4.5,
                creditShockBps: 65,
                fxCarryShockPercent: -8.5
            )
        )
    ]

    private static func normalizedShockVector(_ shocks: ShockParameters, includePro: Bool) -> [Double] {
        let core = [
            shocks.rateShockBps / 100.0,
            shocks.oilShockPercent / 30.0,
            shocks.vixShockPoints / 20.0,
            shocks.dxyShockPercent / 5.0
        ]
        guard includePro else { return core }
        return core + [
            shocks.creditShockBps / 150.0,
            shocks.fxCarryShockPercent / 6.0
        ]
    }

    /// Matches the active 6-factor shock vector against 6 canonical historical macro episodes using
    /// normalized cosine similarity with smooth magnitude alignment. Returns top 3 informative baseline
    /// episodes when `shocks.isNeutral`, or all 6 sorted descending by `matchPercent` when active.
    public static func matchHistoricalAnalogs(for shocks: ShockParameters) -> [HistoricalAnalogMatch] {
        let cleanShocks = shocks.sanitized
        if cleanShocks.isNeutral {
            let baselineOrder: [(String, Int)] = [
                ("analog_2022_inflation", 62),
                ("analog_2024_yen_carry", 54),
                ("analog_2023_banks", 46)
            ]
            return baselineOrder.compactMap { id, baselinePct in
                guard let template = canonicalAnalogs.first(where: { $0.id == id }) else {
                    return nil
                }
                return HistoricalAnalogMatch(
                    id: template.id,
                    yearLabel: template.yearLabel,
                    titleEN: template.titleEN,
                    titleZH: template.titleZH,
                    matchPercent: baselinePct,
                    regime: template.regime,
                    lessonEN: template.lessonEN,
                    lessonZH: template.lessonZH,
                    keyWinners: template.keyWinners,
                    keyLosers: template.keyLosers,
                    referenceShocks: template.referenceShocks
                )
            }
        }

        let includePro = cleanShocks.hasProShocks
        let inputVec = normalizedShockVector(cleanShocks, includePro: includePro)
        let rawInputNorm = sqrt(inputVec.reduce(0.0) { $0 + ($1 * $1) })
        let inputNorm = rawInputNorm.isFinite ? rawInputNorm : 0.0

        let scored: [(Int, HistoricalAnalogMatch)] = canonicalAnalogs.enumerated().map { idx, template in
            let refVec = normalizedShockVector(template.referenceShocks, includePro: includePro)
            let rawRefNorm = sqrt(refVec.reduce(0.0) { $0 + ($1 * $1) })
            let refNorm = rawRefNorm.isFinite ? rawRefNorm : 0.0

            let dot = zip(inputVec, refVec).reduce(0.0) { $0 + ($1.0 * $1.1) }
            let cosine: Double
            if inputNorm.isFinite && inputNorm > 1e-9 && refNorm.isFinite && refNorm > 1e-9 && dot.isFinite {
                let denom = inputNorm * refNorm
                if denom.isFinite && denom > 1e-12 {
                    let rawCosine = dot / denom
                    cosine = rawCosine.isFinite ? StressMath.clamp(rawCosine, min: -1.0, max: 1.0) : 0.0
                } else {
                    cosine = 0.0
                }
            } else {
                cosine = 0.0
            }

            let pctDouble: Double
            if !cosine.isFinite {
                pctDouble = 0.0
            } else if cosine <= 0.0 {
                pctDouble = max(0.0, (cosine + 1.0) * 15.0)
            } else {
                let rawMagSim = 1.0 / (1.0 + abs(inputNorm - refNorm) / max(refNorm, 0.5))
                let magSim = rawMagSim.isFinite ? rawMagSim : 0.0
                let combined = 0.86 * cosine + 0.14 * cosine * magSim
                let ceiling = includePro ? 99.0 : 97.0
                pctDouble = 15.0 + (ceiling - 15.0) * combined
            }

            let safeMatchPercent = pctDouble.isFinite
                ? MacroFormatting.safeInt(pctDouble, min: 0, max: 99, fallback: 0)
                : 0

            let match = HistoricalAnalogMatch(
                id: template.id,
                yearLabel: template.yearLabel,
                titleEN: template.titleEN,
                titleZH: template.titleZH,
                matchPercent: safeMatchPercent,
                regime: template.regime,
                lessonEN: template.lessonEN,
                lessonZH: template.lessonZH,
                keyWinners: template.keyWinners,
                keyLosers: template.keyLosers,
                referenceShocks: template.referenceShocks
            )
            return (idx, match)
        }

        return scored.sorted { lhs, rhs in
            if lhs.1.matchPercent != rhs.1.matchPercent {
                return lhs.1.matchPercent > rhs.1.matchPercent
            }
            return lhs.0 < rhs.0
        }.map(\.1)
    }

    private enum DominantShockFactor: Sendable {
        case rate
        case oil
        case vix
        case dxy
        case credit
        case fxCarry
    }

    private static func uniqueAssets(_ assets: [MacroAssetID], limit: Int = 4) -> [MacroAssetID] {
        var seen: Set<MacroAssetID> = []
        var result: [MacroAssetID] = []
        for asset in assets where seen.insert(asset).inserted {
            result.append(asset)
            if result.count >= limit { break }
        }
        return result
    }

    /// Builds a crisp 3-stage interactive causal transmission chain (`0: Trigger → 1: Channel → 2: Asset Impact`)
    /// tailored to whichever of the 6 shock variables currently dominates, or the live macro regime when neutral.
    public static func causalTransmissionChain(
        for rawShocks: ShockParameters,
        simulation: StressSimulationResult
    ) -> [TransmissionNode] {
        let shocks = rawShocks.sanitized
        if shocks.isNeutral {
            switch simulation.projectedRegime.regime {
            case .expansion:
                return [
                    TransmissionNode(
                        id: "neutral_exp_0",
                        stageIndex: 0,
                        titleEN: "Accommodative Yield & USD Base",
                        titleZH: "温和利率与宽松美元底座",
                        detailEN: "Contained US10Y yields and benign dollar funding reduce global discount-rate pressure across risk markets.",
                        detailZH: "美债长端利率受控叠加美元流动性充裕，降低全球风险资产贴现率约束。",
                        linkedAssets: [.us10y, .dxy, .us3m]
                    ),
                    TransmissionNode(
                        id: "neutral_exp_1",
                        stageIndex: 1,
                        titleEN: "Broadening Risk-Budget Expansion",
                        titleZH: "跨资产风险预算扩散",
                        detailEN: "Low implied volatility and tight credit spreads encourage institutional leverage into cyclical equities and growth.",
                        detailZH: "低波动率与收窄的信用利差推动机构扩表，资金向周期小盘与成长科技扩散。",
                        linkedAssets: [.vix, .hyg, .lqd]
                    ),
                    TransmissionNode(
                        id: "neutral_exp_2",
                        stageIndex: 2,
                        titleEN: "Growth, Semis & Crypto Leadership",
                        titleZH: "科技半导体与加密资产领跑",
                        detailEN: "Long-duration AI leaders, small-cap breadth, and liquid digital assets capture the strongest upside elasticity.",
                        detailZH: "纳指科技、费城半导体、罗素小盘与比特币在流动性扩张期展现最强上行弹性。",
                        linkedAssets: [.ndx, .sox, .rut, .btc]
                    )
                ]
            case .reflation:
                return [
                    TransmissionNode(
                        id: "neutral_ref_0",
                        stageIndex: 0,
                        titleEN: "Resilient Growth Lifting Real Yields",
                        titleZH: "增长韧性推升实际利率",
                        detailEN: "Firm nominal activity and commodity demand hold US10Y yields and energy inputs elevated above neutral.",
                        detailZH: "强劲名义增长与实物需求支撑美债收益率与商品价格维持高位。",
                        linkedAssets: [.us10y, .wti, .copper]
                    ),
                    TransmissionNode(
                        id: "neutral_ref_1",
                        stageIndex: 1,
                        titleEN: "Rate Differentials & Cyclical Rotation",
                        titleZH: "利差扩张与周期风格切换",
                        detailEN: "Wider US yield spreads support DXY and USD/JPY carry while testing long-duration Treasury multiples.",
                        detailZH: "美债利差走阔支撑美元与套息交易，同时压缩长久期国债估值空间。",
                        linkedAssets: [.dxy, .usdjpy, .tlt, .tip]
                    ),
                    TransmissionNode(
                        id: "neutral_ref_2",
                        stageIndex: 2,
                        titleEN: "Real-Economy & Exporter Outperformance",
                        titleZH: "实物资产与盈利主线占优",
                        detailEN: "Cyclical equities, exporters, and energy/industrial metals outpace long-duration sovereign bonds.",
                        detailZH: "周期股、日股出口龙头与能源工业金属相对跑赢长久期无息资产。",
                        linkedAssets: [.spx, .nikkei, .copper, .silver]
                    )
                ]
            case .stagflation:
                return [
                    TransmissionNode(
                        id: "neutral_stag_0",
                        stageIndex: 0,
                        titleEN: "Sticky Real-Asset & Cost Pressure",
                        titleZH: "实物通胀与成本粘性施压",
                        detailEN: "Elevated energy or inflation breakevens tax corporate margins even as growth momentum cools.",
                        detailZH: "能源价格与通胀预期保持粘性，在经济放缓阶段持续挤压企业盈利空间。",
                        linkedAssets: [.wti, .natgas, .tip]
                    ),
                    TransmissionNode(
                        id: "neutral_stag_1",
                        stageIndex: 1,
                        titleEN: "Policy Dilemma & Margin Compression",
                        titleZH: "政策两难与风险溢价抬升",
                        detailEN: "Central banks face constrained easing room, widening credit spreads and weighing on cyclical small caps.",
                        detailZH: "央行宽松空间受制于通胀粘性，信用利差承压并拖累周期小盘股表现。",
                        linkedAssets: [.us10y, .hyg, .rut, .vix]
                    ),
                    TransmissionNode(
                        id: "neutral_stag_2",
                        stageIndex: 2,
                        titleEN: "Bullion, TIPS & Quality Defense",
                        titleZH: "黄金通胀债与优质防御占优",
                        detailEN: "Gold, TIPS inflation protection, and high-grade balance sheets absorb macro friction best.",
                        detailZH: "黄金、抗通胀美债 TIP 与高评级资产在滞胀环境中提供关键防御缓冲。",
                        linkedAssets: [.gold, .tip, .tlt, .lqd]
                    )
                ]
            case .panicFlush:
                return [
                    TransmissionNode(
                        id: "neutral_pan_0",
                        stageIndex: 0,
                        titleEN: "Elevated Yields & Funding Tightness",
                        titleZH: "高利率与美元融资趋紧",
                        detailEN: "High US10Y yields, firm DXY, and elevated VIX combine to restrict marginal global liquidity.",
                        detailZH: "高企的10年美债、强势美元与抬升的 VIX 共振，收紧全球边际美元流动性。",
                        linkedAssets: [.us10y, .dxy, .vix]
                    ),
                    TransmissionNode(
                        id: "neutral_pan_1",
                        stageIndex: 1,
                        titleEN: "Cross-Asset Risk-Budget Deleveraging",
                        titleZH: "跨资产风险预算收缩",
                        detailEN: "Higher volatility and credit-spread pressure compel systematic funds to trim crowded beta and carry exposures.",
                        detailZH: "波动率放大与信用利差走阔迫使系统化资金同步削减高 Beta 与套息敞口。",
                        linkedAssets: [.hyg, .lqd, .usdjpy]
                    ),
                    TransmissionNode(
                        id: "neutral_pan_2",
                        stageIndex: 2,
                        titleEN: "High-Beta Drawdown vs Haven Cushion",
                        titleZH: "高弹性回撤与避险资产分化",
                        detailEN: "High-beta tech, small caps, and crypto absorb heaviest drawdowns while gold, duration, and USD cash cushion portfolios.",
                        detailZH: "高 Beta 科技、小盘股与加密资产承压显著，黄金、国债与美元现金构成主要防线。",
                        linkedAssets: [.gold, .tlt, .ndx, .btc]
                    )
                ]
            }
        }

        let rankings: [(DominantShockFactor, Double)] = [
            (.rate, abs(shocks.rateShockBps) / 100.0),
            (.oil, abs(shocks.oilShockPercent) / 30.0),
            (.vix, abs(shocks.vixShockPoints) / 20.0),
            (.dxy, abs(shocks.dxyShockPercent) / 5.0),
            (.credit, abs(shocks.creditShockBps) / 150.0),
            (.fxCarry, abs(shocks.fxCarryShockPercent) / 6.0)
        ]
        let dominant = rankings.max(by: { $0.1 < $1.1 })?.0 ?? .rate

        let best = simulation.topBeneficiary
        let worst = simulation.hardestHit
        let dynamicImpactAssets: [MacroAssetID] = uniqueAssets(
            [best?.asset, worst?.asset].compactMap { $0 },
            limit: 2
        )
        let dynamicSuffixEN: String
        let dynamicSuffixZH: String
        if let best, let worst {
            let bestPct = MacroFormatting.signedPercent(best.projectedReturnPercent, decimals: 1)
            let worstPct = MacroFormatting.signedPercent(worst.projectedReturnPercent, decimals: 1)
            dynamicSuffixEN = " Modeled lead: \(best.asset.shortTicker) (\(bestPct)) vs largest drag \(worst.asset.shortTicker) (\(worstPct))."
            dynamicSuffixZH = " 模型测算领涨 \(best.asset.shortTicker)（\(bestPct)），承压最大 \(worst.asset.shortTicker)（\(worstPct)）。"
        } else {
            dynamicSuffixEN = ""
            dynamicSuffixZH = ""
        }

        switch dominant {
        case .rate:
            let rising = shocks.rateShockBps >= 0
            let bpsText = String(format: "%+.0f bps", shocks.rateShockBps)
            return [
                TransmissionNode(
                    id: "chain_rate_0",
                    stageIndex: 0,
                    titleEN: rising ? "Yield Curve Repricing (\(bpsText))" : "Duration Relief Rally (\(bpsText))",
                    titleZH: rising ? "美债利率急升重定价（\(bpsText)）" : "利率下行宽松脉冲（\(bpsText)）",
                    detailEN: rising
                        ? "Exogenous US10Y shock (\(bpsText)) pushes the risk-free discount rate abruptly higher across the Treasury curve."
                        : "Falling US10Y yields (\(bpsText)) compress risk-free discount rates and loosen global financial conditions.",
                    detailZH: rising
                        ? "美债10年外生冲击（\(bpsText)）直接抬升全球无风险贴现率，利率曲线整体上移。"
                        : "美债10年利率回落（\(bpsText)）有效降低远期现金流贴现率，释放流动性估值空间。",
                    linkedAssets: [.us10y, .us3m, .tlt, .tip]
                ),
                TransmissionNode(
                    id: "chain_rate_1",
                    stageIndex: 1,
                    titleEN: rising ? "Discount-Rate & USD Spread Squeeze" : "Real-Rate Compression & Multiple Expansion",
                    titleZH: rising ? "贴现率抬升与美元利差抽水" : "实际利率回落与估值修复",
                    detailEN: rising
                        ? "Wider US yield differentials strengthen DXY and USD/JPY while eroding equity P/E multiples and IG bond duration."
                        : "Lower real yields soften the US dollar, easing offshore FX funding pressure and revitalizing long-duration valuations.",
                    detailZH: rising
                        ? "美欧与美日利差拉大推高美元与套息汇率，同时压制科技成长估值与投资级债券久期。"
                        : "实际利率下行令美元走软、离岸融资舒缓，推动长久期资产估值弹性修复。",
                    linkedAssets: [.dxy, .eurusd, .lqd, .usdjpy]
                ),
                TransmissionNode(
                    id: "chain_rate_2",
                    stageIndex: 2,
                    titleEN: rising ? "Long-Duration & Gold Compression" : "Bonds, Gold & Tech Broad Rebound",
                    titleZH: rising ? "长债黄金与成长股承压" : "长债黄金与科技成长共振走强",
                    detailEN: (rising
                        ? "20Y+ Treasuries, non-yielding metals, and high-duration tech/crypto absorb the sharpest rate-driven drawdown."
                        : "Long-duration Treasuries, gold/silver, and Nasdaq/crypto assets capture amplified upside leverage.")
                        + dynamicSuffixEN,
                    detailZH: (rising
                        ? "20年+长债、黄金白银与高久期科技/加密资产承受最显著的利率贴现压力。"
                        : "长端美债、黄金白银以及纳指与比特币同步受益于利率下行带来的估值扩张。")
                        + dynamicSuffixZH,
                    linkedAssets: uniqueAssets(dynamicImpactAssets + [.tlt, .gold, .ndx, .btc])
                )
            ]

        case .oil:
            let spiking = shocks.oilShockPercent >= 0
            let oilText = String(format: "%+.0f%%", shocks.oilShockPercent)
            return [
                TransmissionNode(
                    id: "chain_oil_0",
                    stageIndex: 0,
                    titleEN: spiking ? "Energy Supply Shock (WTI \(oilText))" : "Disinflationary Energy Drop (\(oilText))",
                    titleZH: spiking ? "原油供给冲击（WTI \(oilText)）" : "能源回落去通胀（\(oilText)）",
                    detailEN: spiking
                        ? "Crude oil surging \(oilText) cascades across global fuel, natural gas, and industrial input pricing."
                        : "WTI retreating \(oilText) eases global energy costs and removes headline inflation tail risk.",
                    detailZH: spiking
                        ? "WTI 原油飙升 \(oilText) 迅速传导至天然气与全球工业能源成本端。"
                        : "WTI 原油回落 \(oilText) 显著缓解全球能源成本与通胀尾部压力。",
                    linkedAssets: [.wti, .natgas, .copper]
                ),
                TransmissionNode(
                    id: "chain_oil_1",
                    stageIndex: 1,
                    titleEN: spiking ? "Inflation Breakevens & Margin Tax" : "Real-Income Boost & Policy Flexibility",
                    titleZH: spiking ? "通胀盈亏平衡抬升与利润税" : "居民实际收入改善与政策松绑",
                    detailEN: spiking
                        ? "Higher inflation expectations lift US10Y yields and TIPS breakevens while taxing energy-importing Europe, Japan, and consumers."
                        : "Cooling headline inflation anchors long-end yields lower, granting central banks room to support growth.",
                    detailZH: spiking
                        ? "通胀预期抬升推高美债与抗通胀债需求，同时对欧洲、日本等原油净进口国形成增长税。"
                        : "名义通胀降温压低长端美债压力，为央行货币政策转向与企业毛利率改善创造空间。",
                    linkedAssets: [.tip, .us10y, .eurusd, .nikkei]
                ),
                TransmissionNode(
                    id: "chain_oil_2",
                    stageIndex: 2,
                    titleEN: spiking ? "Real Assets Gain vs Cyclical Margin Drag" : "Equities & Rate-Sensitive Relief",
                    titleZH: spiking ? "能源贵金属占优与下游承压" : "权益估值与消费周期修复",
                    detailEN: (spiking
                        ? "Energy producers, TIPS, and precious metals hedge stagflation friction while semis, airlines/small caps, and importers lag."
                        : "Growth equities, semiconductors, and energy-importing markets rally as cost pressure dissipates.")
                        + dynamicSuffixEN,
                    detailZH: (spiking
                        ? "原油、天然气、黄金与抗通胀债发挥滞胀对冲，而半导体、小盘股及进口型股指承压。"
                        : "科技成长、半导体与制造业股指在去通胀红利下迎来盈利预期与估值双击。")
                        + dynamicSuffixZH,
                    linkedAssets: uniqueAssets(dynamicImpactAssets + [.wti, .natgas, .gold, .sox])
                )
            ]

        case .vix:
            let spiking = shocks.vixShockPoints >= 0
            let vixText = String(format: "%+.0f pts", shocks.vixShockPoints)
            return [
                TransmissionNode(
                    id: "chain_vix_0",
                    stageIndex: 0,
                    titleEN: spiking ? "Implied Volatility Spike (VIX \(vixText))" : "Volatility Compression (VIX \(vixText))",
                    titleZH: spiking ? "隐含波动率骤升（VIX \(vixText)）" : "波动率收敛（VIX \(vixText)）",
                    detailEN: spiking
                        ? "VIX leaping \(vixText) triggers dealer negative-gamma hedging and systematic vol-control de-risking."
                        : "VIX normalizing \(vixText) unlocks systematic risk-parity and volatility-targeting re-leveraging.",
                    detailZH: spiking
                        ? "VIX 急升 \(vixText) 触发期权做市商负 Gamma 对冲与波动率目标基金被动降仓。"
                        : "VIX 回落 \(vixText) 释放系统化风控额度，驱动风险平价与机构资金重新加仓。",
                    linkedAssets: [.vix, .spx, .ndx]
                ),
                TransmissionNode(
                    id: "chain_vix_1",
                    stageIndex: 1,
                    titleEN: spiking ? "Cross-Asset Margin Calls & Haven Bid" : "Credit Healing & Carry Re-Entry",
                    titleZH: spiking ? "跨资产保证金去杠杆与避险回流" : "信用修复与风险溢价回落",
                    detailEN: spiking
                        ? "Portfolio VaR breaches compress credit bids, unwind yen carry funding, and redirect flows into sovereign duration and gold."
                        : "Calmer option skews tighten HY spreads and restore offshore appetite for cyclical growth and digital assets.",
                    detailZH: spiking
                        ? "组合风控阈值触发信用债抛压与日元套息回补，避险资金涌向长端美债与黄金。"
                        : "尾部风险溢价收敛带动高收益债企稳，资金重新配置成长股与高弹性资产。",
                    linkedAssets: [.hyg, .usdjpy, .tlt, .gold]
                ),
                TransmissionNode(
                    id: "chain_vix_2",
                    stageIndex: 2,
                    titleEN: spiking ? "High-Beta Flush vs Treasury/Gold Shield" : "Broad Risk-On Beta Expansion",
                    titleZH: spiking ? "高 Beta 出清与美债黄金护盘" : "风险资产全面弹性扩张",
                    detailEN: (spiking
                        ? "Crypto, semiconductors, and small caps suffer largest beta drawdowns while TLT, TIP, and gold stabilize portfolios."
                        : "Semiconductors, small caps, and crypto outperform as implied tail hedging unwinds.")
                        + dynamicSuffixEN,
                    detailZH: (spiking
                        ? "加密资产、半导体与罗素小盘跌幅居前，长债 TLT、抗通胀债与黄金提供核心下行保护。"
                        : "半导体、罗素2000与加密资产在避险对冲盘平仓推动下领涨全场。")
                        + dynamicSuffixZH,
                    linkedAssets: uniqueAssets(dynamicImpactAssets + [.sox, .btc, .tlt, .gold])
                )
            ]

        case .dxy:
            let stronger = shocks.dxyShockPercent >= 0
            let dxyText = String(format: "%+.1f%%", shocks.dxyShockPercent)
            return [
                TransmissionNode(
                    id: "chain_dxy_0",
                    stageIndex: 0,
                    titleEN: stronger ? "Dollar Funding Squeeze (DXY \(dxyText))" : "Broad Dollar Retracement (\(dxyText))",
                    titleZH: stronger ? "强势美元抽水冲击（DXY \(dxyText)）" : "美元指数走软（\(dxyText)）",
                    detailEN: stronger
                        ? "A \(dxyText) greenback surge tightens offshore Eurodollar liquidity and pressures G10 and Asian FX pairs."
                        : "A \(dxyText) dollar retreat loosens offshore USD debt-service costs and sparks global liquidity relief.",
                    detailZH: stronger
                        ? "美元指数走强 \(dxyText) 收紧离岸美元融资环境，欧元与人民币汇率同步承压。"
                        : "美元回落 \(dxyText) 有效缓解全球离岸美元债务与融资约束，释放跨市场流动性。",
                    linkedAssets: [.dxy, .eurusd, .usdcny, .usdjpy]
                ),
                TransmissionNode(
                    id: "chain_dxy_1",
                    stageIndex: 1,
                    titleEN: stronger ? "Offshore FX & Commodity Headwind" : "Hard-Asset & EM Capital Inflow",
                    titleZH: stronger ? "非美汇率与美元计价商品承压" : "实物资产与离岸股市资金回流",
                    detailEN: stronger
                        ? "USD-denominated metals become costlier abroad while multinational tech and offshore HK/China equities face FX drag."
                        : "Weaker greenback lowers local-currency bullion costs and triggers rapid inflows into offshore tech and commodities.",
                    detailZH: stronger
                        ? "以美元计价的金银铜海外采购成本抬升，离岸中概与跨国科技巨头面临汇兑逆风。"
                        : "弱美元降低非美买家购入大宗商品成本，驱动外资回流港股科技与贵金属板块。",
                    linkedAssets: [.gold, .silver, .copper, .hstech]
                ),
                TransmissionNode(
                    id: "chain_dxy_2",
                    stageIndex: 2,
                    titleEN: stronger ? "Precious Metals, EM & Crypto Drag" : "Gold, Silver, HSTECH & BTC Surge",
                    titleZH: stronger ? "贵金属离岸科技与加密走弱" : "黄金白银恒科与比特币共振走强",
                    detailEN: (stronger
                        ? "Gold, silver, Hang Seng Tech, and Bitcoin face acute dollar-liquidity headwinds while DXY cash dominates."
                        : "Bullion, silver, offshore tech, and Bitcoin post outsized rallies on expanding global dollar liquidity.")
                        + dynamicSuffixEN,
                    detailZH: (stronger
                        ? "黄金、白银、恒生科技与比特币对强美元弹性最负，美元现金成为主要避风港。"
                        : "黄金、白银、恒生科技与比特币在弱美元周期中展现最干净的正向弹性。")
                        + dynamicSuffixZH,
                    linkedAssets: uniqueAssets(dynamicImpactAssets + [.gold, .silver, .hstech, .btc])
                )
            ]

        case .credit:
            let widening = shocks.creditShockBps >= 0
            let hyText = String(format: "%+.0f bps", shocks.creditShockBps)
            return [
                TransmissionNode(
                    id: "chain_credit_0",
                    stageIndex: 0,
                    titleEN: widening ? "HY Credit Spread Blowout (\(hyText))" : "Credit Spread Compression (\(hyText))",
                    titleZH: widening ? "高收益信用利差走阔（\(hyText)）" : "信用利差收窄修复（\(hyText)）",
                    detailEN: widening
                        ? "High-yield corporate spreads widening \(hyText) signal tighter bank lending standards and rising refinancing stress."
                        : "HY credit spreads tightening \(hyText) reflect healthy corporate balance sheets and open primary debt issuance.",
                    detailZH: widening
                        ? "高收益信用利差骤扩 \(hyText) 暴露银行信贷收紧与再融资压力升温。"
                        : "高收益信用利差收窄 \(hyText) 表明企业再融资渠道畅通，信用风险偏好修复。",
                    linkedAssets: [.hyg, .lqd, .vix]
                ),
                TransmissionNode(
                    id: "chain_credit_1",
                    stageIndex: 1,
                    titleEN: widening ? "Refinancing Wall & Flight-to-Quality" : "Balance-Sheet Relief & Cyclical Bid",
                    titleZH: widening ? "再融资壁垒与资金逃向无风险债" : "小盘再融资解压与周期回暖",
                    detailEN: widening
                        ? "Floating-rate leveraged borrowers face immediate funding stress while institutions rotate from corporate risk into sovereign Treasuries."
                        : "Cheaper corporate debt boosts small-cap earnings visibility and pulls capital out of ultra-defensive sovereign hedges.",
                    detailZH: widening
                        ? "高杠杆与浮息企业首当其冲承压，机构从信用债撤离并转向主权美债避险。"
                        : "发债融资成本回落提振小盘股与周期板块盈利预期，避险长债吸引力边际下降。",
                    linkedAssets: [.rut, .tlt, .tip, .us10y]
                ),
                TransmissionNode(
                    id: "chain_credit_2",
                    stageIndex: 2,
                    titleEN: widening ? "Small Caps & HY Lag; Treasuries Rally" : "HY Credit & Russell 2000 Outperform",
                    titleZH: widening ? "小盘与信用债领跌，美债黄金走强" : "高收益债与罗素小盘弹性领跑",
                    detailEN: (widening
                        ? "Russell 2000, HYG, and high-beta crypto take sharpest hits as sovereign TLT and gold capture safety bids."
                        : "Small caps, high-yield credit, and cyclical metals rally strongly as default risk fades.")
                        + dynamicSuffixEN,
                    detailZH: (widening
                        ? "罗素2000、高收益债 HYG 与加密资产承受最大拖累，美债 TLT 与黄金获得避险买盘。"
                        : "罗素2000、HYG 与工业金属在信用违约担忧消退后展现显著修复动能。")
                        + dynamicSuffixZH,
                    linkedAssets: uniqueAssets(dynamicImpactAssets + [.rut, .hyg, .tlt, .gold])
                )
            ]

        case .fxCarry:
            let unwind = shocks.fxCarryShockPercent < 0
            let carryText = String(format: "%+.1f%%", shocks.fxCarryShockPercent)
            return [
                TransmissionNode(
                    id: "chain_carry_0",
                    stageIndex: 0,
                    titleEN: unwind ? "Violent Yen Carry Unwind (\(carryText))" : "Yen Carry Expansion (\(carryText))",
                    titleZH: unwind ? "日元套息平仓风暴（\(carryText)）" : "日元套息资金扩张（\(carryText)）",
                    detailEN: unwind
                        ? "USD/JPY plunging \(carryText) forces rapid short-yen covering as BOJ/Fed rate-spread expectations compress."
                        : "USD/JPY advancing \(carryText) re-opens low-cost yen funding channels across global cross-asset desks.",
                    detailZH: unwind
                        ? "美元/日元急挫 \(carryText) 触发全球空日元套息仓位踩踏回补，美日利差预期迅速收窄。"
                        : "美元/日元走高 \(carryText) 重新打开低息日元融资通道，跨境套息流动性回流全球风险市场。",
                    linkedAssets: [.usdjpy, .nikkei, .usdcny]
                ),
                TransmissionNode(
                    id: "chain_carry_1",
                    stageIndex: 1,
                    titleEN: unwind ? "Crowded Leverage Margin Liquidation" : "Export Earnings & Global Liquidity Lift",
                    titleZH: unwind ? "拥挤杠杆仓位连锁去杠杆" : "日企汇兑利好与风险偏好扩散",
                    detailEN: unwind
                        ? "Rising funding-currency costs trigger mechanical margin calls across yen-funded Japanese exporters, US AI semis, and 24/7 crypto."
                        : "Softer yen lifts Japanese exporter earnings while expanding offshore risk budgets for tech and crypto.",
                    detailZH: unwind
                        ? "融资货币骤然升值引发保证金追缴，资金被迫同步抛售日股出口龙头、美股半导体与加密资产。"
                        : "温和弱日元改善日本出口龙头利润，同时为美股科技与加密资产注入边际套息买盘。",
                    linkedAssets: [.vix, .sox, .ndx, .tlt]
                ),
                TransmissionNode(
                    id: "chain_carry_2",
                    stageIndex: 2,
                    titleEN: unwind ? "Nikkei, Semis & Crypto Flush; Havens Bid" : "Nikkei, Tech & Crypto Carry Tailwind",
                    titleZH: unwind ? "日经半导体加密回调，长债黄金避险" : "日经科技与加密受益套息顺风",
                    detailEN: (unwind
                        ? "Nikkei 225, USD/JPY, semiconductors, and crypto absorb immediate deleveraging while TLT and gold cushion drawdowns."
                        : "Japanese equities, semiconductors, and high-beta digital assets lead as funding volatility recedes.")
                        + dynamicSuffixEN,
                    detailZH: (unwind
                        ? "日经225、美元/日元、费城半导体与加密资产承压最深，长端美债与黄金提供稳健对冲。"
                        : "日经225、科技半导体与加密资产在套息融资扩张期获得显著顺风支撑。")
                        + dynamicSuffixZH,
                    linkedAssets: uniqueAssets(dynamicImpactAssets + [.nikkei, .usdjpy, .sox, .tlt])
                )
            ]
        }
    }

    /// Evaluates 3 distinct institutional educational mix templates — Defensive Shield, Balanced All-Weather,
    /// and Opportunistic Convexity — returning exact projected impact & delta versus the user's current mix
    /// under the active 6-factor simulation (strictly educational, not investment advice).
    public static func portfolioTiltSolutions(
        currentMix: EducationalAssetMix,
        simulation: StressSimulationResult
    ) -> [PortfolioTiltSolution] {
        let currentImpact = simulateEducationalMix(mix: currentMix, simulation: simulation).totalImpactPercent
        let shocks = simulation.shocks
        let isInflationTightening = shocks.rateShockBps >= 40.0 || shocks.oilShockPercent >= 20.0
        let isConstructiveEasing = !shocks.isNeutral && (
            simulation.projectedRegime.regime == .expansion
                || (shocks.rateShockBps <= -35.0 && shocks.vixShockPoints <= 0.0 && shocks.creditShockBps <= 20.0)
        )

        let defensiveMix: EducationalAssetMix
        let defensiveRationaleEN: String
        let defensiveRationaleZH: String
        if isInflationTightening {
            defensiveMix = EducationalAssetMix(
                equitiesTech: 15.0,
                goldCommodities: 40.0,
                treasuriesCash: 45.0,
                digitalAssets: 0.0
            )
            defensiveRationaleEN = "Educational inflation-shield template: shifts away from high-beta tech/crypto toward real-asset commodities and cash-buffered Treasuries."
            defensiveRationaleZH = "教学抗通胀防御模板：降低高弹性科技与加密权重，提高实物商品与低波现金美债缓冲。"
        } else {
            defensiveMix = EducationalAssetMix(
                equitiesTech: 15.0,
                goldCommodities: 30.0,
                treasuriesCash: 55.0,
                digitalAssets: 0.0
            )
            defensiveRationaleEN = "Educational drawdown-cushion template: maximizes sovereign Treasury & gold ballast while minimizing equity/crypto tail beta."
            defensiveRationaleZH = "教学回撤防御模板：强化美债久期与黄金避险压舱石，大幅压降权益与加密尾部波动。"
        }

        let allWeatherMix = EducationalAssetMix(
            equitiesTech: 30.0,
            goldCommodities: 25.0,
            treasuriesCash: 40.0,
            digitalAssets: 5.0
        )
        let allWeatherRationaleEN = "Educational risk-parity balance: spreads sensitivity evenly across growth, real-asset inflation hedge, sovereign duration, and capped liquidity beta."
        let allWeatherRationaleZH = "教学全天候均衡模板：在权益成长、黄金商品、主权美债与小比例数字弹性之间保持风险平衡。"

        let convexityMix: EducationalAssetMix
        let convexityRationaleEN: String
        let convexityRationaleZH: String
        if isConstructiveEasing {
            convexityMix = EducationalAssetMix(
                equitiesTech: 55.0,
                goldCommodities: 15.0,
                treasuriesCash: 10.0,
                digitalAssets: 20.0
            )
            convexityRationaleEN = "Educational upside-elasticity template: tilts toward Nasdaq/semis and digital liquidity proxies when easing tailwinds dominate."
            convexityRationaleZH = "教学顺风弹性模板：在利率宽松与低波动共振期放大科技半导体与高流动性资产弹性。"
        } else {
            convexityMix = EducationalAssetMix(
                equitiesTech: 45.0,
                goldCommodities: 25.0,
                treasuriesCash: 15.0,
                digitalAssets: 15.0
            )
            convexityRationaleEN = "Educational barbell template: pairs core growth & digital convexity with a 40% combined bullion and Treasury stabilizer."
            convexityRationaleZH = "教学杠铃进取模板：以核心成长与加密弹性搭配 40% 黄金和美债稳定器，兼顾回撤与反弹。"
        }

        let specs: [(id: String, styleEN: String, styleZH: String, ratEN: String, ratZH: String, mix: EducationalAssetMix)] = [
            (
                id: "defensive_shield",
                styleEN: "Defensive Shield",
                styleZH: "防御盾牌配置",
                ratEN: defensiveRationaleEN,
                ratZH: defensiveRationaleZH,
                mix: defensiveMix.normalized()
            ),
            (
                id: "balanced_all_weather",
                styleEN: "Balanced All-Weather",
                styleZH: "均衡全天候配置",
                ratEN: allWeatherRationaleEN,
                ratZH: allWeatherRationaleZH,
                mix: allWeatherMix.normalized()
            ),
            (
                id: "opportunistic_convexity",
                styleEN: "Opportunistic Convexity",
                styleZH: "进取弹性配置",
                ratEN: convexityRationaleEN,
                ratZH: convexityRationaleZH,
                mix: convexityMix.normalized()
            )
        ]

        return specs.map { spec in
            let projected = simulateEducationalMix(mix: spec.mix, simulation: simulation).totalImpactPercent
            return PortfolioTiltSolution(
                id: spec.id,
                styleEN: spec.styleEN,
                styleZH: spec.styleZH,
                rationaleEN: spec.ratEN,
                rationaleZH: spec.ratZH,
                suggestedMix: spec.mix,
                projectedImpactPercent: projected,
                improvementVsCurrentPercent: projected - currentImpact
            )
        }
    }

    /// Evaluates a portfolio mix against a caller-specified maximum drawdown risk budget and
    /// computes a normalized educational Auto-Fit allocation by iteratively rotating weight
    /// from risk buckets (`digitalAssets`, `equitiesTech`) into the strongest defensive hedges
    /// (`goldCommodities`, `treasuriesCash`) under `simulation` (strictly educational).
    public static func evaluateRiskBudget(
        maxDrawdownPercent: Double,
        mix: EducationalAssetMix,
        simulation: StressSimulationResult
    ) -> RiskBudgetEvaluation {
        let budget = max(maxDrawdownPercent.isFinite ? abs(maxDrawdownPercent) : 8.0, 0.0)
        let normalizedCurrent = mix.normalized()
        let currentImpact = StressMath.finite(
            simulateEducationalMix(mix: normalizedCurrent, simulation: simulation).totalImpactPercent
        )
        let isBreached = currentImpact < -budget - 1e-6
        let excessLoss = StressMath.finite(max(0.0, (-currentImpact) - budget))
        let rawUtilization = StressMath.finite(max(0.0, -currentImpact) / max(budget, 0.5))
        let utilizationRatio = StressMath.clamp(rawUtilization, min: 0.0, max: 1.5)

        var bestMix = normalizedCurrent
        var bestImpact = currentImpact

        if isBreached {
            let eqRet = StressMath.finite(simulateEducationalMix(
                mix: EducationalAssetMix(equitiesTech: 100.0, goldCommodities: 0.0, treasuriesCash: 0.0, digitalAssets: 0.0),
                simulation: simulation
            ).totalImpactPercent)
            let cmdRet = StressMath.finite(simulateEducationalMix(
                mix: EducationalAssetMix(equitiesTech: 0.0, goldCommodities: 100.0, treasuriesCash: 0.0, digitalAssets: 0.0),
                simulation: simulation
            ).totalImpactPercent)
            let trsRet = StressMath.finite(simulateEducationalMix(
                mix: EducationalAssetMix(equitiesTech: 0.0, goldCommodities: 0.0, treasuriesCash: 100.0, digitalAssets: 0.0),
                simulation: simulation
            ).totalImpactPercent)
            let digRet = StressMath.finite(simulateEducationalMix(
                mix: EducationalAssetMix(equitiesTech: 0.0, goldCommodities: 0.0, treasuriesCash: 0.0, digitalAssets: 100.0),
                simulation: simulation
            ).totalImpactPercent)

            let bestHedgeIsGold = cmdRet >= trsRet
            let bestHedgeRet = bestHedgeIsGold ? cmdRet : trsRet
            let secondHedgeRet = bestHedgeIsGold ? trsRet : cmdRet

            var eq = normalizedCurrent.equitiesTech
            var cmd = normalizedCurrent.goldCommodities
            var trs = normalizedCurrent.treasuriesCash
            var dig = normalizedCurrent.digitalAssets

            func currentCandidateImpact() -> Double {
                let candidate = EducationalAssetMix(
                    equitiesTech: eq,
                    goldCommodities: cmd,
                    treasuriesCash: trs,
                    digitalAssets: dig
                ).normalized()
                return StressMath.finite(
                    simulateEducationalMix(mix: candidate, simulation: simulation).totalImpactPercent
                )
            }

            // Phase A: iteratively step down higher-drag risk buckets into defensive hedges.
            let riskStep = 2.5
            for _ in 0..<80 {
                let impact = currentCandidateImpact()
                if impact >= -budget - 1e-6 {
                    break
                }

                let canTrimDig = dig > 0.01 && bestHedgeRet > digRet + 1e-6
                let canTrimEq = eq > 0.01 && bestHedgeRet > eqRet + 1e-6
                guard canTrimDig || canTrimEq else { break }

                let trimDigitalFirst: Bool
                let sourceRet: Double
                if canTrimDig && canTrimEq {
                    trimDigitalFirst = digRet <= eqRet
                    sourceRet = trimDigitalFirst ? digRet : eqRet
                } else if canTrimDig {
                    trimDigitalFirst = true
                    sourceRet = digRet
                } else {
                    trimDigitalFirst = false
                    sourceRet = eqRet
                }

                let transfer: Double
                if trimDigitalFirst {
                    transfer = min(riskStep, dig)
                    dig = max(0.0, dig - transfer)
                } else {
                    transfer = min(riskStep, eq)
                    eq = max(0.0, eq - transfer)
                }

                let blendSecondHedge = secondHedgeRet >= -budget * 0.5 && secondHedgeRet > sourceRet + 1e-6
                let primaryShare = blendSecondHedge ? transfer * 0.75 : transfer
                let secondaryShare = transfer - primaryShare

                if bestHedgeIsGold {
                    cmd += primaryShare
                    trs += secondaryShare
                } else {
                    trs += primaryShare
                    cmd += secondaryShare
                }
            }

            // Phase B: if still breached, consolidate from weaker defensive bucket into strongest hedge.
            let hedgeStep = 5.0
            for _ in 0..<25 {
                let impact = currentCandidateImpact()
                if impact >= -budget - 1e-6 || bestHedgeRet <= secondHedgeRet + 1e-6 {
                    break
                }
                if bestHedgeIsGold {
                    guard trs > 0.01 else { break }
                    let transfer = min(hedgeStep, trs)
                    trs = max(0.0, trs - transfer)
                    cmd += transfer
                } else {
                    guard cmd > 0.01 else { break }
                    let transfer = min(hedgeStep, cmd)
                    cmd = max(0.0, cmd - transfer)
                    trs += transfer
                }
            }

            let solvedMix = EducationalAssetMix(
                equitiesTech: eq,
                goldCommodities: cmd,
                treasuriesCash: trs,
                digitalAssets: dig
            ).normalized()
            let solvedImpact = StressMath.finite(
                simulateEducationalMix(mix: solvedMix, simulation: simulation).totalImpactPercent
            )

            if solvedImpact >= currentImpact - 1e-9 {
                bestMix = solvedMix
                bestImpact = solvedImpact
            }
        }

        let budgetText = String(format: "%.1f%%", budget)
        let impactText = MacroFormatting.signedPercent(currentImpact, decimals: 1)
        let excessText = String(format: "%.1f%%", excessLoss)
        let autoImpactText = MacroFormatting.signedPercent(bestImpact, decimals: 1)
        let utilPercentText = String(format: "%.0f%%", StressMath.clamp(rawUtilization * 100.0, min: 0.0, max: 150.0))

        let guidanceEN: String
        let guidanceZH: String
        if !isBreached {
            if simulation.shocks.isNeutral {
                guidanceEN = "Neutral baseline: 0.0% modeled drawdown against your -\(budgetText) risk budget. Adjust shock faders to stress-test."
                guidanceZH = "中性基准：当前模型回撤 0.0%，处于 -\(budgetText) 风险预算内。拖动冲击推子即可启动压力测试。"
            } else {
                guidanceEN = "Within budget: simulated \(impactText) stays inside your -\(budgetText) max drawdown cap (\(utilPercentText) utilized). Educational model only."
                guidanceZH = "预算可控：当前模拟冲击 \(impactText) 位于 -\(budgetText) 最大回撤上限内（预算使用率 \(utilPercentText)）。仅供教学参考。"
            }
        } else if bestImpact >= -budget - 1e-4 {
            guidanceEN = "Breached by \(excessText): \(impactText) exceeds -\(budgetText) cap. Auto-Fit rotates risk beta into defensive hedges to reach \(autoImpactText)."
            guidanceZH = "超出风险预算 \(excessText)：当前冲击 \(impactText) 突破 -\(budgetText) 上限。一键适配可将高 Beta 权重转入防御对冲并收敛至 \(autoImpactText)。"
        } else {
            guidanceEN = "Extreme stress exceeds -\(budgetText) cap by \(excessText). Maximum defensive Auto-Fit cushions modeled impact from \(impactText) to \(autoImpactText)."
            guidanceZH = "极端冲击突破 -\(budgetText) 上限 \(excessText)。最大防御一键适配可将模型冲击从 \(impactText) 缓释至 \(autoImpactText)。"
        }

        return RiskBudgetEvaluation(
            maxDrawdownPercent: budget,
            currentImpactPercent: currentImpact,
            isBreached: isBreached,
            excessLossPercent: excessLoss,
            utilizationRatio: utilizationRatio,
            autoFitMix: bestMix,
            autoFitImpactPercent: bestImpact,
            guidanceEN: guidanceEN,
            guidanceZH: guidanceZH
        )
    }

    /// Computes educational directional portfolio sensitivity across 4 macro asset buckets
    /// under the active stress simulation (not investment advice).
    public static func simulateEducationalMix(
        mix: EducationalAssetMix,
        simulation: StressSimulationResult
    ) -> EducationalMixSensitivityResult {
        let normalized = mix.normalized()
        let byAsset = Dictionary(
            simulation.impulses.map { ($0.asset, $0) },
            uniquingKeysWith: { _, latest in latest }
        )

        let spxRet = StressMath.finite(byAsset[.spx]?.projectedReturnPercent ?? 0.0)
        let ndxRet = StressMath.finite(byAsset[.ndx]?.projectedReturnPercent ?? 0.0)
        let soxRet = StressMath.finite(byAsset[.sox]?.projectedReturnPercent ?? 0.0)
        let equitiesProxyRet = StressMath.finite((spxRet * 0.50) + (ndxRet * 0.35) + (soxRet * 0.15))

        let goldRet = StressMath.finite(byAsset[.gold]?.projectedReturnPercent ?? 0.0)
        let wtiRet = StressMath.finite(byAsset[.wti]?.projectedReturnPercent ?? 0.0)
        let commoditiesProxyRet = StressMath.finite((goldRet * 0.70) + (wtiRet * 0.30))

        // Treasuries/Cash proxy: 65% intermediate duration bond (~7.2y modified duration) + 35% cash stability
        let yieldDeltaPctPts = StressMath.finite(byAsset[.us10y]?.projectedAbsoluteChange ?? 0.0)
        let bondPriceProxyRet = dampReturnPercent(-yieldDeltaPctPts * 7.2)
        let treasuriesCashProxyRet = StressMath.finite(bondPriceProxyRet * 0.65)

        let digitalProxyRet = StressMath.finite(byAsset[.btc]?.projectedReturnPercent ?? 0.0)

        let eqContrib = StressMath.finite((normalized.equitiesTech / 100.0) * equitiesProxyRet)
        let cmdContrib = StressMath.finite((normalized.goldCommodities / 100.0) * commoditiesProxyRet)
        let trsContrib = StressMath.finite((normalized.treasuriesCash / 100.0) * treasuriesCashProxyRet)
        let digContrib = StressMath.finite((normalized.digitalAssets / 100.0) * digitalProxyRet)
        let totalImpact = StressMath.finite(eqContrib + cmdContrib + trsContrib + digContrib)

        return EducationalMixSensitivityResult(
            normalizedMix: normalized,
            totalImpactPercent: totalImpact,
            equitiesContribution: eqContrib,
            commoditiesContribution: cmdContrib,
            treasuriesContribution: trsContrib,
            digitalContribution: digContrib
        )
    }

    /// Four canonical institutional educational allocation templates (strictly educational, not investment advice).
    public static let mixTemplates: [EducationalMixTemplate] = [
        EducationalMixTemplate(
            id: "tpl_60_40",
            titleEN: "Classic 60/40",
            titleZH: "经典 60/40",
            mix: EducationalAssetMix(
                equitiesTech: 60.0,
                goldCommodities: 0.0,
                treasuriesCash: 40.0,
                digitalAssets: 0.0
            )
        ),
        EducationalMixTemplate(
            id: "tpl_all_weather",
            titleEN: "All-Weather",
            titleZH: "全天候均衡",
            mix: EducationalAssetMix(
                equitiesTech: 30.0,
                goldCommodities: 25.0,
                treasuriesCash: 35.0,
                digitalAssets: 10.0
            )
        ),
        EducationalMixTemplate(
            id: "tpl_ai_crypto",
            titleEN: "AI & Crypto",
            titleZH: "AI 与加密",
            mix: EducationalAssetMix(
                equitiesTech: 60.0,
                goldCommodities: 5.0,
                treasuriesCash: 5.0,
                digitalAssets: 30.0
            )
        ),
        EducationalMixTemplate(
            id: "tpl_barbell_gold",
            titleEN: "Gold Barbell",
            titleZH: "黄金杠铃",
            mix: EducationalAssetMix(
                equitiesTech: 10.0,
                goldCommodities: 45.0,
                treasuriesCash: 35.0,
                digitalAssets: 10.0
            )
        )
    ]

    /// Computes normalized Herfindahl-Hirschman diversification score (`0...100`) across the 4 buckets:
    /// `100` represents an equal 25/25/25/25 split; `0` represents 100% concentration in a single bucket.
    public static func diversificationScore(mix: EducationalAssetMix) -> Int {
        let normalized = mix.normalized()
        let shares = [
            normalized.equitiesTech / 100.0,
            normalized.goldCommodities / 100.0,
            normalized.treasuriesCash / 100.0,
            normalized.digitalAssets / 100.0
        ]
        guard shares.allSatisfy({ $0.isFinite }) else { return 0 }
        let hhi = shares.reduce(0.0) { acc, weight in
            acc + (weight * weight)
        }
        guard hhi.isFinite else { return 0 }
        let normalizedIndex = (1.0 - hhi) / 0.75
        let clamped = StressMath.clamp(normalizedIndex * 100.0, min: 0.0, max: 100.0)
        return MacroFormatting.safeInt(clamped, min: 0, max: 100, fallback: 0)
    }

    private static func dampReturnPercent(_ rawPercent: Double) -> Double {
        guard rawPercent.isFinite else {
            if rawPercent == .infinity { return 90.0 }
            if rawPercent == -.infinity { return -65.0 }
            return 0.0
        }
        if rawPercent >= 0 {
            return 90.0 * tanh(rawPercent / 90.0)
        } else {
            return 65.0 * tanh(rawPercent / 65.0)
        }
    }

    // MARK: - 8x8 Cross-Asset Empirical Correlation Matrix

    /// Order matches `MacroAssetID.coreEight`: [us10y, dxy, vix, gold, wti, ndx, sox, btc]
    private static let coreCorrelationTable: [[Double]] = [
        //          10Y     DXY     VIX    GOLD     WTI     NDX     SOX     BTC
        /* 10Y  */ [ 1.00,  0.58,  0.22, -0.56,  0.28, -0.52, -0.46, -0.44],
        /* DXY  */ [ 0.58,  1.00,  0.34, -0.64, -0.24, -0.48, -0.45, -0.51],
        /* VIX  */ [ 0.22,  0.34,  1.00,  0.18, -0.26, -0.78, -0.76, -0.58],
        /* GOLD */ [-0.56, -0.64,  0.18,  1.00,  0.26,  0.14,  0.10,  0.28],
        /* WTI  */ [ 0.28, -0.24, -0.26,  0.26,  1.00,  0.12,  0.16,  0.18],
        /* NDX  */ [-0.52, -0.48, -0.78,  0.14,  0.12,  1.00,  0.91,  0.64],
        /* SOX  */ [-0.46, -0.45, -0.76,  0.10,  0.16,  0.91,  1.00,  0.61],
        /* BTC  */ [-0.44, -0.51, -0.58,  0.28,  0.18,  0.64,  0.61,  1.00]
    ]

    public static func correlation(between a: MacroAssetID, and b: MacroAssetID) -> Double {
        let core = MacroAssetID.coreEight
        guard let i = core.firstIndex(of: a), let j = core.firstIndex(of: b) else {
            return a == b ? 1.0 : 0.0
        }
        return coreCorrelationTable[i][j]
    }

    public static func correlationInsight(row: MacroAssetID, col: MacroAssetID) -> CorrelationInsight {
        let r = correlation(between: row, and: col)
        if row == col {
            return CorrelationInsight(
                row: row,
                col: col,
                coefficient: 1.0,
                explanationEN: "Self-correlation identity (r = +1.00). Select any off-diagonal pair to inspect cross-asset transmission dynamics.",
                explanationZH: "资产自相关恒等项（r = +1.00）。点击任意非对角线单元格，即可查看跨资产宏观传导机理。"
            )
        }

        let orderedPair = canonicalKey(row, col)
        if let pair = pairExplanations[orderedPair] {
            return CorrelationInsight(
                row: row,
                col: col,
                coefficient: r,
                explanationEN: pair.en,
                explanationZH: pair.zh
            )
        }

        let directionEN = r >= 0 ? "move together" : "move inversely"
        let directionZH = r >= 0 ? "呈同向联动" : "呈反向跷跷板联动"
        return CorrelationInsight(
            row: row,
            col: col,
            coefficient: r,
            explanationEN: "\(row.shortTicker) and \(col.shortTicker) historically \(directionEN) (r = \(String(format: "%+.2f", r))) across shifting liquidity regimes.",
            explanationZH: "\(row.shortTicker) 与 \(col.shortTicker) 在历史宏观周期中总体\(directionZH)（r = \(String(format: "%+.2f", r))）。"
        )
    }

    // MARK: - Live Rolling 30D Empirical Correlation

    /// Computes live rolling 30D realized Pearson correlation from tail-aligned positive daily log-returns
    /// using `TechnicalIndicators.pearsonCorrelation`. Returns `1.0` when `a == b`, and `0.0` when fewer
    /// than 3 aligned log-returns exist or either series has negligible variance (`< 1e-12`).
    public static func rollingCorrelation30D(
        between a: MacroAssetID,
        and b: MacroAssetID,
        snapshot: MarketSnapshot
    ) -> Double {
        if a == b { return 1.0 }
        let closesA = validPositiveCloses(for: a, in: snapshot)
        let closesB = validPositiveCloses(for: b, in: snapshot)

        let alignedCount = min(min(closesA.count, closesB.count), 31)
        guard alignedCount >= 4 else { return 0.0 }

        let sliceA = Array(closesA.suffix(alignedCount))
        let sliceB = Array(closesB.suffix(alignedCount))

        var returnsA: [Double] = []
        var returnsB: [Double] = []
        returnsA.reserveCapacity(alignedCount - 1)
        returnsB.reserveCapacity(alignedCount - 1)
        for index in 1..<alignedCount {
            let ratioA = sliceA[index] / sliceA[index - 1]
            let ratioB = sliceB[index] / sliceB[index - 1]
            guard ratioA > 0.0, ratioA.isFinite, ratioB > 0.0, ratioB.isFinite else { continue }
            let retA = log(ratioA)
            let retB = log(ratioB)
            if retA.isFinite && retB.isFinite {
                returnsA.append(retA)
                returnsB.append(retB)
            }
        }
        return TechnicalIndicators.pearsonCorrelation(seriesA: returnsA, seriesB: returnsB)
    }

    /// Returns a bilingual `CorrelationInsight` for the live rolling 30D realized correlation
    /// between `row` and `col`, highlighting any regime shift versus the structural 8×8 baseline
    /// when both assets belong to `MacroAssetID.coreEight`.
    public static func rollingCorrelationInsight(
        row: MacroAssetID,
        col: MacroAssetID,
        snapshot: MarketSnapshot
    ) -> CorrelationInsight {
        let r = rollingCorrelation30D(between: row, and: col, snapshot: snapshot)
        if row == col {
            return CorrelationInsight(
                row: row,
                col: col,
                coefficient: 1.0,
                explanationEN: "Live 30D self-correlation identity (r = +1.00). Select any off-diagonal pair to inspect realized log-return co-movement.",
                explanationZH: "实时 30 日自相关恒等项（r = +1.00）。点击任意非对角线单元格，即可查看近 30 日实际对数收益率联动。"
            )
        }

        let rText = String(format: "%+.2f", abs(r) < 0.005 ? 0.0 : r)
        let absR = abs(r)
        let regimeEN: String
        let regimeZH: String
        if absR >= 0.65 {
            regimeEN = r >= 0 ? "strong positive co-movement" : "strong inverse coupling"
            regimeZH = r >= 0 ? "强正相关联动" : "强反向跷跷板联动"
        } else if absR >= 0.30 {
            regimeEN = r >= 0 ? "moderate positive linkage" : "moderate inverse linkage"
            regimeZH = r >= 0 ? "温和正相关" : "温和负相关"
        } else {
            regimeEN = "weak / near-uncorrelated"
            regimeZH = "弱相关/接近中性"
        }

        let core = MacroAssetID.coreEight
        if core.contains(row) && core.contains(col) {
            let baseline = correlation(between: row, and: col)
            let delta = r - baseline
            let baseText = String(format: "%+.2f", baseline)
            let deltaText = String(format: "%+.2f", delta)
            if abs(delta) >= 0.25 {
                return CorrelationInsight(
                    row: row,
                    col: col,
                    coefficient: r,
                    explanationEN: "Live 30D \(row.shortTicker) × \(col.shortTicker) correlation is \(rText) (\(regimeEN)), shifting \(deltaText) versus the structural baseline (\(baseText)).",
                    explanationZH: "\(row.shortTicker) 与 \(col.shortTicker) 近 30 日实际相关性报 \(rText)（\(regimeZH)），较长期结构基准（\(baseText)）偏离 \(deltaText)。"
                )
            }
            return CorrelationInsight(
                row: row,
                col: col,
                coefficient: r,
                explanationEN: "Live 30D \(row.shortTicker) × \(col.shortTicker) correlation is \(rText) (\(regimeEN)), tracking close to the structural baseline (\(baseText)).",
                explanationZH: "\(row.shortTicker) 与 \(col.shortTicker) 近 30 日实际相关性报 \(rText)（\(regimeZH)），与长期结构基准（\(baseText)）基本一致。"
            )
        }

        return CorrelationInsight(
            row: row,
            col: col,
            coefficient: r,
            explanationEN: "Live 30D realized correlation between \(row.shortTicker) and \(col.shortTicker) is \(rText) (\(regimeEN)), measured from aligned daily log-returns.",
            explanationZH: "\(row.shortTicker) 与 \(col.shortTicker) 近 30 日实际相关性为 \(rText)（\(regimeZH)），基于对齐的日度对数收益率测算。"
        )
    }

    private static func validPositiveCloses(
        for asset: MacroAssetID,
        in snapshot: MarketSnapshot
    ) -> [Double] {
        let raw = (snapshot.quote(for: asset)?.history ?? [])
            .map(\.close)
            .filter { $0.isFinite && $0 > 0.0 }
        if raw.count >= 2 {
            return raw
        }
        return asset.fallback30DCloses.filter { $0.isFinite && $0 > 0.0 }
    }

    private static func canonicalKey(_ a: MacroAssetID, _ b: MacroAssetID) -> String {
        let core = MacroAssetID.coreEight
        let ia = core.firstIndex(of: a) ?? 0
        let ib = core.firstIndex(of: b) ?? 0
        if ia <= ib {
            return "\(a.shortTicker)_\(b.shortTicker)"
        } else {
            return "\(b.shortTicker)_\(a.shortTicker)"
        }
    }

    private struct PairCopy: Sendable {
        let en: String
        let zh: String
    }

    private static let pairExplanations: [String: PairCopy] = [
        "US10Y_DXY": PairCopy(
            en: "Higher US real yields widen interest-rate differentials versus Europe and Japan, attracting global capital into the US dollar.",
            zh: "美债收益率抬升拉大美欧、美日利差，吸引全球资本回流美元体系，形成经典“高利率+强美元”共振。"
        ),
        "US10Y_VIX": PairCopy(
            en: "Rapid rate repricing raises equity valuation uncertainty and triggers systematic volatility hedging.",
            zh: "美债利率快速上冲会放大股市贴现率不确定性，推动机构买入期权对冲并抬升 VIX。"
        ),
        "US10Y_GOLD": PairCopy(
            en: "Non-yielding gold faces opportunity-cost headwinds when US 10Y real yields rise, producing a persistent inverse relationship.",
            zh: "黄金不产生票息收益，当10年美债实际利率走高时持有机会成本上升，两者长期呈现明显负相关。"
        ),
        "US10Y_WTI": PairCopy(
            en: "Firm crude oil lifts headline inflation expectations and breakeven rates, nudging long-end Treasury yields higher.",
            zh: "原油走强直接推高通胀预期与盈亏平衡利率，进而带动长端美债收益率上行。"
        ),
        "US10Y_NDX": PairCopy(
            en: "Nasdaq 100 cash flows sit far in the future; higher 10Y discount rates directly compress long-duration tech P/E multiples.",
            zh: "纳斯达克100属于长久期成长资产，10年美债贴现率上行会直接压缩科技龙头远期现金流估值。"
        ),
        "US10Y_SOX": PairCopy(
            en: "Semiconductors combine long-duration AI growth with cyclical capex sensitivity, reacting sharply to Treasury yield spikes.",
            zh: "半导体兼具长久期AI成长与周期资本开支属性，对无风险利率飙升敏感度较高。"
        ),
        "US10Y_BTC": PairCopy(
            en: "Bitcoin trades as a high-beta global liquidity proxy; tighter Treasury funding conditions typically drain speculative flows.",
            zh: "比特币高度反映全球边际流动性，美债收益率飙升收紧金融条件时往往压制加密风险偏好。"
        ),
        "DXY_VIX": PairCopy(
            en: "During risk-off episodes, global deleveraging sparks simultaneous VIX spikes and defensive USD cash demand.",
            zh: "当市场进入恐慌避险阶段，跨资产去杠杆会同步触发 VIX 飙升与美元现金回补需求。"
        ),
        "DXY_GOLD": PairCopy(
            en: "Gold is priced in US dollars globally; a stronger greenback raises local-currency gold costs and caps bullion momentum.",
            zh: "国际黄金以美元计价，美元走强会抬升非美买家购金成本，成为黄金最核心的反向压制因子之一。"
        ),
        "DXY_WTI": PairCopy(
            en: "USD-denominated crude oil typically faces demand friction abroad when the dollar strengthens sharply.",
            zh: "原油以美元计价，美元大幅走强会提高新兴市场能源进口成本，对油价构成温和压制。"
        ),
        "DXY_NDX": PairCopy(
            en: "A surging dollar tightens global financial conditions and creates FX translation headwinds for multinational US mega-cap tech.",
            zh: "强势美元不仅收紧全球流动性，也会对海外营收占比高的美股科技巨头造成汇兑盈利逆风。"
        ),
        "DXY_SOX": PairCopy(
            en: "Global chip supply chains span Asia, Europe, and the US; dollar tightening weighs on cross-border semiconductor demand.",
            zh: "半导体产业链高度全球化，美元走强通常伴随离岸金融条件趋紧并压制科技周期风险偏好。"
        ),
        "DXY_BTC": PairCopy(
            en: "Bitcoin exhibits one of the cleanest inverse links to the US dollar index as offshore liquidity expands and contracts.",
            zh: "比特币与美元指数呈现显著负相关，美元走弱释放全球流动性时加密资产弹性尤为突出。"
        ),
        "VIX_GOLD": PairCopy(
            en: "Acute equity volatility spikes often prompt institutional safe-haven allocation into bullion once initial margin calls clear.",
            zh: "股市波动率急剧抬升时，机构避险配置往往向黄金倾斜，使黄金在危机阶段展现防御缓冲。"
        ),
        "VIX_WTI": PairCopy(
            en: "Rising equity fear usually signals cyclical slowdown concerns, weighing on industrial energy demand expectations.",
            zh: "VIX 飙升通常伴随衰退或信用担忧，市场提前下修工业与出行用油需求预期，令油价承压。"
        ),
        "VIX_NDX": PairCopy(
            en: "Strong mechanical negative correlation: tech selloffs expand implied volatility and dealer gamma hedging amplifies moves.",
            zh: "高度显著的负相关性：纳指回撤直接推升看跌期权隐含波动率，做市商对冲进一步放大反向联动。"
        ),
        "VIX_SOX": PairCopy(
            en: "High-beta chip stocks experience amplified drawdowns when market-wide volatility regimes shift above 20.",
            zh: "当 VIX 升破 20 进入高波动区间时，高 Beta 的半导体板块往往承受更显著的风险出清压力。"
        ),
        "VIX_BTC": PairCopy(
            en: "In cross-asset stress events, 24/7 crypto liquidity often acts as an early pressure valve alongside rising equity volatility.",
            zh: "在跨资产压力阶段，7×24小时交易的比特币常与 VIX 呈反向同步，提前反映机构降杠杆意愿。"
        ),
        "GOLD_WTI": PairCopy(
            en: "Both commodities respond positively to geopolitical supply risk and broader reflationary real-asset allocation.",
            zh: "黄金与原油同属实物资产，在地缘风险升温或再通胀配置周期中常呈现温和正相关。"
        ),
        "GOLD_NDX": PairCopy(
            en: "Low positive baseline correlation: both benefit from falling real rates, though gold hedges tail stress when tech drops.",
            zh: "整体呈低度正相关：两者同享实际利率下行红利，但在市场尾部风险爆发时黄金具备独立对冲属性。"
        ),
        "GOLD_SOX": PairCopy(
            en: "Near-uncorrelated over full cycles, making gold a structural portfolio diversifier against cyclical semiconductor volatility.",
            zh: "全周期相关性接近中性，使黄金能够对高波动半导体周期资产形成有效的组合分散。"
        ),
        "GOLD_BTC": PairCopy(
            en: "Moderate positive linkage during monetary debasement and dollar-weakness regimes, though BTC carries far higher risk beta.",
            zh: "在弱美元与流动性宽松阶段两者均受益于抗贬值叙事，但比特币风险弹性显著高于黄金。"
        ),
        "WTI_NDX": PairCopy(
            en: "Mildly positive during healthy economic expansions, flipping negative if an oil supply spike triggers stagflation.",
            zh: "温和扩张期同涨体现需求景气，但若油价因断供飙升引发滞胀担忧，两者关系将迅速转为负相关。"
        ),
        "WTI_SOX": PairCopy(
            en: "Both track global manufacturing momentum in normal cycles, while extreme energy shocks erode downstream tech margins.",
            zh: "常态下共同反映全球制造业景气度，但极端能源冲击会压缩下游科技与消费需求。"
        ),
        "WTI_BTC": PairCopy(
            en: "Weakly positive cyclical co-movement driven by risk-on global growth sentiment and dollar direction.",
            zh: "受全球风险偏好与美元方向共同影响，总体呈现温和低度正相关。"
        ),
        "NDX_SOX": PairCopy(
            en: "Tightest structural pairing in the terminal (r = +0.91): AI compute leaders anchor both Nasdaq 100 and PHLX Semiconductor.",
            zh: "终端内联动最紧密的资产对（r = +0.91）：AI 算力龙头同时构成纳指100与费城半导体的核心权重。"
        ),
        "NDX_BTC": PairCopy(
            en: "High liquidity-cycle alignment: institutional ETF flows and macro rate expectations increasingly couple BTC with Nasdaq growth beta.",
            zh: "受现货 ETF 机构化与美元流动性周期驱动，比特币与纳指成长股的正相关性持续增强。"
        ),
        "SOX_BTC": PairCopy(
            en: "Both sit at the high-beta frontier of global risk appetite, responding rapidly to liquidity inflections and AI/tech sentiment.",
            zh: "费城半导体与比特币均处于全球风险偏好的高弹性前沿，对流动性拐点反应极为敏捷。"
        )
    ]
}
