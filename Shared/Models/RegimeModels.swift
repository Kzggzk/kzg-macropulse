import Foundation

public enum MacroRegime: String, CaseIterable, Codable, Identifiable, Hashable, Sendable {
    case expansion
    case reflation
    case stagflation
    case panicFlush

    public var id: String { rawValue }

    public var code: String {
        switch self {
        case .expansion: return "Q1 · EXPANSION"
        case .reflation: return "Q4 · REFLATION"
        case .stagflation: return "Q2 · STAGFLATION"
        case .panicFlush: return "Q3 · DELEVERAGING"
        }
    }

    public var titleEN: String {
        switch self {
        case .expansion: return "Liquidity Expansion"
        case .reflation: return "Reflation Pulse"
        case .stagflation: return "Stagflation Defense"
        case .panicFlush: return "Deleveraging Stress"
        }
    }

    public var titleZH: String {
        switch self {
        case .expansion: return "流动性扩张"
        case .reflation: return "再通胀脉冲"
        case .stagflation: return "滞胀防御"
        case .panicFlush: return "紧缩出清"
        }
    }

    public var shortTagEN: String {
        switch self {
        case .expansion: return "EXPANSION"
        case .reflation: return "REFLATION"
        case .stagflation: return "STAGFLATION"
        case .panicFlush: return "STRESS FLUSH"
        }
    }

    public var shortTagZH: String {
        switch self {
        case .expansion: return "流动性扩张"
        case .reflation: return "再通胀脉冲"
        case .stagflation: return "滞胀防御"
        case .panicFlush: return "紧缩出清"
        }
    }

    public var descriptionEN: String {
        switch self {
        case .expansion:
            return "Benign funding costs and broadening risk momentum favor long-duration growth, semiconductors, and high-beta liquidity assets."
        case .reflation:
            return "Resilient cyclical demand alongside firmer yields and commodity pressure rewards real-economy beta while testing valuation multiples."
        case .stagflation:
            return "Slowing equity breadth paired with sticky real-asset bids favors defensive duration balance, gold hedges, and quality cash flows."
        case .panicFlush:
            return "Elevated rates, firm dollar funding, and rising volatility trigger cross-asset deleveraging; cash optionality and volatility awareness dominate."
        }
    }

    public var descriptionZH: String {
        switch self {
        case .expansion:
            return "融资成本温和、风险偏好扩散，市场环境更有利于长久期科技成长、半导体与高流动性弹性资产。"
        case .reflation:
            return "经济韧性与再通胀预期并存，收益率与商品走强考验估值上限，但周期与盈利主线仍具支撑。"
        case .stagflation:
            return "权益动能放缓叠加避险/实物资产需求坚挺，市场逻辑转向防御久期平衡、黄金对冲与现金流质量。"
        case .panicFlush:
            return "高利率、强美元与波动率抬升共振，跨资产去杠杆压力加大，流动性保护与波动率纪律成为核心。"
        }
    }

    /// Institutional educational monograph profile powering the interactive Quadrant Encyclopedia sheet.
    public var encyclopediaProfile: QuadrantProfile {
        switch self {
        case .expansion:
            return QuadrantProfile(
                regime: .expansion,
                taglineEN: "Benign Funding · Broadening Risk Breadth",
                taglineZH: "融资宽松 · 风险广度扩散",
                macroMechanismEN: "Anchored or easing real yields and a softer dollar lower global discount rates while steady earnings breadth allows capital to rotate smoothly across growth, small caps, and high-beta liquidity assets.",
                macroMechanismZH: "实际利率企稳回落叠加美元温和走软，系统性降低全球无风险贴现率；企业盈利广度扩散推动资金顺畅轮动至成长科技、中小盘与高流动性资产。",
                historicalFrequencyPercent: 38,
                favoredAssets: [.ndx, .sox, .rut, .btc, .gold],
                vulnerableAssets: [.vix, .dxy, .us3m],
                keyWatchTriggersEN: [
                    "US 10Y staying anchored below 4.40% with orderly 10Y–3M positive slope",
                    "VIX compressed in the 12–16 calm corridor alongside firm HYG/LQD credit bids",
                    "RUT small-cap and SOX semiconductor breadth outpacing S&P 500"
                ],
                keyWatchTriggersZH: [
                    "10 年美债收益率锚定于 4.40% 下方且 10Y-3M 曲线保持健康正斜率",
                    "VIX 稳定运行于 12–16 低波区间，高收益与投资级信用债同步走强",
                    "罗素 2000 小盘股与费城半导体广度持续跑赢标普 500 大盘"
                ]
            )
        case .reflation:
            return QuadrantProfile(
                regime: .reflation,
                taglineEN: "Cyclical Demand · Higher-for-Longer Yields",
                taglineZH: "实体周期走强 · 利率高位粘性",
                macroMechanismEN: "Resilient nominal growth and industrial restocking keep corporate revenues expanding, but sticky inflation expectations lift long yields and dollar funding—rewarding real assets and cyclicals over pure rate duration.",
                macroMechanismZH: "名义增长与工业补库周期维持强劲，企业名义现金流具备韧性；但粘性通胀预期推升长端利率与美元融资成本，实物周期与盈利股显著跑赢纯长久期债券。",
                historicalFrequencyPercent: 28,
                favoredAssets: [.copper, .wti, .spx, .nikkei, .hyg],
                vulnerableAssets: [.tlt, .lqd, .tip],
                keyWatchTriggersEN: [
                    "Copper/Gold ratio climbing alongside WTI crude holding firm cyclical floors",
                    "US 10Y bear-steepening above 4.65% while S&P 500 earnings breadth holds positive",
                    "USD/JPY widening on policy differentials without disorderly carry unwinds"
                ],
                keyWatchTriggersZH: [
                    "铜金比持续走强且 WTI 原油维持温和周期中枢，印证实体补库动能",
                    "10 年美债收益率熊陡突破 4.65% 以上，同时标普盈利动能保持正向韧性",
                    "美日利差推升美元/日元但未触发失序平仓，日股出口盈利弹性凸显"
                ]
            )
        case .stagflation:
            return QuadrantProfile(
                regime: .stagflation,
                taglineEN: "Slowing Growth · Sticky Real-Asset Bids",
                taglineZH: "增长放缓 · 实物通胀粘性",
                macroMechanismEN: "Supply-side cost pressure and margin compression slow equity momentum even as central banks remain constrained by elevated inflation, elevating gold, inflation-linked bonds, and energy hedges above cyclical beta.",
                macroMechanismZH: "供给端成本粘性与利润率挤压拖累权益广度，同时通胀黏性制约央行宽松空间；黄金、通胀保值债 TIPS 与能源实物对冲成为该象限的核心防御锚。",
                historicalFrequencyPercent: 19,
                favoredAssets: [.gold, .tip, .silver, .wti, .natgas],
                vulnerableAssets: [.rut, .sox, .ndx, .hyg],
                keyWatchTriggersEN: [
                    "TIP outperforming TLT (+2% 30D spread) as inflation breakevens stay elevated",
                    "Gold/Silver ratio rising above 85x while Copper lags Gold on industrial cooling",
                    "WTI crude or Natural Gas supply spikes acting as a margin tax on equities"
                ],
                keyWatchTriggersZH: [
                    "TIPS 相对名义长债 TLT 跑赢超 2%，反映盈亏平衡通胀预期居高不下",
                    "金银比攀升至 85 倍上方且铜博士跑输黄金，释放制造业降温信号",
                    "原油或天然气供给端脉冲推升企业成本并持续压缩权益盈利空间"
                ]
            )
        case .panicFlush:
            return QuadrantProfile(
                regime: .panicFlush,
                taglineEN: "Tight Funding · Cross-Asset Deleveraging",
                taglineZH: "融资紧缩 · 跨资产去杠杆",
                macroMechanismEN: "Simultaneous dollar tightening, elevated yields or yen carry unwinds, and spiking implied volatility force systematic risk-parity and credit de-risking—making cash optionality, volatility awareness, and sovereign liquidity paramount.",
                macroMechanismZH: "强美元、高利率或日元套息平仓与波动率飙升形成负反馈共振，迫使风险平价与信用杠杆集中出清；美元流动性、短债现金期权与波动率风控成为首要纪律。",
                historicalFrequencyPercent: 15,
                favoredAssets: [.dxy, .vix, .us3m, .tlt, .gold],
                vulnerableAssets: [.btc, .eth, .rut, .hyg, .sox],
                keyWatchTriggersEN: [
                    "VIX surging past 22–25 alongside simultaneous HYG & LQD credit spread widening",
                    "USD/JPY abrupt drop (>3.5% 30D) or DXY surge squeezing offshore liquidity",
                    "Cross-asset correlation converging toward 1.0 until policy or yield inflection peaks"
                ],
                keyWatchTriggersZH: [
                    "VIX 突破 22–25 警戒带且高收益债 HYG 与投资级债 LQD 信用利差同步走阔",
                    "美元/日元急跌触发套息平仓或美元指数骤升，持续抽离全球离岸流动性",
                    "跨资产相关性向 1.0 急剧收敛，直至利率见顶或政策拐点缓解融资挤压"
                ]
            )
        }
    }
}

public struct QuadrantProfile: Codable, Hashable, Sendable {
    public let regime: MacroRegime
    public let taglineEN: String
    public let taglineZH: String
    public let macroMechanismEN: String
    public let macroMechanismZH: String
    public let historicalFrequencyPercent: Int
    public let favoredAssets: [MacroAssetID]
    public let vulnerableAssets: [MacroAssetID]
    public let keyWatchTriggersEN: [String]
    public let keyWatchTriggersZH: [String]

    public init(
        regime: MacroRegime,
        taglineEN: String,
        taglineZH: String,
        macroMechanismEN: String,
        macroMechanismZH: String,
        historicalFrequencyPercent: Int,
        favoredAssets: [MacroAssetID],
        vulnerableAssets: [MacroAssetID],
        keyWatchTriggersEN: [String],
        keyWatchTriggersZH: [String]
    ) {
        self.regime = regime
        self.taglineEN = taglineEN
        self.taglineZH = taglineZH
        self.macroMechanismEN = macroMechanismEN
        self.macroMechanismZH = macroMechanismZH
        self.historicalFrequencyPercent = historicalFrequencyPercent
        self.favoredAssets = favoredAssets
        self.vulnerableAssets = vulnerableAssets
        self.keyWatchTriggersEN = keyWatchTriggersEN
        self.keyWatchTriggersZH = keyWatchTriggersZH
    }

    public func tagline(isChinese: Bool) -> String {
        isChinese ? taglineZH : taglineEN
    }

    public func macroMechanism(isChinese: Bool) -> String {
        isChinese ? macroMechanismZH : macroMechanismEN
    }

    public func keyWatchTriggers(isChinese: Bool) -> [String] {
        isChinese ? keyWatchTriggersZH : keyWatchTriggersEN
    }
}

public struct QuadrantCoordinate: Codable, Hashable, Sendable {
    /// Horizontal Growth axis in [-1.0, 1.0]. Negative = Contraction, Positive = Growth.
    public let x: Double
    /// Vertical Liquidity axis in [-1.0, 1.0]. Negative = Tight Liquidity, Positive = Abundant Liquidity.
    public let y: Double

    public init(x: Double, y: Double) {
        let safeX = x.isFinite ? x : 0.0
        let safeY = y.isFinite ? y : 0.0
        self.x = min(max(safeX, -1.0), 1.0)
        self.y = min(max(safeY, -1.0), 1.0)
    }
}

public enum DivergenceSeverity: String, Codable, Hashable, Sendable, Comparable {
    case constructive
    case watch
    case elevated

    private var rank: Int {
        switch self {
        case .constructive: return 0
        case .watch: return 1
        case .elevated: return 2
        }
    }

    public static func < (lhs: DivergenceSeverity, rhs: DivergenceSeverity) -> Bool {
        lhs.rank < rhs.rank
    }
}

public struct DivergenceSignal: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let code: String
    public let titleEN: String
    public let titleZH: String
    public let detailEN: String
    public let detailZH: String
    public let primaryAsset: MacroAssetID
    public let secondaryAsset: MacroAssetID
    public let metricTag: String
    public let severity: DivergenceSeverity

    public init(
        id: String,
        code: String,
        titleEN: String,
        titleZH: String,
        detailEN: String,
        detailZH: String,
        primaryAsset: MacroAssetID,
        secondaryAsset: MacroAssetID,
        metricTag: String,
        severity: DivergenceSeverity
    ) {
        self.id = id
        self.code = code
        self.titleEN = titleEN
        self.titleZH = titleZH
        self.detailEN = detailEN
        self.detailZH = detailZH
        self.primaryAsset = primaryAsset
        self.secondaryAsset = secondaryAsset
        self.metricTag = metricTag
        self.severity = severity
    }
}

public struct RegimeTrajectoryPoint: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let daysAgo: Int
    public let labelEN: String
    public let labelZH: String
    public let coordinate: QuadrantCoordinate
    public let regime: MacroRegime
    public let liquidityScore: Double
    public let growthScore: Double
    public let stressScore: Double

    public init(
        id: String,
        daysAgo: Int,
        labelEN: String,
        labelZH: String,
        coordinate: QuadrantCoordinate,
        regime: MacroRegime,
        liquidityScore: Double,
        growthScore: Double,
        stressScore: Double
    ) {
        self.id = id
        self.daysAgo = daysAgo
        self.labelEN = labelEN
        self.labelZH = labelZH
        self.coordinate = coordinate
        self.regime = regime
        self.liquidityScore = liquidityScore
        self.growthScore = growthScore
        self.stressScore = stressScore
    }

    public func label(isChinese: Bool) -> String {
        isChinese ? labelZH : labelEN
    }
}

public enum AppThemeMode: String, CaseIterable, Codable, Identifiable, Hashable, Sendable {
    case system
    case dark
    case light

    public var id: String { rawValue }

    public func label(isChinese: Bool) -> String {
        switch self {
        case .system: return isChinese ? "跟随系统" : "System"
        case .dark: return isChinese ? "深邃黑曜" : "Dark"
        case .light: return isChinese ? "博物馆浅纸" : "Light"
        }
    }
}

public struct MacroBreadthMetric: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let code: String
    public let titleEN: String
    public let titleZH: String
    public let valueText: String
    public let statusEN: String
    public let statusZH: String
    public let isConstructive: Bool
    public let isElevatedStress: Bool
    public let linkedAsset: MacroAssetID

    public init(
        id: String,
        code: String,
        titleEN: String,
        titleZH: String,
        valueText: String,
        statusEN: String,
        statusZH: String,
        isConstructive: Bool,
        isElevatedStress: Bool,
        linkedAsset: MacroAssetID
    ) {
        self.id = id
        self.code = code
        self.titleEN = titleEN
        self.titleZH = titleZH
        self.valueText = valueText
        self.statusEN = statusEN
        self.statusZH = statusZH
        self.isConstructive = isConstructive
        self.isElevatedStress = isElevatedStress
        self.linkedAsset = linkedAsset
    }

    public func title(isChinese: Bool) -> String {
        isChinese ? titleZH : titleEN
    }

    public func status(isChinese: Bool) -> String {
        isChinese ? statusZH : statusEN
    }
}

public struct RegimeAssessment: Codable, Hashable, Sendable {
    public let regime: MacroRegime
    public let liquidityScore: Double
    public let growthScore: Double
    public let stressScore: Double
    public let coordinate: QuadrantCoordinate
    public let confidence: Double
    public let divergences: [DivergenceSignal]
    public let trajectory: [RegimeTrajectoryPoint]
    public let breadthMetrics: [MacroBreadthMetric]
    public let kzgLensEN: String
    public let kzgLensZH: String
    public let evaluatedAt: Date

    public init(
        regime: MacroRegime,
        liquidityScore: Double,
        growthScore: Double,
        stressScore: Double,
        coordinate: QuadrantCoordinate,
        confidence: Double,
        divergences: [DivergenceSignal],
        trajectory: [RegimeTrajectoryPoint] = [],
        breadthMetrics: [MacroBreadthMetric] = [],
        kzgLensEN: String = "",
        kzgLensZH: String = "",
        evaluatedAt: Date
    ) {
        self.regime = regime
        self.liquidityScore = liquidityScore
        self.growthScore = growthScore
        self.stressScore = stressScore
        self.coordinate = coordinate
        self.confidence = confidence
        self.divergences = divergences
        self.trajectory = trajectory
        self.breadthMetrics = breadthMetrics
        self.kzgLensEN = kzgLensEN
        self.kzgLensZH = kzgLensZH
        self.evaluatedAt = evaluatedAt
    }

    private enum CodingKeys: String, CodingKey {
        case regime
        case liquidityScore
        case growthScore
        case stressScore
        case coordinate
        case confidence
        case divergences
        case trajectory
        case breadthMetrics
        case kzgLensEN
        case kzgLensZH
        case evaluatedAt
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.regime = try container.decode(MacroRegime.self, forKey: .regime)
        self.liquidityScore = try container.decode(Double.self, forKey: .liquidityScore)
        self.growthScore = try container.decode(Double.self, forKey: .growthScore)
        self.stressScore = try container.decode(Double.self, forKey: .stressScore)
        self.coordinate = try container.decode(QuadrantCoordinate.self, forKey: .coordinate)
        self.confidence = try container.decode(Double.self, forKey: .confidence)
        self.divergences = try container.decode([DivergenceSignal].self, forKey: .divergences)
        self.trajectory = try container.decodeIfPresent([RegimeTrajectoryPoint].self, forKey: .trajectory) ?? []
        self.breadthMetrics = try container.decodeIfPresent([MacroBreadthMetric].self, forKey: .breadthMetrics) ?? []
        self.kzgLensEN = try container.decodeIfPresent(String.self, forKey: .kzgLensEN) ?? ""
        self.kzgLensZH = try container.decodeIfPresent(String.self, forKey: .kzgLensZH) ?? ""
        self.evaluatedAt = try container.decode(Date.self, forKey: .evaluatedAt)
    }

    public func kzgLens(isChinese: Bool) -> String {
        isChinese ? kzgLensZH : kzgLensEN
    }
}

