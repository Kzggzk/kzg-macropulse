import Foundation

public struct ShockParameters: Codable, Equatable, Hashable, Sendable {
    /// Exogenous US 10Y Treasury yield shock in basis points (-150 ... +150 bps).
    public var rateShockBps: Double
    /// Exogenous WTI crude oil shock in percent (-40 ... +60%).
    public var oilShockPercent: Double
    /// Exogenous VIX implied volatility shock in index points (-10 ... +35 pts).
    public var vixShockPoints: Double
    /// Exogenous US Dollar Index (DXY) shock in percent (-10 ... +10%).
    public var dxyShockPercent: Double

    public static let neutral = ShockParameters(
        rateShockBps: 0,
        oilShockPercent: 0,
        vixShockPoints: 0,
        dxyShockPercent: 0
    )

    public init(
        rateShockBps: Double,
        oilShockPercent: Double,
        vixShockPoints: Double,
        dxyShockPercent: Double = 0
    ) {
        self.rateShockBps = min(max(rateShockBps, -150.0), 150.0)
        self.oilShockPercent = min(max(oilShockPercent, -40.0), 60.0)
        self.vixShockPoints = min(max(vixShockPoints, -10.0), 35.0)
        self.dxyShockPercent = min(max(dxyShockPercent, -10.0), 10.0)
    }

    private enum CodingKeys: String, CodingKey {
        case rateShockBps
        case oilShockPercent
        case vixShockPoints
        case dxyShockPercent
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let rate = try container.decode(Double.self, forKey: .rateShockBps)
        let oil = try container.decode(Double.self, forKey: .oilShockPercent)
        let vix = try container.decode(Double.self, forKey: .vixShockPoints)
        let dxy = try container.decodeIfPresent(Double.self, forKey: .dxyShockPercent) ?? 0.0
        self.init(rateShockBps: rate, oilShockPercent: oil, vixShockPoints: vix, dxyShockPercent: dxy)
    }

    public var isNeutral: Bool {
        abs(rateShockBps) < 0.01
            && abs(oilShockPercent) < 0.01
            && abs(vixShockPoints) < 0.01
            && abs(dxyShockPercent) < 0.01
    }

    public var compactSummary: String {
        var parts: [String] = []
        if abs(rateShockBps) >= 0.5 {
            parts.append(String(format: "%+.0fbp", rateShockBps))
        }
        if abs(oilShockPercent) >= 0.5 {
            parts.append(String(format: "WTI %+.0f%%", oilShockPercent))
        }
        if abs(vixShockPoints) >= 0.5 {
            parts.append(String(format: "VIX %+.0f", vixShockPoints))
        }
        if abs(dxyShockPercent) >= 0.25 {
            parts.append(String(format: "DXY %+.1f%%", dxyShockPercent))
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
        self.equitiesTech = max(0.0, equitiesTech)
        self.goldCommodities = max(0.0, goldCommodities)
        self.treasuriesCash = max(0.0, treasuriesCash)
        self.digitalAssets = max(0.0, digitalAssets)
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
        equitiesTech + goldCommodities + treasuriesCash + digitalAssets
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
        let sum = totalWeight
        guard sum > 1e-6 else {
            return EducationalAssetMix(
                equitiesTech: 25.0,
                goldCommodities: 25.0,
                treasuriesCash: 25.0,
                digitalAssets: 25.0
            )
        }
        let scale = 100.0 / sum
        return EducationalAssetMix(
            equitiesTech: equitiesTech * scale,
            goldCommodities: goldCommodities * scale,
            treasuriesCash: treasuriesCash * scale,
            digitalAssets: digitalAssets * scale
        )
    }

    /// Adjusts a single bucket to `newValue` (0...100) and proportionally re-normalizes
    /// the remaining 3 buckets so total weight always equals exact 100%.
    public func updating(_ bucket: EducationalMixBucket, to newValue: Double) -> EducationalAssetMix {
        let clamped = min(max(newValue, 0.0), 100.0)
        let remainingBudget = max(0.0, 100.0 - clamped)

        var values: [EducationalMixBucket: Double] = [
            .equitiesTech: equitiesTech,
            .goldCommodities: goldCommodities,
            .treasuriesCash: treasuriesCash,
            .digitalAssets: digitalAssets
        ]
        let others = EducationalMixBucket.allCases.filter { $0 != bucket }
        let otherSum = others.reduce(0.0) { $0 + (values[$1] ?? 0.0) }

        values[bucket] = clamped
        if otherSum > 1e-6 {
            for other in others {
                let share = (values[other] ?? 0.0) / otherSum
                values[other] = remainingBudget * share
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

    public var id: MacroAssetID { asset }

    /// For Treasury yields (`US10Y`, `US3M`), represents basis point move; nil for non-rate assets.
    public var projectedYieldBpsChange: Double? {
        guard asset == .us10y || asset == .us3m else { return nil }
        return projectedAbsoluteChange * 100.0
    }
}

public struct StressSimulationResult: Hashable, Sendable {
    public let shocks: ShockParameters
    public let impulses: [AssetImpulseResult]
    public let projectedRegime: RegimeAssessment
    public let hardestHit: AssetImpulseResult?
    public let topBeneficiary: AssetImpulseResult?

    public var impulsesSortedByReturn: [AssetImpulseResult] {
        impulses.sorted { $0.projectedReturnPercent > $1.projectedReturnPercent }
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

    /// Returns a calibrated non-neutral 4-factor macro shock tailored to each benchmark's primary risk driver
    /// for 1-tap Stress Lab launch from Asset Detail.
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
            return ShockParameters(rateShockBps: 55, oilShockPercent: -10, vixShockPoints: 18, dxyShockPercent: 3.5)
        case .copper:
            return ShockParameters(rateShockBps: -35, oilShockPercent: -22, vixShockPoints: 12, dxyShockPercent: 4.0)
        case .usdjpy:
            return ShockParameters(rateShockBps: -25, oilShockPercent: -8, vixShockPoints: 20, dxyShockPercent: -4.5)
        case .eth:
            return ShockParameters(rateShockBps: 60, oilShockPercent: -6, vixShockPoints: 16, dxyShockPercent: 4.5)
        case .tlt:
            return ShockParameters(rateShockBps: 90, oilShockPercent: 12, vixShockPoints: 6, dxyShockPercent: 2.5)
        }
    }

    /// Empirically calibrated sensitivity betas per unit shock:
    /// - rateUnit: per +100 bps US10Y rate shock
    /// - oilUnit:  per +10% WTI crude oil shock
    /// - vixUnit:  per +10 pt VIX shock
    /// - dxyUnit:  per +5% US Dollar Index (DXY) shock
    private struct BetaVector: Sendable {
        let per100BpsRate: Double
        let per10PctOil: Double
        let per10PtVix: Double
        let per5PctDxy: Double
    }

    private static let betas: [MacroAssetID: BetaVector] = [
        // Return-based sensitivities (%) for non-directly-anchored assets
        .dxy:    BetaVector(per100BpsRate:   2.40, per10PctOil:  0.45, per10PtVix:   1.35, per5PctDxy:  5.00),
        .gold:   BetaVector(per100BpsRate:  -4.80, per10PctOil:  1.35, per10PtVix:   2.10, per5PctDxy: -5.80),
        .wti:    BetaVector(per100BpsRate:  -1.20, per10PctOil: 10.00, per10PtVix:  -3.40, per5PctDxy: -2.60),
        .ndx:    BetaVector(per100BpsRate:  -7.80, per10PctOil: -1.40, per10PtVix:  -8.20, per5PctDxy: -3.90),
        .sox:    BetaVector(per100BpsRate:  -9.20, per10PctOil: -1.90, per10PtVix: -10.40, per5PctDxy: -4.40),
        .btc:    BetaVector(per100BpsRate: -11.50, per10PctOil: -1.10, per10PtVix: -12.80, per5PctDxy: -7.50),
        .spx:    BetaVector(per100BpsRate:  -5.20, per10PctOil: -1.20, per10PtVix:  -6.80, per5PctDxy: -3.10),
        .hstech: BetaVector(per100BpsRate:  -8.60, per10PctOil: -1.50, per10PtVix:  -8.90, per5PctDxy: -6.80),
        .hyg:    BetaVector(per100BpsRate:  -3.60, per10PctOil: -0.85, per10PtVix:  -4.60, per5PctDxy: -1.80),
        .copper: BetaVector(per100BpsRate:  -2.40, per10PctOil:  2.10, per10PtVix:  -5.20, per5PctDxy: -4.20),
        .usdjpy: BetaVector(per100BpsRate:   3.80, per10PctOil:  0.55, per10PtVix:  -3.40, per5PctDxy:  4.40),
        .eth:    BetaVector(per100BpsRate: -13.80, per10PctOil: -1.30, per10PtVix: -15.20, per5PctDxy: -8.80),
        .tlt:    BetaVector(per100BpsRate: -15.50, per10PctOil: -1.40, per10PtVix:   3.20, per5PctDxy: -1.90),
        // Direct-level anchors (computed in native yield/index units, included here for completeness)
        .us10y:  BetaVector(per100BpsRate:  20.00, per10PctOil:  1.60, per10PtVix:  -2.40, per5PctDxy:  2.00),
        .us3m:   BetaVector(per100BpsRate:  13.00, per10PctOil:  0.70, per10PtVix:  -1.40, per5PctDxy:  1.40),
        .vix:    BetaVector(per100BpsRate:  11.00, per10PctOil:  5.50, per10PtVix:  50.00, per5PctDxy:  7.00)
    ]

    public static func simulate(
        snapshot: MarketSnapshot,
        shocks: ShockParameters,
        now: Date = Date()
    ) -> StressSimulationResult {
        let rateUnit = shocks.rateShockBps / 100.0
        let oilUnit = shocks.oilShockPercent / 10.0
        let vixUnit = shocks.vixShockPoints / 10.0
        let dxyUnit = shocks.dxyShockPercent / 5.0

        let map = snapshot.quoteMap
        var impulses: [AssetImpulseResult] = []
        var stressedQuotes: [AssetQuote] = []

        for asset in MacroAssetID.allCases {
            let baseQuote = map[asset] ?? SnapshotStore.baselineQuote(for: asset, now: now)
            let basePrice = max(baseQuote.price, 1e-6)

            let impulse: AssetImpulseResult
            if shocks.isNeutral {
                impulse = AssetImpulseResult(
                    asset: asset,
                    baselinePrice: basePrice,
                    projectedPrice: basePrice,
                    projectedReturnPercent: 0.0,
                    projectedAbsoluteChange: 0.0,
                    rateContribution: 0.0,
                    oilContribution: 0.0,
                    vixContribution: 0.0,
                    dxyContribution: 0.0
                )
            } else if asset == .us10y {
                // Direct additive yield shock (in percentage points) + inflation, flight-to-safety & dollar pass-through
                let directYieldDelta = shocks.rateShockBps / 100.0
                let oilPassThrough = oilUnit * 0.07
                let vixFlightToSafety = vixUnit * -0.10
                let dxySpillover = dxyUnit * 0.10
                let totalYieldDelta = directYieldDelta + oilPassThrough + vixFlightToSafety + dxySpillover
                let projectedYield = min(max(basePrice + totalYieldDelta, 0.50), 12.0)
                let realizedDelta = projectedYield - basePrice
                let returnPct = (realizedDelta / basePrice) * 100.0
                impulse = AssetImpulseResult(
                    asset: asset,
                    baselinePrice: basePrice,
                    projectedPrice: projectedYield,
                    projectedReturnPercent: returnPct,
                    projectedAbsoluteChange: realizedDelta,
                    rateContribution: (directYieldDelta / basePrice) * 100.0,
                    oilContribution: (oilPassThrough / basePrice) * 100.0,
                    vixContribution: (vixFlightToSafety / basePrice) * 100.0,
                    dxyContribution: (dxySpillover / basePrice) * 100.0
                )
            } else if asset == .us3m {
                // Front-end 3M T-bill tracks ~55% of parallel rate repricing plus modest inflation/safe-haven pass-through
                let directBillDelta = (shocks.rateShockBps / 100.0) * 0.55
                let oilPassThrough = oilUnit * 0.03
                let vixFlightToSafety = vixUnit * -0.06
                let dxySpillover = dxyUnit * 0.06
                let totalBillDelta = directBillDelta + oilPassThrough + vixFlightToSafety + dxySpillover
                let projectedBill = min(max(basePrice + totalBillDelta, 0.10), 10.0)
                let realizedDelta = projectedBill - basePrice
                let returnPct = (realizedDelta / basePrice) * 100.0
                impulse = AssetImpulseResult(
                    asset: asset,
                    baselinePrice: basePrice,
                    projectedPrice: projectedBill,
                    projectedReturnPercent: returnPct,
                    projectedAbsoluteChange: realizedDelta,
                    rateContribution: (directBillDelta / basePrice) * 100.0,
                    oilContribution: (oilPassThrough / basePrice) * 100.0,
                    vixContribution: (vixFlightToSafety / basePrice) * 100.0,
                    dxyContribution: (dxySpillover / basePrice) * 100.0
                )
            } else if asset == .vix {
                // Direct additive VIX point shock + secondary rate/oil/dollar volatility spillover
                let directVixDelta = shocks.vixShockPoints
                let rateSpillover = rateUnit * 1.8
                let oilSpillover = oilUnit * 0.85
                let dxySpillover = dxyUnit * 1.40
                let projectedVix = min(max(basePrice + directVixDelta + rateSpillover + oilSpillover + dxySpillover, 9.0), 85.0)
                let realizedDelta = projectedVix - basePrice
                let returnPct = (realizedDelta / basePrice) * 100.0
                impulse = AssetImpulseResult(
                    asset: asset,
                    baselinePrice: basePrice,
                    projectedPrice: projectedVix,
                    projectedReturnPercent: returnPct,
                    projectedAbsoluteChange: realizedDelta,
                    rateContribution: (rateSpillover / basePrice) * 100.0,
                    oilContribution: (oilSpillover / basePrice) * 100.0,
                    vixContribution: (directVixDelta / basePrice) * 100.0,
                    dxyContribution: (dxySpillover / basePrice) * 100.0
                )
            } else {
                let beta = betas[asset] ?? BetaVector(per100BpsRate: 0, per10PctOil: 0, per10PtVix: 0, per5PctDxy: 0)
                let ratePart = rateUnit * beta.per100BpsRate
                let oilPart = oilUnit * beta.per10PctOil
                let vixPart = vixUnit * beta.per10PtVix
                let dxyPart = dxyUnit * beta.per5PctDxy
                let rawReturnPct = ratePart + oilPart + vixPart + dxyPart
                // Smooth convexity damping prevents implausible <-65% or >+90% artifacts under extreme 4-factor shocks
                let dampedReturnPct = dampReturnPercent(rawReturnPct)
                let projectedPrice = max(basePrice * (1.0 + dampedReturnPct / 100.0), basePrice * 0.15)
                let actualReturnPct = ((projectedPrice - basePrice) / basePrice) * 100.0

                impulse = AssetImpulseResult(
                    asset: asset,
                    baselinePrice: basePrice,
                    projectedPrice: projectedPrice,
                    projectedReturnPercent: actualReturnPct,
                    projectedAbsoluteChange: projectedPrice - basePrice,
                    rateContribution: ratePart,
                    oilContribution: oilPart,
                    vixContribution: vixPart,
                    dxyContribution: dxyPart
                )
            }

            impulses.append(impulse)

            let stressedChange1D = baseQuote.change1D + impulse.projectedAbsoluteChange
            let stressedChange1DPct = baseQuote.change1DPercent + impulse.projectedReturnPercent
            let stressedChange30DPct = baseQuote.change30DPercent + impulse.projectedReturnPercent
            stressedQuotes.append(AssetQuote(
                asset: asset,
                price: impulse.projectedPrice,
                previousClose: baseQuote.previousClose,
                change1D: stressedChange1D,
                change1DPercent: stressedChange1DPct,
                change30DPercent: stressedChange30DPct,
                high30D: max(baseQuote.high30D, impulse.projectedPrice),
                low30D: min(baseQuote.low30D, impulse.projectedPrice),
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

        let nonZeroSorted = impulses.sorted { $0.projectedReturnPercent < $1.projectedReturnPercent }
        let hardestHit = shocks.isNeutral ? nil : nonZeroSorted.first
        let topBeneficiary = shocks.isNeutral ? nil : nonZeroSorted.last

        return StressSimulationResult(
            shocks: shocks,
            impulses: impulses,
            projectedRegime: projectedRegime,
            hardestHit: hardestHit,
            topBeneficiary: topBeneficiary
        )
    }

    /// Computes educational directional portfolio sensitivity across 4 macro asset buckets
    /// under the active stress simulation (not investment advice).
    public static func simulateEducationalMix(
        mix: EducationalAssetMix,
        simulation: StressSimulationResult
    ) -> EducationalMixSensitivityResult {
        let normalized = mix.normalized()
        let byAsset = Dictionary(uniqueKeysWithValues: simulation.impulses.map { ($0.asset, $0) })

        let spxRet = byAsset[.spx]?.projectedReturnPercent ?? 0.0
        let ndxRet = byAsset[.ndx]?.projectedReturnPercent ?? 0.0
        let soxRet = byAsset[.sox]?.projectedReturnPercent ?? 0.0
        let equitiesProxyRet = (spxRet * 0.50) + (ndxRet * 0.35) + (soxRet * 0.15)

        let goldRet = byAsset[.gold]?.projectedReturnPercent ?? 0.0
        let wtiRet = byAsset[.wti]?.projectedReturnPercent ?? 0.0
        let commoditiesProxyRet = (goldRet * 0.70) + (wtiRet * 0.30)

        // Treasuries/Cash proxy: 65% intermediate duration bond (~7.2y modified duration) + 35% cash stability
        let yieldDeltaPctPts = byAsset[.us10y]?.projectedAbsoluteChange ?? 0.0
        let bondPriceProxyRet = dampReturnPercent(-yieldDeltaPctPts * 7.2)
        let treasuriesCashProxyRet = bondPriceProxyRet * 0.65

        let digitalProxyRet = byAsset[.btc]?.projectedReturnPercent ?? 0.0

        let eqContrib = (normalized.equitiesTech / 100.0) * equitiesProxyRet
        let cmdContrib = (normalized.goldCommodities / 100.0) * commoditiesProxyRet
        let trsContrib = (normalized.treasuriesCash / 100.0) * treasuriesCashProxyRet
        let digContrib = (normalized.digitalAssets / 100.0) * digitalProxyRet

        return EducationalMixSensitivityResult(
            normalizedMix: normalized,
            totalImpactPercent: eqContrib + cmdContrib + trsContrib + digContrib,
            equitiesContribution: eqContrib,
            commoditiesContribution: cmdContrib,
            treasuriesContribution: trsContrib,
            digitalContribution: digContrib
        )
    }

    private static func dampReturnPercent(_ rawPercent: Double) -> Double {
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
