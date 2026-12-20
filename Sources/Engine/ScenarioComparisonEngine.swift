import Foundation

public struct ComparisonScenarioOption: Identifiable, Hashable, Sendable {
    public let id: String
    public let titleEN: String
    public let titleZH: String
    public let shortCode: String
    public let shocks: ShockParameters
    public let isCustom: Bool

    public init(
        id: String,
        titleEN: String,
        titleZH: String,
        shortCode: String,
        shocks: ShockParameters,
        isCustom: Bool = false
    ) {
        self.id = id
        self.titleEN = titleEN
        self.titleZH = titleZH
        self.shortCode = shortCode
        self.shocks = shocks
        self.isCustom = isCustom
    }

    public func title(isChinese: Bool) -> String {
        isChinese ? titleZH : titleEN
    }
}

public struct AssetComparisonDelta: Identifiable, Hashable, Sendable {
    public var id: String { asset.rawValue }
    public let asset: MacroAssetID
    public let impactA: Double
    public let impactB: Double
    public let spreadBMinusA: Double
    public let absDivergence: Double

    public init(
        asset: MacroAssetID,
        impactA: Double,
        impactB: Double,
        spreadBMinusA: Double,
        absDivergence: Double
    ) {
        self.asset = asset
        self.impactA = impactA
        self.impactB = impactB
        self.spreadBMinusA = spreadBMinusA
        self.absDivergence = absDivergence
    }
}

public struct ScenarioComparisonResult: Hashable, Sendable {
    public let scenarioA: ComparisonScenarioOption
    public let scenarioB: ComparisonScenarioOption
    public let simA: StressSimulationResult
    public let simB: StressSimulationResult
    public let mixA: EducationalMixSensitivityResult
    public let mixB: EducationalMixSensitivityResult
    public let portfolioDeltaBMinusA: Double
    public let stressDeltaBMinusA: Int
    public let liquidityDeltaBMinusA: Int
    public let growthDeltaBMinusA: Int
    public let assetDeltas: [AssetComparisonDelta]
    public let largestDivergence: AssetComparisonDelta?
    public let asymmetricHedgeAsset: MacroAssetID?
    public let summaryEN: String
    public let summaryZH: String

    public init(
        scenarioA: ComparisonScenarioOption,
        scenarioB: ComparisonScenarioOption,
        simA: StressSimulationResult,
        simB: StressSimulationResult,
        mixA: EducationalMixSensitivityResult,
        mixB: EducationalMixSensitivityResult,
        portfolioDeltaBMinusA: Double,
        stressDeltaBMinusA: Int,
        liquidityDeltaBMinusA: Int,
        growthDeltaBMinusA: Int,
        assetDeltas: [AssetComparisonDelta],
        largestDivergence: AssetComparisonDelta?,
        asymmetricHedgeAsset: MacroAssetID?,
        summaryEN: String,
        summaryZH: String
    ) {
        self.scenarioA = scenarioA
        self.scenarioB = scenarioB
        self.simA = simA
        self.simB = simB
        self.mixA = mixA
        self.mixB = mixB
        self.portfolioDeltaBMinusA = portfolioDeltaBMinusA
        self.stressDeltaBMinusA = stressDeltaBMinusA
        self.liquidityDeltaBMinusA = liquidityDeltaBMinusA
        self.growthDeltaBMinusA = growthDeltaBMinusA
        self.assetDeltas = assetDeltas
        self.largestDivergence = largestDivergence
        self.asymmetricHedgeAsset = asymmetricHedgeAsset
        self.summaryEN = summaryEN
        self.summaryZH = summaryZH
    }

    public func summary(isChinese: Bool) -> String {
        isChinese ? summaryZH : summaryEN
    }
}

public enum ScenarioComparisonEngine: Sendable {
    public static let currentFadersOptionID = "live_faders"

    private static let nonAllocatableGauges: Set<MacroAssetID> = [
        .us10y, .us3m, .us5y, .us30y, .vix, .usdjpy, .eurusd, .usdcny
    ]

    private static let defensiveHedgeAssets: Set<MacroAssetID> = [
        .gold, .tlt, .tip, .lqd, .dxy
    ]

    public static func allOptions(
        currentShocks: ShockParameters,
        savedScenarios: [SavedStressScenario]
    ) -> [ComparisonScenarioOption] {
        var options: [ComparisonScenarioOption] = [
            ComparisonScenarioOption(
                id: currentFadersOptionID,
                titleEN: "Live Faders",
                titleZH: "当前推子配置",
                shortCode: "LIVE",
                shocks: currentShocks,
                isCustom: true
            )
        ]
        var seenIDs: Set<String> = [currentFadersOptionID]

        for preset in StressEngine.presets where seenIDs.insert(preset.id).inserted {
            options.append(
                ComparisonScenarioOption(
                    id: preset.id,
                    titleEN: preset.titleEN,
                    titleZH: preset.titleZH,
                    shortCode: shortCode(forPresetID: preset.id, fallbackTitle: preset.titleEN),
                    shocks: preset.shocks,
                    isCustom: false
                )
            )
        }

        for crisis in StressEngine.historicalCrises where seenIDs.insert(crisis.id).inserted {
            options.append(
                ComparisonScenarioOption(
                    id: crisis.id,
                    titleEN: crisis.titleEN,
                    titleZH: crisis.titleZH,
                    shortCode: shortCode(forPresetID: crisis.id, fallbackTitle: crisis.titleEN),
                    shocks: crisis.shocks,
                    isCustom: false
                )
            )
        }

        for saved in savedScenarios where seenIDs.insert(saved.id).inserted {
            let trimmed = saved.name.trimmingCharacters(in: .whitespacesAndNewlines)
            let code = trimmed.isEmpty ? "CUSTOM" : String(trimmed.prefix(6)).uppercased()
            options.append(
                ComparisonScenarioOption(
                    id: saved.id,
                    titleEN: saved.name,
                    titleZH: saved.name,
                    shortCode: code,
                    shocks: saved.shocks,
                    isCustom: true
                )
            )
        }

        return options
    }

    /// Default institutional crisis pairing: 2022 Inflation Tightening vs 2024 Yen Carry Unwind.
    public static func defaultPairIDs() -> (String, String) {
        ("crisis_2022_rates", "crisis_2024_yen_carry")
    }

    public static func compare(
        snapshot: MarketSnapshot,
        mix: EducationalAssetMix,
        optionA: ComparisonScenarioOption,
        optionB: ComparisonScenarioOption
    ) -> ScenarioComparisonResult {
        let referenceTime = snapshot.updatedAt
        let simA = StressEngine.simulate(snapshot: snapshot, shocks: optionA.shocks, now: referenceTime)
        let simB = StressEngine.simulate(snapshot: snapshot, shocks: optionB.shocks, now: referenceTime)
        let mixA = StressEngine.simulateEducationalMix(mix: mix, simulation: simA)
        let mixB = StressEngine.simulateEducationalMix(mix: mix, simulation: simB)

        let rawPortfolioDelta = mixB.totalImpactPercent - mixA.totalImpactPercent
        let portfolioDelta = rawPortfolioDelta.isFinite ? rawPortfolioDelta : 0.0
        let stressDelta = MacroFormatting.safeInt(
            simB.projectedRegime.stressScore - simA.projectedRegime.stressScore,
            fallback: 0
        )
        let liquidityDelta = MacroFormatting.safeInt(
            simB.projectedRegime.liquidityScore - simA.projectedRegime.liquidityScore,
            fallback: 0
        )
        let growthDelta = MacroFormatting.safeInt(
            simB.projectedRegime.growthScore - simA.projectedRegime.growthScore,
            fallback: 0
        )

        let mapA = Dictionary(
            simA.impulses.map { ($0.asset, $0.projectedReturnPercent) },
            uniquingKeysWith: { _, latest in latest }
        )
        let mapB = Dictionary(
            simB.impulses.map { ($0.asset, $0.projectedReturnPercent) },
            uniquingKeysWith: { _, latest in latest }
        )
        let canonicalOrder = Dictionary(
            MacroAssetID.allCases.enumerated().map { ($0.element, $0.offset) },
            uniquingKeysWith: { _, latest in latest }
        )

        let assetDeltas: [AssetComparisonDelta] = MacroAssetID.allCases
            .map { asset in
                let rawA = mapA[asset] ?? 0.0
                let rawB = mapB[asset] ?? 0.0
                let impactA = rawA.isFinite ? rawA : 0.0
                let impactB = rawB.isFinite ? rawB : 0.0
                let rawSpread = impactB - impactA
                let spread = rawSpread.isFinite ? rawSpread : 0.0
                let absDiv = abs(spread)
                return AssetComparisonDelta(
                    asset: asset,
                    impactA: impactA,
                    impactB: impactB,
                    spreadBMinusA: spread,
                    absDivergence: absDiv.isFinite ? absDiv : 0.0
                )
            }
            .sorted { lhs, rhs in
                let lhsDiv = lhs.absDivergence.isFinite ? lhs.absDivergence : 0.0
                let rhsDiv = rhs.absDivergence.isFinite ? rhs.absDivergence : 0.0
                if abs(lhsDiv - rhsDiv) > 1e-9 {
                    return lhsDiv > rhsDiv
                }
                return (canonicalOrder[lhs.asset] ?? 0) < (canonicalOrder[rhs.asset] ?? 0)
            }

        let largestDivergence = assetDeltas.first
        let hedgeAsset = selectAsymmetricHedgeAsset(
            deltas: assetDeltas,
            simA: simA,
            simB: simB,
            mixA: mixA,
            mixB: mixB,
            canonicalOrder: canonicalOrder
        )

        let summaries = buildSummaries(
            optionA: optionA,
            optionB: optionB,
            simA: simA,
            simB: simB,
            mixA: mixA,
            portfolioDelta: portfolioDelta,
            stressDelta: stressDelta,
            largestDivergence: largestDivergence,
            hedgeAsset: hedgeAsset
        )

        return ScenarioComparisonResult(
            scenarioA: optionA,
            scenarioB: optionB,
            simA: simA,
            simB: simB,
            mixA: mixA,
            mixB: mixB,
            portfolioDeltaBMinusA: portfolioDelta,
            stressDeltaBMinusA: stressDelta,
            liquidityDeltaBMinusA: liquidityDelta,
            growthDeltaBMinusA: growthDelta,
            assetDeltas: assetDeltas,
            largestDivergence: largestDivergence,
            asymmetricHedgeAsset: hedgeAsset,
            summaryEN: summaries.en,
            summaryZH: summaries.zh
        )
    }

    private static func selectAsymmetricHedgeAsset(
        deltas: [AssetComparisonDelta],
        simA: StressSimulationResult,
        simB: StressSimulationResult,
        mixA: EducationalMixSensitivityResult,
        mixB: EducationalMixSensitivityResult,
        canonicalOrder: [MacroAssetID: Int]
    ) -> MacroAssetID? {
        guard !(simA.shocks.isNeutral && simB.shocks.isNeutral) else {
            return nil
        }

        let investable = deltas.filter { !nonAllocatableGauges.contains($0.asset) }
        guard !investable.isEmpty else { return nil }

        let bothStressed = mixA.totalImpactPercent < 0.0 && mixB.totalImpactPercent < 0.0
        let candidatePool: [AssetComparisonDelta]
        if bothStressed {
            let defensive = investable.filter { defensiveHedgeAssets.contains($0.asset) }
            let hasDefensiveCushion = defensive.contains { max($0.impactA, $0.impactB) > 0.0 }
            candidatePool = hasDefensiveCushion ? defensive : investable
        } else {
            candidatePool = investable
        }

        let ranked = candidatePool.sorted { lhs, rhs in
            let lhsA = lhs.impactA.isFinite ? lhs.impactA : 0.0
            let lhsB = lhs.impactB.isFinite ? lhs.impactB : 0.0
            let rhsA = rhs.impactA.isFinite ? rhs.impactA : 0.0
            let rhsB = rhs.impactB.isFinite ? rhs.impactB : 0.0
            let minL = min(lhsA, lhsB)
            let minR = min(rhsA, rhsB)
            if abs(minL - minR) > 1e-9 {
                return minL > minR
            }
            let rawAvgL = (lhsA + lhsB) * 0.5
            let rawAvgR = (rhsA + rhsB) * 0.5
            let avgL = rawAvgL.isFinite ? rawAvgL : 0.0
            let avgR = rawAvgR.isFinite ? rawAvgR : 0.0
            if abs(avgL - avgR) > 1e-9 {
                return avgL > avgR
            }
            let defL = defensiveHedgeAssets.contains(lhs.asset)
            let defR = defensiveHedgeAssets.contains(rhs.asset)
            if defL != defR {
                return defL
            }
            return (canonicalOrder[lhs.asset] ?? 0) < (canonicalOrder[rhs.asset] ?? 0)
        }

        return ranked.first?.asset
    }

    private static func buildSummaries(
        optionA: ComparisonScenarioOption,
        optionB: ComparisonScenarioOption,
        simA: StressSimulationResult,
        simB: StressSimulationResult,
        mixA: EducationalMixSensitivityResult,
        portfolioDelta: Double,
        stressDelta: Int,
        largestDivergence: AssetComparisonDelta?,
        hedgeAsset: MacroAssetID?
    ) -> (en: String, zh: String) {
        let maxDiv = largestDivergence?.absDivergence ?? 0.0
        if abs(portfolioDelta) < 0.05 && stressDelta == 0 && maxDiv < 0.05 {
            let mixStr = MacroFormatting.signedPercent(mixA.totalImpactPercent, decimals: 1)
            let stressVal = MacroFormatting.safeInt(simA.projectedRegime.stressScore, fallback: 0)
            return (
                en: "\(optionA.titleEN) and \(optionB.titleEN) produce aligned cross-asset impacts (\(mixStr) mix impact; Stress \(stressVal)).",
                zh: "\(optionA.titleZH)与\(optionB.titleZH)的跨资产冲击基本一致（模拟组合 \(mixStr)，压力分 \(stressVal)）。"
            )
        }

        let deltaPct = MacroFormatting.signedPercent(portfolioDelta, decimals: 1)
        let stressSignStr = stressDelta >= 0 ? "+\(stressDelta)" : "\(stressDelta)"
        let regimeTransitionEN: String
        let regimeTransitionZH: String
        if simA.projectedRegime.regime == simB.projectedRegime.regime {
            regimeTransitionEN = "Stress \(stressSignStr) pts"
            regimeTransitionZH = "压力分 \(stressSignStr) 点"
        } else {
            regimeTransitionEN = "\(simA.projectedRegime.regime.shortTagEN) → \(simB.projectedRegime.regime.shortTagEN), Stress \(stressSignStr) pts"
            regimeTransitionZH = "\(simA.projectedRegime.regime.shortTagZH) → \(simB.projectedRegime.regime.shortTagZH)，压力分 \(stressSignStr) 点"
        }

        let leadEN: String
        let leadZH: String
        if portfolioDelta > 0.05 {
            leadEN = "\(optionB.titleEN) improves mix impact by \(deltaPct) vs \(optionA.titleEN) (\(regimeTransitionEN))."
            leadZH = "相比 \(optionA.titleZH)，\(optionB.titleZH)使组合表现改善 \(deltaPct)（\(regimeTransitionZH)）。"
        } else if portfolioDelta < -0.05 {
            leadEN = "\(optionB.titleEN) deepens mix drag by \(deltaPct) vs \(optionA.titleEN) (\(regimeTransitionEN))."
            leadZH = "相比 \(optionA.titleZH)，\(optionB.titleZH)使组合回撤加深 \(deltaPct)（\(regimeTransitionZH)）。"
        } else {
            leadEN = "\(optionB.titleEN) vs \(optionA.titleEN) yields balanced net mix impact (\(regimeTransitionEN))."
            leadZH = "\(optionB.titleZH)与\(optionA.titleZH)的组合净冲击接近（\(regimeTransitionZH)）。"
        }

        var tailEN: [String] = []
        var tailZH: [String] = []
        if let div = largestDivergence, div.absDivergence >= 0.05 {
            let spreadStr = MacroFormatting.signedPercent(div.spreadBMinusA, decimals: 1)
            tailEN.append("Largest spread: \(div.asset.shortTicker) (\(spreadStr))")
            tailZH.append("最大分歧：\(div.asset.shortTicker)（\(spreadStr)）")
        }
        if let hedge = hedgeAsset {
            tailEN.append("cross-scenario buffer: \(hedge.shortTicker)")
            tailZH.append("跨情景最优缓冲：\(hedge.shortTicker)")
        }

        let fullEN = tailEN.isEmpty ? leadEN : "\(leadEN) \(tailEN.joined(separator: "; "))."
        let fullZH = tailZH.isEmpty ? leadZH : "\(leadZH)\(tailZH.joined(separator: "；"))。"
        return (en: fullEN, zh: fullZH)
    }

    private static func shortCode(forPresetID id: String, fallbackTitle: String) -> String {
        switch id {
        case "hawkish_repricing": return "HAWK"
        case "oil_supply_shock": return "OIL"
        case "liquidity_flush": return "FLUSH"
        case "soft_landing_pivot": return "PIVOT"
        case "goldilocks_disinflation": return "RELIEF"
        case "crisis_2020_covid": return "2020"
        case "crisis_2022_rates": return "2022"
        case "crisis_2024_yen_carry": return "2024"
        default:
            let cleaned = fallbackTitle.trimmingCharacters(in: .whitespacesAndNewlines)
            return cleaned.isEmpty ? "SCEN" : String(cleaned.prefix(6)).uppercased()
        }
    }
}
