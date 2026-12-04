import Foundation

public struct ShockParameters: Codable, Equatable, Hashable, Sendable {
    /// Exogenous US 10Y Treasury yield shock in basis points (-150 ... +150 bps).
    public var rateShockBps: Double
    /// Exogenous WTI crude oil shock in percent (-40 ... +60%).
    public var oilShockPercent: Double
    /// Exogenous VIX implied volatility shock in index points (-10 ... +35 pts).
    public var vixShockPoints: Double

    public static let neutral = ShockParameters(rateShockBps: 0, oilShockPercent: 0, vixShockPoints: 0)

    public init(rateShockBps: Double, oilShockPercent: Double, vixShockPoints: Double) {
        self.rateShockBps = min(max(rateShockBps, -150.0), 150.0)
        self.oilShockPercent = min(max(oilShockPercent, -40.0), 60.0)
        self.vixShockPoints = min(max(vixShockPoints, -10.0), 35.0)
    }

    public var isNeutral: Bool {
        abs(rateShockBps) < 0.01 && abs(oilShockPercent) < 0.01 && abs(vixShockPoints) < 0.01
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

    public var id: MacroAssetID { asset }

    /// For US10Y, represents basis point move; nil for non-rate assets.
    public var projectedYieldBpsChange: Double? {
        guard asset == .us10y else { return nil }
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
    /// Five empirically crafted institutional macro stress scenarios.
    public static let presets: [StressScenarioPreset] = [
        StressScenarioPreset(
            id: "hawkish_repricing",
            titleEN: "Hawkish Repricing",
            titleZH: "鹰派利率重定价",
            subtitleEN: "Sticky inflation forces +75 bps higher yields and tighter multiples.",
            subtitleZH: "通胀粘性推升美债 +75 bps，长久期科技与黄金同步承压。",
            tagEN: "+75bp · VIX +7",
            tagZH: "+75bp · VIX +7",
            shocks: ShockParameters(rateShockBps: 75, oilShockPercent: 8, vixShockPoints: 7)
        ),
        StressScenarioPreset(
            id: "oil_supply_shock",
            titleEN: "Oil Supply Shock",
            titleZH: "原油断供滞胀冲击",
            subtitleEN: "Geopolitical crude spike (+45%) taxes growth while lifting inflation risk.",
            subtitleZH: "地缘原油飙升 +45% 形成增长税，推高通胀预期与波动率。",
            tagEN: "WTI +45% · +35bp",
            tagZH: "原油 +45% · +35bp",
            shocks: ShockParameters(rateShockBps: 35, oilShockPercent: 45, vixShockPoints: 11)
        ),
        StressScenarioPreset(
            id: "liquidity_flush",
            titleEN: "Liquidity Flush",
            titleZH: "流动性恐慌出清",
            subtitleEN: "VIX surges +26 pts; safe-haven duration rallies as risk beta unwinds.",
            subtitleZH: "VIX 骤升 +26 点，资金涌入美债避险，高 Beta 资产集中去杠杆。",
            tagEN: "VIX +26 · -45bp",
            tagZH: "VIX +26 · -45bp",
            shocks: ShockParameters(rateShockBps: -45, oilShockPercent: -18, vixShockPoints: 26)
        ),
        StressScenarioPreset(
            id: "soft_landing_pivot",
            titleEN: "Soft-Landing Pivot",
            titleZH: "软着陆降息转向",
            subtitleEN: "Orderly -75 bps easing unlocks duration equities, semis, and crypto.",
            subtitleZH: "美债温和回落 -75 bps，科技成长、半导体与黄金迎来估值扩张。",
            tagEN: "-75bp · VIX -5",
            tagZH: "-75bp · VIX -5",
            shocks: ShockParameters(rateShockBps: -75, oilShockPercent: -10, vixShockPoints: -5)
        ),
        StressScenarioPreset(
            id: "goldilocks_disinflation",
            titleEN: "Goldilocks Relief",
            titleZH: "金发姑娘去通胀",
            subtitleEN: "Lower energy (-24%) and calmer vol (-6 VIX) fuel broad risk expansion.",
            subtitleZH: "油价回落 -24% 与波动率收敛共振，驱动跨资产流动性扩张。",
            tagEN: "WTI -24% · -50bp",
            tagZH: "原油 -24% · -50bp",
            shocks: ShockParameters(rateShockBps: -50, oilShockPercent: -24, vixShockPoints: -6)
        )
    ]

    /// Empirically calibrated sensitivity betas per unit shock:
    /// - rateUnit: per +100 bps US10Y rate shock
    /// - oilUnit:  per +10% WTI crude oil shock
    /// - vixUnit:  per +10 pt VIX shock
    private struct BetaVector: Sendable {
        let per100BpsRate: Double
        let per10PctOil: Double
        let per10PtVix: Double
    }

    private static let betas: [MacroAssetID: BetaVector] = [
        // Return-based sensitivities (%) for non-directly-anchored assets
        .dxy:    BetaVector(per100BpsRate:  2.40, per10PctOil:  0.45, per10PtVix:   1.35),
        .gold:   BetaVector(per100BpsRate: -4.80, per10PctOil:  1.35, per10PtVix:   2.10),
        .wti:    BetaVector(per100BpsRate: -1.20, per10PctOil: 10.00, per10PtVix:  -3.40),
        .ndx:    BetaVector(per100BpsRate: -7.80, per10PctOil: -1.40, per10PtVix:  -8.20),
        .sox:    BetaVector(per100BpsRate: -9.20, per10PctOil: -1.90, per10PtVix: -10.40),
        .btc:    BetaVector(per100BpsRate:-11.50, per10PctOil: -1.10, per10PtVix: -12.80),
        .spx:    BetaVector(per100BpsRate: -5.20, per10PctOil: -1.20, per10PtVix:  -6.80),
        .hstech: BetaVector(per100BpsRate: -8.60, per10PctOil: -1.50, per10PtVix:  -8.90),
        // Direct-level anchors (computed in native yield/index units, included here for completeness)
        .us10y:  BetaVector(per100BpsRate: 20.00, per10PctOil:  1.60, per10PtVix:  -2.40),
        .vix:    BetaVector(per100BpsRate: 11.00, per10PctOil:  5.50, per10PtVix:  50.00)
    ]

    public static func simulate(
        snapshot: MarketSnapshot,
        shocks: ShockParameters,
        now: Date = Date()
    ) -> StressSimulationResult {
        let rateUnit = shocks.rateShockBps / 100.0
        let oilUnit = shocks.oilShockPercent / 10.0
        let vixUnit = shocks.vixShockPoints / 10.0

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
                    vixContribution: 0.0
                )
            } else if asset == .us10y {
                // Direct additive yield shock (in percentage points) + inflation pass-through + flight-to-safety
                let directYieldDelta = shocks.rateShockBps / 100.0
                let oilPassThrough = oilUnit * 0.07
                let vixFlightToSafety = vixUnit * -0.10
                let totalYieldDelta = directYieldDelta + oilPassThrough + vixFlightToSafety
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
                    vixContribution: (vixFlightToSafety / basePrice) * 100.0
                )
            } else if asset == .vix {
                // Direct additive VIX point shock + secondary rate/oil volatility spillover
                let directVixDelta = shocks.vixShockPoints
                let rateSpillover = rateUnit * 1.8
                let oilSpillover = oilUnit * 0.85
                let projectedVix = min(max(basePrice + directVixDelta + rateSpillover + oilSpillover, 9.0), 85.0)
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
                    vixContribution: (directVixDelta / basePrice) * 100.0
                )
            } else {
                let beta = betas[asset] ?? BetaVector(per100BpsRate: 0, per10PctOil: 0, per10PtVix: 0)
                let ratePart = rateUnit * beta.per100BpsRate
                let oilPart = oilUnit * beta.per10PctOil
                let vixPart = vixUnit * beta.per10PtVix
                let rawReturnPct = ratePart + oilPart + vixPart
                // Smooth convexity damping prevents implausible <-65% or >+95% artifacts under simultaneous extremes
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
                    vixContribution: vixPart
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
