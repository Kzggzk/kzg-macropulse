import Foundation

public enum RegimeScoreDimension: String, CaseIterable, Codable, Identifiable, Hashable, Sendable {
    case liquidity
    case growth
    case stress

    public var id: String { rawValue }
}

public struct RegimeFactorContribution: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let dimension: RegimeScoreDimension
    public let asset: MacroAssetID
    public let labelEN: String
    public let labelZH: String
    public let observedTag: String
    public let pointsDelta: Double

    public init(
        id: String,
        dimension: RegimeScoreDimension,
        asset: MacroAssetID,
        labelEN: String,
        labelZH: String,
        observedTag: String,
        pointsDelta: Double
    ) {
        self.id = id
        self.dimension = dimension
        self.asset = asset
        self.labelEN = labelEN
        self.labelZH = labelZH
        self.observedTag = observedTag
        self.pointsDelta = pointsDelta
    }

    public func label(isChinese: Bool) -> String {
        isChinese ? labelZH : labelEN
    }
}

public struct RegimeFlipTrigger: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let targetRegime: MacroRegime
    public let liquidityGap: Double
    public let growthGap: Double
    public let headlineEN: String
    public let headlineZH: String
    public let conditionEN: String
    public let conditionZH: String
    public let suggestedRateBps: Double
    public let suggestedOilPct: Double
    public let suggestedVixPts: Double
    public let suggestedDxyPct: Double

    public init(
        id: String,
        targetRegime: MacroRegime,
        liquidityGap: Double,
        growthGap: Double,
        headlineEN: String,
        headlineZH: String,
        conditionEN: String,
        conditionZH: String,
        suggestedRateBps: Double,
        suggestedOilPct: Double,
        suggestedVixPts: Double,
        suggestedDxyPct: Double
    ) {
        self.id = id
        self.targetRegime = targetRegime
        self.liquidityGap = liquidityGap
        self.growthGap = growthGap
        self.headlineEN = headlineEN
        self.headlineZH = headlineZH
        self.conditionEN = conditionEN
        self.conditionZH = conditionZH
        self.suggestedRateBps = suggestedRateBps
        self.suggestedOilPct = suggestedOilPct
        self.suggestedVixPts = suggestedVixPts
        self.suggestedDxyPct = suggestedDxyPct
    }

    public func headline(isChinese: Bool) -> String {
        isChinese ? headlineZH : headlineEN
    }

    public func condition(isChinese: Bool) -> String {
        isChinese ? conditionZH : conditionEN
    }
}

public struct RegimeAttributionReport: Codable, Hashable, Sendable {
    public let regime: MacroRegime
    public let liquidityBaseline: Double
    public let liquidityFactors: [RegimeFactorContribution]
    public let growthFactors: [RegimeFactorContribution]
    public let stressFactors: [RegimeFactorContribution]
    public let flipTriggers: [RegimeFlipTrigger]

    public init(
        regime: MacroRegime,
        liquidityBaseline: Double,
        liquidityFactors: [RegimeFactorContribution],
        growthFactors: [RegimeFactorContribution],
        stressFactors: [RegimeFactorContribution],
        flipTriggers: [RegimeFlipTrigger]
    ) {
        self.regime = regime
        self.liquidityBaseline = liquidityBaseline
        self.liquidityFactors = liquidityFactors
        self.growthFactors = growthFactors
        self.stressFactors = stressFactors
        self.flipTriggers = flipTriggers
    }

    public func factors(for dimension: RegimeScoreDimension) -> [RegimeFactorContribution] {
        switch dimension {
        case .liquidity:
            return liquidityFactors
        case .growth:
            return growthFactors
        case .stress:
            return stressFactors
        }
    }

    public var primaryFlipTrigger: RegimeFlipTrigger? {
        flipTriggers.first
    }
}

public enum RegimeAttributionEngine: Sendable {
    private static let liquidityNeutralBaseline: Double = 52.0

    private struct Metrics: Sendable {
        let price: Double
        let change1D: Double
        let change30D: Double
        let bps1D: Double
    }

    public static func analyze(
        snapshot: MarketSnapshot,
        assessment: RegimeAssessment
    ) -> RegimeAttributionReport {
        let map = snapshot.quoteMap

        let tnx = priceAndChanges(for: .us10y, in: map)
        let dxy = priceAndChanges(for: .dxy, in: map)
        let vix = priceAndChanges(for: .vix, in: map)
        let gold = priceAndChanges(for: .gold, in: map)
        let wti = priceAndChanges(for: .wti, in: map)
        let ndx = priceAndChanges(for: .ndx, in: map)
        let sox = priceAndChanges(for: .sox, in: map)
        let btc = priceAndChanges(for: .btc, in: map)
        let spx = priceAndChanges(for: .spx, in: map)
        let hstech = priceAndChanges(for: .hstech, in: map)
        let us3m = priceAndChanges(for: .us3m, in: map)
        let hyg = priceAndChanges(for: .hyg, in: map)
        let copper = priceAndChanges(for: .copper, in: map)
        let usdjpy = priceAndChanges(for: .usdjpy, in: map)
        let eth = priceAndChanges(for: .eth, in: map)
        let tlt = priceAndChanges(for: .tlt, in: map)
        let tip = priceAndChanges(for: .tip, in: map)
        let lqd = priceAndChanges(for: .lqd, in: map)
        let eurusd = priceAndChanges(for: .eurusd, in: map)
        let rut = priceAndChanges(for: .rut, in: map)
        let nikkei = priceAndChanges(for: .nikkei, in: map)

        // 1. Liquidity attribution (exact 1:1 decomposition of RegimeEngine.evaluateCore rawLiquidity - 52.0)
        let yieldLevelTerm = finite((4.25 - tnx.price) * 11.5)
        let yieldTrendTerm = clamp(-tnx.change30D * 0.90, min: -10.0, max: 10.0)
        let dxyLevelTerm = finite((102.0 - dxy.price) * 1.95)
        let dxyTrendTerm = clamp(-dxy.change30D * 1.35, min: -8.5, max: 8.5)
        let btcLiquidityTerm = clamp(btc.change30D * 0.28, min: -11.0, max: 11.0)
        let vixDragTerm = finite(-max(0.0, vix.price - 16.0) * 0.95)
        let goldReserveTerm = clamp(gold.change30D * 0.25, min: -5.0, max: 7.0)
        let hygLiquidityTerm = clamp(hyg.change30D * 1.15, min: -7.0, max: 7.0)
        let usdjpyCarryTerm = clamp(
            (154.0 - usdjpy.price) * 0.30 - max(0.0, -usdjpy.change30D - 3.5) * 0.80,
            min: -5.0,
            max: 5.0
        )
        let ethLiquidityTerm = clamp(eth.change30D * 0.10, min: -5.0, max: 5.0)
        let lqdCreditTerm = clamp(lqd.change30D * 0.45, min: -4.0, max: 4.0)
        let eurusdLiquidityTerm = clamp(eurusd.change30D * 0.45, min: -4.0, max: 4.0)

        let rawLiquidityFactors: [RegimeFactorContribution] = [
            RegimeFactorContribution(
                id: "liq_us10y",
                dimension: .liquidity,
                asset: .us10y,
                labelEN: "US 10Y Yield",
                labelZH: "10年美债利率",
                observedTag: String(format: "%.2f%%", tnx.price),
                pointsDelta: finite(yieldLevelTerm + yieldTrendTerm)
            ),
            RegimeFactorContribution(
                id: "liq_dxy",
                dimension: .liquidity,
                asset: .dxy,
                labelEN: "US Dollar (DXY)",
                labelZH: "美元指数 DXY",
                observedTag: String(format: "%.1f", dxy.price),
                pointsDelta: finite(dxyLevelTerm + dxyTrendTerm)
            ),
            RegimeFactorContribution(
                id: "liq_btc",
                dimension: .liquidity,
                asset: .btc,
                labelEN: "BTC Liquidity",
                labelZH: "BTC 边际流动性",
                observedTag: MacroFormatting.signedPercent(btc.change30D, decimals: 1),
                pointsDelta: btcLiquidityTerm
            ),
            RegimeFactorContribution(
                id: "liq_vix",
                dimension: .liquidity,
                asset: .vix,
                labelEN: "VIX Funding Drag",
                labelZH: "VIX 流动性拖累",
                observedTag: String(format: "%.1f", vix.price),
                pointsDelta: vixDragTerm
            ),
            RegimeFactorContribution(
                id: "liq_gold",
                dimension: .liquidity,
                asset: .gold,
                labelEN: "Gold Reserve Bid",
                labelZH: "黄金储备动能",
                observedTag: MacroFormatting.signedPercent(gold.change30D, decimals: 1),
                pointsDelta: goldReserveTerm
            ),
            RegimeFactorContribution(
                id: "liq_hyg",
                dimension: .liquidity,
                asset: .hyg,
                labelEN: "HYG Credit Flow",
                labelZH: "HYG 信用流动性",
                observedTag: MacroFormatting.signedPercent(hyg.change30D, decimals: 1),
                pointsDelta: hygLiquidityTerm
            ),
            RegimeFactorContribution(
                id: "liq_usdjpy",
                dimension: .liquidity,
                asset: .usdjpy,
                labelEN: "USD/JPY Carry",
                labelZH: "日元套息通道",
                observedTag: String(format: "¥%.1f", usdjpy.price),
                pointsDelta: usdjpyCarryTerm
            ),
            RegimeFactorContribution(
                id: "liq_eth",
                dimension: .liquidity,
                asset: .eth,
                labelEN: "ETH Digital Flow",
                labelZH: "ETH 链上流动性",
                observedTag: MacroFormatting.signedPercent(eth.change30D, decimals: 1),
                pointsDelta: ethLiquidityTerm
            ),
            RegimeFactorContribution(
                id: "liq_lqd",
                dimension: .liquidity,
                asset: .lqd,
                labelEN: "LQD IG Credit Flow",
                labelZH: "LQD 投资级信用流",
                observedTag: MacroFormatting.signedPercent(lqd.change30D, decimals: 1),
                pointsDelta: lqdCreditTerm
            ),
            RegimeFactorContribution(
                id: "liq_eurusd",
                dimension: .liquidity,
                asset: .eurusd,
                labelEN: "EUR/USD FX Liquidity",
                labelZH: "欧元/美元流动性",
                observedTag: String(format: "%.4f", eurusd.price),
                pointsDelta: eurusdLiquidityTerm
            )
        ]

        // 2. Growth attribution (exact 1:1 decomposition of RegimeEngine.evaluateCore rawGrowth)
        let semiLeadership = clamp((sox.change30D - spx.change30D) * 1.0, min: -14.0, max: 14.0)
        let oilGrowthTax = finite(
            wti.price > 92.0
                ? -(wti.price - 92.0) * 1.4
                : (wti.price < 62.0 ? -(62.0 - wti.price) * 0.8 : 2.5)
        )
        let volContractionDrag = finite(-max(0.0, vix.price - 21.0) * 2.4)
        let copperGrowthTerm = clamp(copper.change30D * 0.60 + copper.change1D * 0.45, min: -10.0, max: 10.0)
        let curveSlopeBps = (tnx.price - us3m.price) * 100.0
        let curveSlopeGrowthTerm = curveSlopeBps < 0.0
            ? clamp(curveSlopeBps * 0.07, min: -8.0, max: 0.0)
            : clamp(curveSlopeBps * 0.035, min: 0.0, max: 5.0)
        let finiteCurveSlopeBps = finite(curveSlopeBps)
        let normalizedSlope = abs(finiteCurveSlopeBps) < 0.5 ? 0.0 : finiteCurveSlopeBps
        let rutGrowthTerm = clamp(rut.change30D * 0.70 + rut.change1D * 0.55, min: -9.0, max: 9.0)
        let nikkeiGrowthTerm = clamp(nikkei.change30D * 0.45, min: -6.0, max: 6.0)

        let rawGrowthFactors: [RegimeFactorContribution] = [
            RegimeFactorContribution(
                id: "gro_spx",
                dimension: .growth,
                asset: .spx,
                labelEN: "S&P 500 Breadth",
                labelZH: "标普500 动能",
                observedTag: MacroFormatting.signedPercent(spx.change30D, decimals: 1),
                pointsDelta: finite(spx.change30D * 2.8 + spx.change1D * 4.0)
            ),
            RegimeFactorContribution(
                id: "gro_sox",
                dimension: .growth,
                asset: .sox,
                labelEN: "PHLX Semis Cycle",
                labelZH: "费城半导体周期",
                observedTag: MacroFormatting.signedPercent(sox.change30D, decimals: 1),
                pointsDelta: finite(sox.change30D * 1.8 + sox.change1D * 2.8 + semiLeadership)
            ),
            RegimeFactorContribution(
                id: "gro_ndx",
                dimension: .growth,
                asset: .ndx,
                labelEN: "Nasdaq 100 Growth",
                labelZH: "纳斯达克100 成长",
                observedTag: MacroFormatting.signedPercent(ndx.change30D, decimals: 1),
                pointsDelta: finite(ndx.change30D * 2.2 + ndx.change1D * 2.2)
            ),
            RegimeFactorContribution(
                id: "gro_hstech",
                dimension: .growth,
                asset: .hstech,
                labelEN: "HK Tech Pulse",
                labelZH: "恒生科技脉冲",
                observedTag: MacroFormatting.signedPercent(hstech.change30D, decimals: 1),
                pointsDelta: finite(hstech.change30D * 0.85)
            ),
            RegimeFactorContribution(
                id: "gro_wti",
                dimension: .growth,
                asset: .wti,
                labelEN: "WTI Energy Impulse",
                labelZH: "WTI 原油增长项",
                observedTag: String(format: "$%.1f", wti.price),
                pointsDelta: oilGrowthTax
            ),
            RegimeFactorContribution(
                id: "gro_vix",
                dimension: .growth,
                asset: .vix,
                labelEN: "VIX Volatility Drag",
                labelZH: "VIX 波动率压制",
                observedTag: String(format: "%.1f", vix.price),
                pointsDelta: volContractionDrag
            ),
            RegimeFactorContribution(
                id: "gro_copper",
                dimension: .growth,
                asset: .copper,
                labelEN: "Dr. Copper Cycle",
                labelZH: "铜博士工业周期",
                observedTag: MacroFormatting.signedPercent(copper.change30D, decimals: 1),
                pointsDelta: copperGrowthTerm
            ),
            RegimeFactorContribution(
                id: "gro_curve",
                dimension: .growth,
                asset: .us3m,
                labelEN: "10Y−3M Curve Slope",
                labelZH: "美债 10Y-3M 利差",
                observedTag: String(format: "%+.0fbp", normalizedSlope),
                pointsDelta: curveSlopeGrowthTerm
            ),
            RegimeFactorContribution(
                id: "gro_rut",
                dimension: .growth,
                asset: .rut,
                labelEN: "Russell 2000 Breadth",
                labelZH: "罗素2000 小盘动能",
                observedTag: MacroFormatting.signedPercent(rut.change30D, decimals: 1),
                pointsDelta: rutGrowthTerm
            ),
            RegimeFactorContribution(
                id: "gro_nikkei",
                dimension: .growth,
                asset: .nikkei,
                labelEN: "Nikkei 225 Export Pulse",
                labelZH: "日经225 出口动能",
                observedTag: MacroFormatting.signedPercent(nikkei.change30D, decimals: 1),
                pointsDelta: nikkeiGrowthTerm
            )
        ]

        // 3. Stress attribution (exact 1:1 decomposition of RegimeEngine.evaluateCore raw stress sum)
        let vixLevelStress = clamp((vix.price - 12.0) * 2.15, min: 0.0, max: 40.0)
        let vixSpikeStress = clamp(max(0.0, vix.change1D) * 1.25, min: 0.0, max: 12.0)
        let yieldStress = clamp(
            max(0.0, tnx.price - 4.25) * 12.5 + max(0.0, tnx.change30D) * 0.65,
            min: 0.0,
            max: 18.0
        )
        let dollarStress = clamp(max(0.0, dxy.price - 102.5) * 2.2, min: 0.0, max: 12.0)
        let drawdownStress = clamp(
            max(0.0, -spx.change30D) * 1.9 + max(0.0, -btc.change30D) * 0.30,
            min: 0.0,
            max: 20.0
        )
        let creditStress = clamp(
            max(0.0, -hyg.change30D) * 2.0 + max(0.0, -hyg.change1D) * 1.5,
            min: 0.0,
            max: 13.0
        )
        let carryStress = clamp(
            max(0.0, usdjpy.price - 155.0) * 1.05 + max(0.0, -usdjpy.change30D - 2.0) * 1.50,
            min: 0.0,
            max: 11.0
        )
        let tltBondStress = clamp(
            max(0.0, -tlt.change30D) * 1.05 + max(0.0, -tlt.change1D) * 0.80,
            min: 0.0,
            max: 9.0
        )
        let igCreditStress = clamp(
            max(0.0, -lqd.change30D) * 0.85 + max(0.0, -lqd.change1D) * 0.60,
            min: 0.0,
            max: 6.0
        )
        let tipBreakevenStress = clamp(
            max(0.0, (tip.change30D - tlt.change30D) - 1.0) * 0.95 + max(0.0, -tip.change30D) * 0.60,
            min: 0.0,
            max: 6.0
        )

        let rawStressFactors: [RegimeFactorContribution] = [
            RegimeFactorContribution(
                id: "str_vix",
                dimension: .stress,
                asset: .vix,
                labelEN: "VIX Implied Vol",
                labelZH: "VIX 波动率压力",
                observedTag: String(format: "%.1f", vix.price),
                pointsDelta: vixLevelStress + vixSpikeStress
            ),
            RegimeFactorContribution(
                id: "str_us10y",
                dimension: .stress,
                asset: .us10y,
                labelEN: "10Y Yield Pressure",
                labelZH: "美债利率压力",
                observedTag: String(format: "%.2f%%", tnx.price),
                pointsDelta: yieldStress
            ),
            RegimeFactorContribution(
                id: "str_dxy",
                dimension: .stress,
                asset: .dxy,
                labelEN: "Dollar Tightening",
                labelZH: "强美元紧缩压力",
                observedTag: String(format: "%.1f", dxy.price),
                pointsDelta: dollarStress
            ),
            RegimeFactorContribution(
                id: "str_spx",
                dimension: .stress,
                asset: .spx,
                labelEN: "Equity / BTC Drawdown",
                labelZH: "权益/BTC 回撤压力",
                observedTag: MacroFormatting.signedPercent(spx.change30D, decimals: 1),
                pointsDelta: drawdownStress
            ),
            RegimeFactorContribution(
                id: "str_hyg",
                dimension: .stress,
                asset: .hyg,
                labelEN: "HYG Credit Spreads",
                labelZH: "高收益信用利差",
                observedTag: MacroFormatting.signedPercent(hyg.change30D, decimals: 1),
                pointsDelta: creditStress
            ),
            RegimeFactorContribution(
                id: "str_usdjpy",
                dimension: .stress,
                asset: .usdjpy,
                labelEN: "USD/JPY Carry Stress",
                labelZH: "日元套息压力",
                observedTag: String(format: "¥%.1f", usdjpy.price),
                pointsDelta: carryStress
            ),
            RegimeFactorContribution(
                id: "str_tlt",
                dimension: .stress,
                asset: .tlt,
                labelEN: "TLT Duration Drawdown",
                labelZH: "长债久期回撤",
                observedTag: MacroFormatting.signedPercent(tlt.change30D, decimals: 1),
                pointsDelta: tltBondStress
            ),
            RegimeFactorContribution(
                id: "str_lqd",
                dimension: .stress,
                asset: .lqd,
                labelEN: "LQD IG Credit Pressure",
                labelZH: "投资级信用压力",
                observedTag: MacroFormatting.signedPercent(lqd.change30D, decimals: 1),
                pointsDelta: igCreditStress
            ),
            RegimeFactorContribution(
                id: "str_tip",
                dimension: .stress,
                asset: .tip,
                labelEN: "TIPS Inflation Breakeven",
                labelZH: "TIPS 通胀粘性压力",
                observedTag: MacroFormatting.signedPercent(tip.change30D - tlt.change30D, decimals: 1),
                pointsDelta: tipBreakevenStress
            )
        ]

        // 4. Actionable regime flip triggers for the 3 other quadrants, sorted closest-first
        let triggers = buildFlipTriggers(
            assessment: assessment,
            tnx: tnx,
            dxy: dxy,
            vix: vix,
            wti: wti
        )

        return RegimeAttributionReport(
            regime: assessment.regime,
            liquidityBaseline: liquidityNeutralBaseline,
            liquidityFactors: sortByMagnitude(rawLiquidityFactors),
            growthFactors: sortByMagnitude(rawGrowthFactors),
            stressFactors: sortByMagnitude(rawStressFactors),
            flipTriggers: triggers
        )
    }

    // MARK: - Flip Trigger Calibration

    private static func buildFlipTriggers(
        assessment: RegimeAssessment,
        tnx: Metrics,
        dxy: Metrics,
        vix: Metrics,
        wti: Metrics
    ) -> [RegimeFlipTrigger] {
        let safeLiquidityScore = clamp(assessment.liquidityScore, min: 0.0, max: 100.0)
        let safeGrowthScore = clamp(assessment.growthScore, min: -100.0, max: 100.0)
        let candidates = MacroRegime.allCases.filter { $0 != assessment.regime }

        let built: [(distance: Double, trigger: RegimeFlipTrigger)] = candidates.map { target in
            let needsEasyLiquidity = (target == .expansion || target == .stagflation)
            let needsPositiveGrowth = (target == .expansion || target == .reflation)

            let liquidityGap: Double
            if needsEasyLiquidity {
                liquidityGap = safeLiquidityScore < 50.0
                    ? (50.0 - safeLiquidityScore)
                    : 0.0
            } else {
                if safeLiquidityScore > 50.0 {
                    liquidityGap = 50.0 - safeLiquidityScore
                } else if safeLiquidityScore == 50.0 {
                    liquidityGap = -0.1
                } else {
                    liquidityGap = 0.0
                }
            }

            let growthGap: Double
            if needsPositiveGrowth {
                growthGap = safeGrowthScore < 0.0 ? -safeGrowthScore : 0.0
            } else {
                if safeGrowthScore > 0.0 {
                    growthGap = -safeGrowthScore
                } else if safeGrowthScore == 0.0 {
                    growthGap = -0.1
                } else {
                    growthGap = 0.0
                }
            }

            let shocks = calibratedShocks(
                target: target,
                liquidityGap: liquidityGap,
                growthGap: growthGap
            )

            let copy = triggerCopy(
                target: target,
                liquidityGap: liquidityGap,
                growthGap: growthGap,
                tnx: tnx,
                dxy: dxy,
                vix: vix,
                wti: wti
            )

            let trigger = RegimeFlipTrigger(
                id: "flip_\(assessment.regime.rawValue)_to_\(target.rawValue)",
                targetRegime: target,
                liquidityGap: liquidityGap,
                growthGap: growthGap,
                headlineEN: copy.headlineEN,
                headlineZH: copy.headlineZH,
                conditionEN: copy.conditionEN,
                conditionZH: copy.conditionZH,
                suggestedRateBps: shocks.rateBps,
                suggestedOilPct: shocks.oilPct,
                suggestedVixPts: shocks.vixPts,
                suggestedDxyPct: shocks.dxyPct
            )

            let rawDistance = hypot(liquidityGap / 50.0, growthGap / 100.0)
            let distance = rawDistance.isFinite ? rawDistance : 0.0
            return (distance, trigger)
        }

        return built
            .sorted { lhs, rhs in
                let lhsDist = lhs.distance.isFinite ? lhs.distance : 0.0
                let rhsDist = rhs.distance.isFinite ? rhs.distance : 0.0
                if abs(lhsDist - rhsDist) > 1e-12 {
                    return lhsDist < rhsDist
                }
                return lhs.trigger.targetRegime.rawValue < rhs.trigger.targetRegime.rawValue
            }
            .map(\.trigger)
    }

    private static func calibratedShocks(
        target: MacroRegime,
        liquidityGap: Double,
        growthGap: Double
    ) -> (rateBps: Double, oilPct: Double, vixPts: Double, dxyPct: Double) {
        let lMag = clamp(abs(liquidityGap) / 50.0, min: 0.0, max: 1.0)
        let gMag = clamp(abs(growthGap) / 100.0, min: 0.0, max: 1.0)

        switch target {
        case .expansion:
            if liquidityGap > 0.0 && growthGap > 0.0 {
                return (
                    rateBps: snap(-(55.0 + 85.0 * lMag), step: 5.0, min: -150.0, max: 150.0),
                    oilPct: snap(-(8.0 + 12.0 * max(lMag, gMag)), step: 2.0, min: -40.0, max: 60.0),
                    vixPts: snap(-(4.0 + 6.0 * gMag), step: 1.0, min: -10.0, max: 35.0),
                    dxyPct: snap(-(2.0 + 4.5 * lMag), step: 0.5, min: -10.0, max: 10.0)
                )
            } else if liquidityGap > 0.0 {
                return (
                    rateBps: snap(-(55.0 + 85.0 * lMag), step: 5.0, min: -150.0, max: 150.0),
                    oilPct: snap(-(6.0 + 10.0 * lMag), step: 2.0, min: -40.0, max: 60.0),
                    vixPts: snap(-(3.0 + 3.0 * lMag), step: 1.0, min: -10.0, max: 35.0),
                    dxyPct: snap(-(2.5 + 4.0 * lMag), step: 0.5, min: -10.0, max: 10.0)
                )
            } else {
                return (
                    rateBps: snap(-(20.0 + 25.0 * gMag), step: 5.0, min: -150.0, max: 150.0),
                    oilPct: snap(-(14.0 + 18.0 * gMag), step: 2.0, min: -40.0, max: 60.0),
                    vixPts: snap(-(5.0 + 5.0 * gMag), step: 1.0, min: -10.0, max: 35.0),
                    dxyPct: snap(-(1.0 + 2.0 * gMag), step: 0.5, min: -10.0, max: 10.0)
                )
            }

        case .reflation:
            if liquidityGap < 0.0 && growthGap > 0.0 {
                return (
                    rateBps: snap(50.0 + 45.0 * lMag, step: 5.0, min: -150.0, max: 150.0),
                    oilPct: snap(-(16.0 + 16.0 * gMag), step: 2.0, min: -40.0, max: 60.0),
                    vixPts: snap(-(7.0 + 3.0 * gMag), step: 1.0, min: -10.0, max: 35.0),
                    dxyPct: snap(2.0 + 2.5 * lMag, step: 0.5, min: -10.0, max: 10.0)
                )
            } else if liquidityGap < 0.0 {
                return (
                    rateBps: snap(45.0 + 45.0 * lMag, step: 5.0, min: -150.0, max: 150.0),
                    oilPct: -4.0,
                    vixPts: snap(-(6.0 + 4.0 * lMag), step: 1.0, min: -10.0, max: 35.0),
                    dxyPct: snap(2.0 + 2.5 * lMag, step: 0.5, min: -10.0, max: 10.0)
                )
            } else {
                return (
                    rateBps: 15.0,
                    oilPct: -8.0,
                    vixPts: snap(-(6.0 + 4.0 * gMag), step: 1.0, min: -10.0, max: 35.0),
                    dxyPct: 0.5
                )
            }

        case .stagflation:
            if liquidityGap > 0.0 && growthGap < 0.0 {
                return (
                    rateBps: snap(-(80.0 + 70.0 * lMag), step: 5.0, min: -150.0, max: 150.0),
                    oilPct: snap(28.0 + 26.0 * gMag, step: 2.0, min: -40.0, max: 60.0),
                    vixPts: snap(8.0 + 14.0 * gMag, step: 1.0, min: -10.0, max: 35.0),
                    dxyPct: snap(-(3.5 + 4.5 * lMag), step: 0.5, min: -10.0, max: 10.0)
                )
            } else if liquidityGap > 0.0 {
                return (
                    rateBps: snap(-(90.0 + 60.0 * lMag), step: 5.0, min: -150.0, max: 150.0),
                    oilPct: snap(32.0 + 22.0 * lMag, step: 2.0, min: -40.0, max: 60.0),
                    vixPts: snap(4.0 + 3.0 * lMag, step: 1.0, min: -10.0, max: 35.0),
                    dxyPct: snap(-(4.5 + 5.0 * lMag), step: 0.5, min: -10.0, max: 10.0)
                )
            } else {
                return (
                    rateBps: snap(-(35.0 + 30.0 * gMag), step: 5.0, min: -150.0, max: 150.0),
                    oilPct: snap(30.0 + 26.0 * gMag, step: 2.0, min: -40.0, max: 60.0),
                    vixPts: snap(10.0 + 12.0 * gMag, step: 1.0, min: -10.0, max: 35.0),
                    dxyPct: snap(-(2.0 + 2.0 * gMag), step: 0.5, min: -10.0, max: 10.0)
                )
            }

        case .panicFlush:
            if liquidityGap < 0.0 && growthGap < 0.0 {
                return (
                    rateBps: snap(55.0 + 75.0 * lMag, step: 5.0, min: -150.0, max: 150.0),
                    oilPct: snap(14.0 + 18.0 * gMag, step: 2.0, min: -40.0, max: 60.0),
                    vixPts: snap(12.0 + 16.0 * gMag, step: 1.0, min: -10.0, max: 35.0),
                    dxyPct: snap(3.0 + 4.0 * lMag, step: 0.5, min: -10.0, max: 10.0)
                )
            } else if liquidityGap < 0.0 {
                return (
                    rateBps: snap(65.0 + 75.0 * lMag, step: 5.0, min: -150.0, max: 150.0),
                    oilPct: snap(8.0 + 10.0 * lMag, step: 2.0, min: -40.0, max: 60.0),
                    vixPts: snap(8.0 + 8.0 * lMag, step: 1.0, min: -10.0, max: 35.0),
                    dxyPct: snap(3.0 + 4.0 * lMag, step: 0.5, min: -10.0, max: 10.0)
                )
            } else {
                return (
                    rateBps: snap(30.0 + 30.0 * gMag, step: 5.0, min: -150.0, max: 150.0),
                    oilPct: snap(14.0 + 16.0 * gMag, step: 2.0, min: -40.0, max: 60.0),
                    vixPts: snap(10.0 + 14.0 * gMag, step: 1.0, min: -10.0, max: 35.0),
                    dxyPct: snap(2.0 + 2.5 * gMag, step: 0.5, min: -10.0, max: 10.0)
                )
            }
        }
    }

    private static func triggerCopy(
        target: MacroRegime,
        liquidityGap: Double,
        growthGap: Double,
        tnx: Metrics,
        dxy: Metrics,
        vix: Metrics,
        wti: Metrics
    ) -> (headlineEN: String, headlineZH: String, conditionEN: String, conditionZH: String) {
        let easeYield = clamp(min(tnx.price - 0.35, 4.55), min: 3.25, max: 4.55)
        let tightYield = clamp(max(tnx.price + 0.45, 4.55), min: 4.55, max: 5.75)
        let easeDxy = clamp(min(dxy.price - 2.0, 102.0), min: 96.0, max: 102.0)
        let tightDxy = clamp(max(dxy.price + 2.0, 103.5), min: 103.5, max: 110.0)
        let calmVix = clamp(min(vix.price - 2.5, 18.0), min: 12.0, max: 18.0)
        let stressVix = clamp(max(vix.price + 5.0, 22.0), min: 22.0, max: 35.0)
        let spikeWti = clamp(max(wti.price + 14.0, 95.0), min: 95.0, max: 125.0)
        let coolWti = clamp(min(wti.price - 10.0, 84.0), min: 66.0, max: 84.0)

        let curY = String(format: "%.2f%%", tnx.price)
        let easeY = String(format: "%.2f%%", easeYield)
        let tightY = String(format: "%.2f%%", tightYield)
        let easeD = String(format: "%.1f", easeDxy)
        let tightD = String(format: "%.1f", tightDxy)
        let calmV = String(format: "%.0f", calmVix)
        let stressV = String(format: "%.0f", stressVix)
        let spikeW = String(format: "%.0f", spikeWti)
        let coolW = String(format: "%.0f", coolWti)

        switch target {
        case .expansion:
            let headlineEN = "Flip to Liquidity Expansion"
            let headlineZH = "切换至流动性扩张"
            if liquidityGap > 0.0 && growthGap > 0.0 {
                return (
                    headlineEN,
                    headlineZH,
                    "US 10Y eases toward <\(easeY), DXY softens below \(easeD) & VIX cools below \(calmV)",
                    "10年美债回落至 \(easeY) 下方、美元转弱至 \(easeD) 以下且 VIX 降至 \(calmV) 下方"
                )
            } else if liquidityGap > 0.0 {
                return (
                    headlineEN,
                    headlineZH,
                    "US 10Y cools below \(easeY) & DXY eases under \(easeD) while equity breadth stays positive",
                    "10年美债回落至 \(easeY) 下方、美元弱于 \(easeD) 且权益增长动能保持正值"
                )
            } else {
                return (
                    headlineEN,
                    headlineZH,
                    "VIX compresses below \(calmV) & WTI cools toward $\(coolW) to restore positive equity breadth",
                    "VIX 降至 \(calmV) 以下且油价降温至 $\(coolW) 附近，推动权益动能修复转正"
                )
            }

        case .reflation:
            let headlineEN = "Flip to Reflation Pulse"
            let headlineZH = "切换至再通胀脉冲"
            if liquidityGap < 0.0 && growthGap > 0.0 {
                return (
                    headlineEN,
                    headlineZH,
                    "US 10Y climbs above \(tightY) & DXY firms past \(tightD) while VIX cools below \(calmV)",
                    "10年美债升破 \(tightY)、美元站上 \(tightD) 且 VIX 降至 \(calmV) 以下带动增长转正"
                )
            } else if liquidityGap < 0.0 {
                return (
                    headlineEN,
                    headlineZH,
                    "US 10Y pushes above \(tightY) & DXY tops \(tightD) as cyclical equities hold positive momentum",
                    "10年美债升破 \(tightY) 且美元强于 \(tightD)，周期与成长板块维持正向动能"
                )
            } else {
                return (
                    headlineEN,
                    headlineZH,
                    "VIX cools below \(calmV) & SPX/SOX rebound into positive 30D breadth despite \(curY) 10Y",
                    "VIX 回落至 \(calmV) 下方、标普与半导体修复正动能，同时10年美债维持 \(curY) 高位"
                )
            }

        case .stagflation:
            let headlineEN = "Flip to Stagflation Defense"
            let headlineZH = "切换至滞胀防御"
            if liquidityGap > 0.0 && growthGap < 0.0 {
                return (
                    headlineEN,
                    headlineZH,
                    "US 10Y eases below \(easeY) while WTI surges past $\(spikeW) & VIX rises above \(stressV)",
                    "10年美债回落至 \(easeY) 下方，同时原油突破 $\(spikeW) 且 VIX 升破 \(stressV) 压制增长"
                )
            } else if liquidityGap > 0.0 {
                return (
                    headlineEN,
                    headlineZH,
                    "US 10Y drops below \(easeY) & DXY softens under \(easeD) while WTI > $\(spikeW) drags growth",
                    "10年美债回落至 \(easeY) 下方且美元弱于 \(easeD)，但原油站上 $\(spikeW) 继续拖累增长"
                )
            } else {
                return (
                    headlineEN,
                    headlineZH,
                    "WTI supply spike tops $\(spikeW) & VIX breaks above \(stressV), tipping equity momentum negative",
                    "原油供给冲击推升油价突破 $\(spikeW) 且 VIX 升破 \(stressV)，拖累权益动能转负"
                )
            }

        case .panicFlush:
            let headlineEN = "Flip to Deleveraging Stress"
            let headlineZH = "切换至紧缩出清"
            if liquidityGap < 0.0 && growthGap < 0.0 {
                return (
                    headlineEN,
                    headlineZH,
                    "US 10Y breaks above \(tightY), DXY surges past \(tightD) & VIX spikes above \(stressV)",
                    "10年美债升破 \(tightY)、美元突破 \(tightD) 且 VIX 冲高至 \(stressV) 上方触发出清"
                )
            } else if liquidityGap < 0.0 {
                return (
                    headlineEN,
                    headlineZH,
                    "US 10Y climbs past \(tightY) & DXY strengthens above \(tightD), draining remaining liquidity",
                    "10年美债升破 \(tightY) 且美元站上 \(tightD)，进一步抽离市场流动性并触发去杠杆"
                )
            } else {
                return (
                    headlineEN,
                    headlineZH,
                    "VIX spikes above \(stressV) & equities roll negative amid tight \(curY) 10Y funding",
                    "在 \(curY) 高利率环境下 VIX 冲高至 \(stressV) 上方，权益动能转负触发紧缩出清"
                )
            }
        }
    }

    // MARK: - Helpers (Exact Mirror of RegimeEngine)

    private static func priceAndChanges(
        for asset: MacroAssetID,
        in map: [MacroAssetID: AssetQuote]
    ) -> Metrics {
        let fallbackPrice = (asset.fallbackPrice.isFinite && asset.fallbackPrice > 0.0) ? asset.fallbackPrice : 1.0
        if let quote = map[asset] {
            let safePrice = (quote.price.isFinite && quote.price > 0.0) ? quote.price : fallbackPrice
            let safeC1 = quote.change1DPercent.isFinite ? quote.change1DPercent : 0.0
            let safeC30 = quote.change30DPercent.isFinite ? quote.change30DPercent : 0.0
            let safeBps1D = quote.change1DBps.isFinite ? quote.change1DBps : 0.0
            return Metrics(
                price: safePrice,
                change1D: safeC1,
                change30D: safeC30,
                bps1D: safeBps1D
            )
        }
        let price = fallbackPrice
        let prev = asset.fallbackPreviousClose
        let rawC1 = (prev.isFinite && prev > 0.0) ? ((price - prev) / prev) * 100.0 : 0.0
        let first = asset.fallback30DCloses.first ?? prev
        let rawC30 = (first.isFinite && first > 0.0) ? ((price - first) / first) * 100.0 : 0.0
        let rawBps1D = prev.isFinite ? (price - prev) * 100.0 : 0.0
        return Metrics(
            price: price,
            change1D: rawC1.isFinite ? rawC1 : 0.0,
            change30D: rawC30.isFinite ? rawC30 : 0.0,
            bps1D: rawBps1D.isFinite ? rawBps1D : 0.0
        )
    }

    private static func sortByMagnitude(_ factors: [RegimeFactorContribution]) -> [RegimeFactorContribution] {
        factors.sorted { lhs, rhs in
            let leftMag = lhs.pointsDelta.isFinite ? abs(lhs.pointsDelta) : 0.0
            let rightMag = rhs.pointsDelta.isFinite ? abs(rhs.pointsDelta) : 0.0
            if abs(leftMag - rightMag) > 1e-12 {
                return leftMag > rightMag
            }
            return lhs.id < rhs.id
        }
    }

    private static func finite(_ value: Double) -> Double {
        value.isFinite ? value : 0.0
    }

    private static func clamp(_ value: Double, min lower: Double, max upper: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return upper }
            if value == -.infinity { return lower }
            return Swift.min(Swift.max(0.0, lower), upper)
        }
        return Swift.min(Swift.max(value, lower), upper)
    }

    private static func snap(_ value: Double, step: Double, min lower: Double, max upper: Double) -> Double {
        let clamped = clamp(value, min: lower, max: upper)
        guard step.isFinite && step > 0.0 else { return clamped }
        let snapped = (clamped / step).rounded() * step
        guard snapped.isFinite else { return clamped }
        let bounded = clamp(snapped, min: lower, max: upper)
        return abs(bounded) < 1e-9 ? 0.0 : bounded
    }
}
