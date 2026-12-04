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
}

public struct QuadrantCoordinate: Codable, Hashable, Sendable {
    /// Horizontal Growth axis in [-1.0, 1.0]. Negative = Contraction, Positive = Growth.
    public let x: Double
    /// Vertical Liquidity axis in [-1.0, 1.0]. Negative = Tight Liquidity, Positive = Abundant Liquidity.
    public let y: Double

    public init(x: Double, y: Double) {
        self.x = min(max(x, -1.0), 1.0)
        self.y = min(max(y, -1.0), 1.0)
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

public struct RegimeAssessment: Codable, Hashable, Sendable {
    public let regime: MacroRegime
    public let liquidityScore: Double
    public let growthScore: Double
    public let stressScore: Double
    public let coordinate: QuadrantCoordinate
    public let confidence: Double
    public let divergences: [DivergenceSignal]
    public let trajectory: [RegimeTrajectoryPoint]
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
        self.evaluatedAt = evaluatedAt
    }
}

