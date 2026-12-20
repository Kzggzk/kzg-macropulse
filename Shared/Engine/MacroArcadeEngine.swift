import Foundation

public enum CallDirection: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case higher
    case flat
    case lower

    public var id: String { rawValue }

    public var symbol: String {
        switch self {
        case .higher:
            return "↑"
        case .flat:
            return "→"
        case .lower:
            return "↓"
        }
    }

    public func label(isChinese: Bool) -> String {
        switch self {
        case .higher:
            return isChinese ? "走高" : "Higher"
        case .flat:
            return isChinese ? "横盘" : "Flat"
        case .lower:
            return isChinese ? "走低" : "Lower"
        }
    }
}

public enum CallGrade: String, Codable, Hashable, Sendable {
    case pending
    case hit
    case miss

    public func label(isChinese: Bool) -> String {
        switch self {
        case .pending:
            return isChinese ? "待验证" : "Pending"
        case .hit:
            return isChinese ? "命中" : "Hit"
        case .miss:
            return isChinese ? "偏差" : "Miss"
        }
    }
}

public struct MacroPredictionCall: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let dayKey: String
    public let asset: MacroAssetID
    public var direction: CallDirection
    public var entryPrice: Double
    public var exitPrice: Double?
    public var grade: CallGrade
    public var note: String
    public var createdAt: Date

    public init(
        id: String,
        dayKey: String,
        asset: MacroAssetID,
        direction: CallDirection,
        entryPrice: Double,
        exitPrice: Double? = nil,
        grade: CallGrade = .pending,
        note: String = "",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.dayKey = dayKey
        self.asset = asset
        self.direction = direction
        self.entryPrice = entryPrice
        self.exitPrice = exitPrice
        self.grade = grade
        self.note = note
        self.createdAt = createdAt
    }

    /// Realized percentage change from `entryPrice` to `exitPrice` once graded.
    public var realizedChangePercent: Double? {
        guard let exitPrice,
              entryPrice.isFinite,
              exitPrice.isFinite,
              entryPrice > 1e-9 else {
            return nil
        }
        let pct = ((exitPrice - entryPrice) / entryPrice) * 100.0
        return pct.isFinite ? pct : nil
    }
}

public struct MacroQuizQuestion: Identifiable, Hashable, Sendable {
    public let id: String
    public let year: String
    public let clueBadge: String
    public let clueEN: String
    public let clueZH: String
    public let optionsEN: [String]
    public let optionsZH: [String]
    public let correctIndex: Int
    public let winningHedge: MacroAssetID
    public let explanationEN: String
    public let explanationZH: String
    public let rateBps: Double
    public let oilPct: Double
    public let vixPts: Double
    public let dxyPct: Double

    public init(
        id: String,
        year: String,
        clueBadge: String,
        clueEN: String,
        clueZH: String,
        optionsEN: [String],
        optionsZH: [String],
        correctIndex: Int,
        winningHedge: MacroAssetID,
        explanationEN: String,
        explanationZH: String,
        rateBps: Double,
        oilPct: Double,
        vixPts: Double,
        dxyPct: Double
    ) {
        self.id = id
        self.year = year
        self.clueBadge = clueBadge
        self.clueEN = clueEN
        self.clueZH = clueZH
        self.optionsEN = optionsEN
        self.optionsZH = optionsZH
        self.correctIndex = correctIndex
        self.winningHedge = winningHedge
        self.explanationEN = explanationEN
        self.explanationZH = explanationZH
        self.rateBps = rateBps
        self.oilPct = oilPct
        self.vixPts = vixPts
        self.dxyPct = dxyPct
    }

    public func clue(isChinese: Bool) -> String {
        isChinese ? clueZH : clueEN
    }

    public func options(isChinese: Bool) -> [String] {
        isChinese ? optionsZH : optionsEN
    }

    public func explanation(isChinese: Bool) -> String {
        isChinese ? explanationZH : explanationEN
    }
}

public struct MasteryMedal: Identifiable, Hashable, Sendable {
    public let id: String
    public let iconName: String
    public let titleEN: String
    public let titleZH: String
    public let requirementEN: String
    public let requirementZH: String
    public let isUnlocked: Bool

    public init(
        id: String,
        iconName: String,
        titleEN: String,
        titleZH: String,
        requirementEN: String,
        requirementZH: String,
        isUnlocked: Bool
    ) {
        self.id = id
        self.iconName = iconName
        self.titleEN = titleEN
        self.titleZH = titleZH
        self.requirementEN = requirementEN
        self.requirementZH = requirementZH
        self.isUnlocked = isUnlocked
    }

    public func title(isChinese: Bool) -> String {
        isChinese ? titleZH : titleEN
    }

    public func requirement(isChinese: Bool) -> String {
        isChinese ? requirementZH : requirementEN
    }
}

public struct MacroArcadeState: Codable, Hashable, Sendable {
    public var calls: [MacroPredictionCall]
    public var solvedQuizIDs: Set<String>
    public var quizAttempts: Int
    public var quizCorrect: Int
    public var ritualCheckInDays: [String]
    public var currentStreak: Int
    public var bestStreak: Int
    public var xp: Int
    public var stressRunsLogged: Int
    public var yieldCurveVisits: Int
    public var pdfExportsLogged: Int

    public static let empty = MacroArcadeState(
        calls: [],
        solvedQuizIDs: [],
        quizAttempts: 0,
        quizCorrect: 0,
        ritualCheckInDays: [],
        currentStreak: 0,
        bestStreak: 0,
        xp: 0,
        stressRunsLogged: 0,
        yieldCurveVisits: 0,
        pdfExportsLogged: 0
    )

    public init(
        calls: [MacroPredictionCall] = [],
        solvedQuizIDs: Set<String> = [],
        quizAttempts: Int = 0,
        quizCorrect: Int = 0,
        ritualCheckInDays: [String] = [],
        currentStreak: Int = 0,
        bestStreak: Int = 0,
        xp: Int = 0,
        stressRunsLogged: Int = 0,
        yieldCurveVisits: Int = 0,
        pdfExportsLogged: Int = 0
    ) {
        self.calls = calls
        self.solvedQuizIDs = solvedQuizIDs
        self.quizAttempts = max(0, quizAttempts)
        self.quizCorrect = max(0, quizCorrect)
        self.ritualCheckInDays = ritualCheckInDays
        self.currentStreak = max(0, currentStreak)
        self.bestStreak = max(0, bestStreak)
        self.xp = max(0, xp)
        self.stressRunsLogged = max(0, stressRunsLogged)
        self.yieldCurveVisits = max(0, yieldCurveVisits)
        self.pdfExportsLogged = max(0, pdfExportsLogged)
    }

    private enum CodingKeys: String, CodingKey {
        case calls
        case solvedQuizIDs
        case quizAttempts
        case quizCorrect
        case ritualCheckInDays
        case currentStreak
        case bestStreak
        case xp
        case stressRunsLogged
        case yieldCurveVisits
        case pdfExportsLogged
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.calls = try container.decodeIfPresent([MacroPredictionCall].self, forKey: .calls) ?? []
        self.solvedQuizIDs = try container.decodeIfPresent(Set<String>.self, forKey: .solvedQuizIDs) ?? []
        self.quizAttempts = max(0, try container.decodeIfPresent(Int.self, forKey: .quizAttempts) ?? 0)
        self.quizCorrect = max(0, try container.decodeIfPresent(Int.self, forKey: .quizCorrect) ?? 0)
        self.ritualCheckInDays = try container.decodeIfPresent([String].self, forKey: .ritualCheckInDays) ?? []
        self.currentStreak = max(0, try container.decodeIfPresent(Int.self, forKey: .currentStreak) ?? 0)
        self.bestStreak = max(0, try container.decodeIfPresent(Int.self, forKey: .bestStreak) ?? 0)
        self.xp = max(0, try container.decodeIfPresent(Int.self, forKey: .xp) ?? 0)
        self.stressRunsLogged = max(0, try container.decodeIfPresent(Int.self, forKey: .stressRunsLogged) ?? 0)
        self.yieldCurveVisits = max(0, try container.decodeIfPresent(Int.self, forKey: .yieldCurveVisits) ?? 0)
        self.pdfExportsLogged = max(0, try container.decodeIfPresent(Int.self, forKey: .pdfExportsLogged) ?? 0)
    }
}

public struct MasteryRank: Hashable, Sendable {
    public let level: Int
    public let titleEN: String
    public let titleZH: String
    public let minXP: Int
    public let nextXP: Int?

    public init(
        level: Int,
        titleEN: String,
        titleZH: String,
        minXP: Int,
        nextXP: Int?
    ) {
        self.level = level
        self.titleEN = titleEN
        self.titleZH = titleZH
        self.minXP = minXP
        self.nextXP = nextXP
    }

    public func title(isChinese: Bool) -> String {
        isChinese ? titleZH : titleEN
    }

    /// Fractional progress within the current rank band, clamped to `0.0...1.0`.
    public func progress(for xp: Int) -> Double {
        guard let nextXP, nextXP > minXP else { return 1.0 }
        let ratio = Double(xp - minXP) / Double(nextXP - minXP)
        return min(max(ratio, 0.0), 1.0)
    }
}

/// Pure, Foundation-only educational macro forecasting & historical knowledge quiz engine.
/// Strictly educational: tracks directional learning calls, quiz mastery, and daily briefing cadence.
public enum MacroArcadeEngine: Sendable {
    public static let callSubmitXP = 15
    public static let callHitXP = 30
    public static let quizFirstSolveXP = 40
    public static let ritualCheckInXP = 25
    public static let flatBandPercent = 0.35

    private static let maxStoredCalls = 180
    private static let maxStoredCheckInDays = 365
    private static let maxNoteLength = 160
    private static let secondsPerDay: TimeInterval = 86_400

    public static let featuredAssetPool: [MacroAssetID] = [
        .us10y, .gold, .btc,
        .ndx, .usdjpy, .wti,
        .nvda, .silver, .dxy
    ]

    public static let allRanks: [MasteryRank] = [
        MasteryRank(level: 1, titleEN: "Desk Observer", titleZH: "研策观察员", minXP: 0, nextXP: 100),
        MasteryRank(level: 2, titleEN: "Tape Reader", titleZH: "盘面研读员", minXP: 100, nextXP: 250),
        MasteryRank(level: 3, titleEN: "Macro Analyst", titleZH: "宏观研究员", minXP: 250, nextXP: 450),
        MasteryRank(level: 4, titleEN: "Cross-Asset Associate", titleZH: "跨资产协理", minXP: 450, nextXP: 700),
        MasteryRank(level: 5, titleEN: "Rates & FX Strategist", titleZH: "利率外汇策略师", minXP: 700, nextXP: 1_000),
        MasteryRank(level: 6, titleEN: "Regime Director", titleZH: "象限周期总监", minXP: 1_000, nextXP: 1_400),
        MasteryRank(level: 7, titleEN: "Chief Macro Fellow", titleZH: "首席宏观学者", minXP: 1_400, nextXP: 1_900),
        MasteryRank(level: 8, titleEN: "Sovereign Desk", titleZH: "主权研策席", minXP: 1_900, nextXP: nil)
    ]

    /// Twelve handcrafted historical cross-asset episodes with blind shock clues calibrated
    /// inside the Stress Lab factor bounds (`rateBps` -150...150, `oilPct` -40...60, `vixPts` -10...35, `dxyPct` -10...10).
    public static let quizBank: [MacroQuizQuestion] = [
        MacroQuizQuestion(
            id: "quiz_1998_ltcm",
            year: "1998",
            clueBadge: "10Y -85bp · VIX +24",
            clueEN: "A sovereign debt moratorium triggered a rapid unwind at a highly leveraged relative-value bond fund. Credit spreads widened sharply while on-the-run US Treasuries drew intense safety bids.",
            clueZH: "某新兴市场主权债违约引发一家高杠杆相对价值债券基金连环平仓。信用利差急剧走阔，新发美国国债迎来猛烈避险买盘。",
            optionsEN: [
                "1994 Bond Sell-Off",
                "1998 LTCM Crisis",
                "2008 Global Financial Crisis",
                "2013 Taper Tantrum"
            ],
            optionsZH: [
                "1994 债市抛售潮",
                "1998 长期资本危机",
                "2008 全球金融危机",
                "2013 缩减恐慌"
            ],
            correctIndex: 1,
            winningHedge: .tlt,
            explanationEN: "In August to October 1998, Russia's default broke historical convergence assumptions at Long-Term Capital Management. Long-duration Treasuries rallied as yields plunged and the Fed eased three times.",
            explanationZH: "1998 年 8 至 10 月，俄罗斯债务违约打破了长期资本管理公司（LTCM）的利差收敛模型。美债收益率大幅回落，长久期国债成为核心避险缓冲，美联储随后连续三次降息。",
            rateBps: -85,
            oilPct: -18,
            vixPts: 24,
            dxyPct: -4.5
        ),
        MacroQuizQuestion(
            id: "quiz_2000_dotcom",
            year: "2000",
            clueBadge: "DXY +6.5% · 10Y -110bp",
            clueEN: "High-multiple technology equities entered a multi-quarter valuation unwind after policy tightening. The US dollar stayed firm while long Treasury yields steadily compressed as capex cooled.",
            clueZH: "货币紧缩后，高估值科技板块步入持续多个季度的估值出清。随着资本开支降温，美元保持坚挺，长端美债收益率稳步下行。",
            optionsEN: [
                "2000 Dot-Com Unwind",
                "2018 Volmageddon",
                "2022 Inflation Shock",
                "2015 Yuan Fixing Reform"
            ],
            optionsZH: [
                "2000 互联网泡沫出清",
                "2018 波动率冲击",
                "2022 全球通胀冲击",
                "2015 人民币汇改波动"
            ],
            correctIndex: 0,
            winningHedge: .tlt,
            explanationEN: "Starting in March 2000, the Nasdaq unwound years of elevated multiple expansion. Unlike an inflationary shock, disinflationary growth cooling let long-duration Treasuries cushion equity drawdowns.",
            explanationZH: "2000 年 3 月起，纳斯达克开启长达数年的估值回归。与通胀型冲击不同，增长降温与温和通胀使长久期美债有效缓冲了权益回撤。",
            rateBps: -110,
            oilPct: -12,
            vixPts: 14,
            dxyPct: 6.5
        ),
        MacroQuizQuestion(
            id: "quiz_2008_gfc",
            year: "2008",
            clueBadge: "WTI -40% · VIX +35",
            clueEN: "Interbank funding froze following a major investment-bank collapse. Crude oil plunged, implied volatility surged to historic extremes, and global deleveraging drove an intense rush into US dollar liquidity.",
            clueZH: "一家大型投行倒闭后银行间融资冻结。原油暴跌，隐含波动率飙升至历史高位，全球跨资产去杠杆触发剧烈的美元现金回补潮。",
            optionsEN: [
                "2011 Euro Debt Crisis",
                "2023 Regional Bank Stress",
                "2008 Global Financial Crisis",
                "1998 LTCM Crisis"
            ],
            optionsZH: [
                "2011 欧债危机",
                "2023 区域银行风波",
                "2008 全球金融危机",
                "1998 长期资本危机"
            ],
            correctIndex: 2,
            winningHedge: .dxy,
            explanationEN: "Autumn 2008 showcased a classic systemic dollar squeeze. Commodities and non-USD currencies sold off together as institutions liquidated assets to meet offshore USD funding obligations.",
            explanationZH: "2008 年秋季是典型的系统性美元荒样本。机构为弥补离岸美元融资缺口被迫抛售各类资产，大宗商品与非美货币同步承压，美元指数与美债凸显防御属性。",
            rateBps: -140,
            oilPct: -40,
            vixPts: 35,
            dxyPct: 9.5
        ),
        MacroQuizQuestion(
            id: "quiz_2011_euro",
            year: "2011",
            clueBadge: "10Y -105bp · DXY +7.0%",
            clueEN: "Peripheral sovereign bond yields spiked across a major currency union alongside a US credit-rating downgrade. Safe-haven demand drove US 10Y yields sharply lower while bullion climbed to fresh highs.",
            clueZH: "某主要货币联盟外围国债收益率飙升，叠加美国主权信用评级下调。避险买盘压低 10 年美债收益率，黄金同步刷新阶段高点。",
            optionsEN: [
                "2013 Taper Tantrum",
                "2025 Tariff Shock",
                "2000 Dot-Com Unwind",
                "2011 Euro Debt Crisis"
            ],
            optionsZH: [
                "2013 缩减恐慌",
                "2025 关税冲击",
                "2000 互联网泡沫出清",
                "2011 欧债危机"
            ],
            correctIndex: 3,
            winningHedge: .gold,
            explanationEN: "In August 2011, eurozone sovereign stress collided with the S&P downgrade of US debt. Falling real yields and fiscal credibility concerns pushed gold near 1,900 USD/oz while 10Y yields slipped below 2%.",
            explanationZH: "2011 年 8 月，欧元区主权债压力与标普下调美国评级共振。实际利率下行叠加财政信用担忧，推动黄金冲上约 1,900 美元/盎司，10 年美债收益率跌破 2%。",
            rateBps: -105,
            oilPct: -16,
            vixPts: 26,
            dxyPct: 7.0
        ),
        MacroQuizQuestion(
            id: "quiz_2013_taper",
            year: "2013",
            clueBadge: "10Y +115bp · VIX +6",
            clueEN: "A single central-bank hint about slowing bond purchases sent long Treasury yields jumping more than 100 bps in months. Emerging-market currencies and long bonds weakened while US equities stayed relatively resilient.",
            clueZH: "央行一句放缓购债节奏的暗示，令长端美债收益率在数月内跳升逾百个基点。新兴市场货币与长债普遍承压，美股大盘则展现相对韧性。",
            optionsEN: [
                "2022 Inflation Shock",
                "2013 Taper Tantrum",
                "2018 Volmageddon",
                "2024 Yen Carry Unwind"
            ],
            optionsZH: [
                "2022 全球通胀冲击",
                "2013 缩减恐慌",
                "2018 波动率冲击",
                "2024 日元套息平仓"
            ],
            correctIndex: 1,
            winningHedge: .us3m,
            explanationEN: "In May 2013, Federal Reserve guidance on tapering QE triggered rapid duration repricing without a broad growth recession. Short-duration Treasury bills sidestepped the sharp drawdown in long bonds.",
            explanationZH: "2013 年 5 月，美联储释放缩减 QE 信号引发快速久期重定价，但并未伴随经济衰退。短端国库券有效规避了超长债的估值回撤。",
            rateBps: 115,
            oilPct: 6,
            vixPts: 6,
            dxyPct: 2.5
        ),
        MacroQuizQuestion(
            id: "quiz_2015_china_deval",
            year: "2015",
            clueBadge: "WTI -22% · VIX +22",
            clueEN: "An unexpected shift in a major Asian currency's daily reference fixing sparked global deflationary worries. Industrial metals and crude oil slumped, equity volatility doubled, and the US dollar slipped slightly.",
            clueZH: "某主要亚洲货币每日中间价定价机制突发调整，引发全球通缩担忧。工业金属与原油下挫，股市波动率翻倍，美元指数反而小幅回落。",
            optionsEN: [
                "2024 Yen Carry Unwind",
                "2020 COVID Liquidity Freeze",
                "2015 Yuan Fixing Reform",
                "2011 Euro Debt Crisis"
            ],
            optionsZH: [
                "2024 日元套息平仓",
                "2020 疫情流动性冻结",
                "2015 人民币汇改波动",
                "2011 欧债危机"
            ],
            correctIndex: 2,
            winningHedge: .gold,
            explanationEN: "In August 2015, the PBOC adjusted the USD/CNY midpoint mechanism toward a more market-based formula. Markets briefly repriced global growth lower and delayed Fed liftoff expectations, lifting gold.",
            explanationZH: "2015 年 8 月，央行完善人民币汇率中间价市场化报价机制。市场短暂下调全球增长预期并推迟美联储加息定价，黄金与低息融资货币获得避险支撑。",
            rateBps: -25,
            oilPct: -22,
            vixPts: 22,
            dxyPct: -1.8
        ),
        MacroQuizQuestion(
            id: "quiz_2018_volmageddon",
            year: "2018",
            clueBadge: "VIX +24 · 10Y +18bp",
            clueEN: "After a remarkably calm year, a firmer wage-growth print nudged yields higher and triggered forced rebalancing across crowded inverse-volatility products. Implied volatility more than doubled in a single afternoon.",
            clueZH: "在经历极度平静的一年后，一份偏强的薪资增速数据推高利率，并引爆拥挤的反向波动率产品被动调仓。隐含波动率在单个交易日下午翻倍飙升。",
            optionsEN: [
                "2018 Volmageddon",
                "2023 Regional Bank Stress",
                "1998 LTCM Crisis",
                "2013 Taper Tantrum"
            ],
            optionsZH: [
                "2018 波动率冲击",
                "2023 区域银行风波",
                "1998 长期资本危机",
                "2013 缩减恐慌"
            ],
            correctIndex: 0,
            winningHedge: .vix,
            explanationEN: "On February 5, 2018, mechanical VIX-futures buying by short-volatility products created a sharp feedback loop despite modest moves in oil and FX, illustrating how positioning structure amplifies macro surprises.",
            explanationZH: "2018 年 2 月 5 日，尽管原油与汇率波动温和，反向波动率产品的机械式追买 VIX 期货形成剧烈负反馈，凸显了拥挤仓位结构对微小宏观意外的放大效应。",
            rateBps: 18,
            oilPct: -7,
            vixPts: 24,
            dxyPct: 1.4
        ),
        MacroQuizQuestion(
            id: "quiz_2020_covid",
            year: "2020",
            clueBadge: "10Y -95bp · VIX +35",
            clueEN: "Simultaneous global mobility lockdowns halted travel and industrial activity overnight. Even safe assets swung wildly during a brief dash for cash before emergency central-bank liquidity stabilized markets.",
            clueZH: "全球同步封控令航空出行与工业活动骤然停摆。在央行紧急注入流动性稳住市场前，短暂的现金挤兑甚至导致传统避险资产剧烈震荡。",
            optionsEN: [
                "2008 Global Financial Crisis",
                "2015 Yuan Fixing Reform",
                "2025 Tariff Shock",
                "2020 COVID Liquidity Freeze"
            ],
            optionsZH: [
                "2008 全球金融危机",
                "2015 人民币汇改波动",
                "2025 关税冲击",
                "2020 疫情流动性冻结"
            ],
            correctIndex: 3,
            winningHedge: .tlt,
            explanationEN: "In February to March 2020, VIX closed above 82 and crude collapsed as demand vanished. Long Treasuries surged into the panic before the Fed lowered policy rates to zero and launched unlimited asset purchases.",
            explanationZH: "2020 年 2 至 3 月，需求骤降令 VIX 收盘突破 82、原油大幅下挫。长久期美债在恐慌初期显著走强，随后美联储将政策利率降至零并启动无限量资产购买。",
            rateBps: -95,
            oilPct: -40,
            vixPts: 35,
            dxyPct: 8.2
        ),
        MacroQuizQuestion(
            id: "quiz_2022_inflation",
            year: "2022",
            clueBadge: "10Y +150bp · WTI +48%",
            clueEN: "Four-decade-high consumer inflation and an energy supply shock forced synchronized global rate hikes. Both equities and traditional long-duration bonds fell sharply together, weakening the classic diversification cushion.",
            clueZH: "创四十年新高的通胀叠加能源供给冲击，迫使全球央行同步激进加息。股票与传统长久期债券罕见同步深跌，经典的股债负相关缓冲明显失效。",
            optionsEN: [
                "2013 Taper Tantrum",
                "2000 Dot-Com Unwind",
                "2022 Global Inflation Shock",
                "2023 Regional Bank Stress"
            ],
            optionsZH: [
                "2013 缩减恐慌",
                "2000 互联网泡沫出清",
                "2022 全球通胀冲击",
                "2023 区域银行风波"
            ],
            correctIndex: 2,
            winningHedge: .wti,
            explanationEN: "Across 2022, aggressive Fed tightening pushed 10Y yields and DXY sharply higher while energy commodities surged. Real-asset inflation benchmarks and short-term bills outpaced traditional long-duration mixes.",
            explanationZH: "2022 年全年，美联储激进加息推高 10 年美债收益率与美元指数，能源大宗商品同步飙升。实物通胀基准与短期国库券显著跑赢传统长久期组合。",
            rateBps: 150,
            oilPct: 48,
            vixPts: 14,
            dxyPct: 10.0
        ),
        MacroQuizQuestion(
            id: "quiz_2023_svb",
            year: "2023",
            clueBadge: "10Y -58bp · DXY -2.2%",
            clueEN: "Rapid deposit outflows at a major tech-focused lender exposed unrealized losses on long-term bond holdings. Front-end and 10Y yields plunged in days, easing the dollar while lifting bullion and mega-cap growth.",
            clueZH: "一家服务科技行业的大型银行遭遇快速存款外流，暴露了其长债组合的未实现浮亏。短端与 10 年美债收益率数日内骤跌，美元走软，黄金与龙头科技反弹。",
            optionsEN: [
                "2023 Regional Bank Stress",
                "2008 Global Financial Crisis",
                "2024 Yen Carry Unwind",
                "2011 Euro Debt Crisis"
            ],
            optionsZH: [
                "2023 区域银行风波",
                "2008 全球金融危机",
                "2024 日元套息平仓",
                "2011 欧债危机"
            ],
            correctIndex: 0,
            winningHedge: .gold,
            explanationEN: "In March 2023, Silicon Valley Bank's failure triggered a steep drop in yields as markets priced an earlier end to tightening. Targeted liquidity facilities contained contagion while gold rallied on falling real rates.",
            explanationZH: "2023 年 3 月，硅谷银行风波令市场迅速定价紧缩周期提前见顶，美债收益率急挫。定向流动性工具迅速阻断传染，黄金借实际利率回落稳步走强。",
            rateBps: -58,
            oilPct: -11,
            vixPts: 10,
            dxyPct: -2.2
        ),
        MacroQuizQuestion(
            id: "quiz_2024_yen_carry",
            year: "2024",
            clueBadge: "VIX +28 · 10Y -42bp",
            clueEN: "A surprise policy-rate hike in Tokyo collided with a softer US payroll report. A major low-yielding funding currency surged rapidly, triggering a one-day double-digit drop in Tokyo equities and broad tech deleveraging.",
            clueZH: "东京央行意外加息与偏弱的美国非农就业报告正面相撞。主要低息融资货币急剧升值，触发东京股市单日两位数重挫及全球科技与高弹性资产去杠杆。",
            optionsEN: [
                "2018 Volmageddon",
                "2024 Yen Carry Unwind",
                "2015 Yuan Fixing Reform",
                "2025 Tariff Shock"
            ],
            optionsZH: [
                "2018 波动率冲击",
                "2024 日元套息平仓",
                "2015 人民币汇改波动",
                "2025 关税冲击"
            ],
            correctIndex: 1,
            winningHedge: .tlt,
            explanationEN: "In early August 2024, compressing US-Japan rate differentials forced rapid unwinding of crowded yen-funded positions. Nikkei 225 logged its steepest single-day drop since 1987 while US Treasuries and the yen rallied.",
            explanationZH: "2024 年 8 月初，美日利差迅速收窄迫使拥挤的日元套息仓位集中平仓。日经 225 创下 1987 年以来最大单日跌幅，美国国债与日元同步走强。",
            rateBps: -42,
            oilPct: -8,
            vixPts: 28,
            dxyPct: -2.6
        ),
        MacroQuizQuestion(
            id: "quiz_2025_tariff",
            year: "2025",
            clueBadge: "VIX +27 · WTI -17%",
            clueEN: "Sweeping import duties exceeded consensus forecasts, raising simultaneous worries about slower global trade and higher goods costs. Equities and crude tumbled while the US dollar unusually weakened alongside them.",
            clueZH: "全面且超出市场预期的进口关税方案落地，同时引发全球贸易放缓与商品成本上升的双重担忧。股市与原油重挫，美元指数也罕见地与美股同步走弱。",
            optionsEN: [
                "2022 Global Inflation Shock",
                "2020 COVID Liquidity Freeze",
                "2011 Euro Debt Crisis",
                "2025 Tariff Shock"
            ],
            optionsZH: [
                "2022 全球通胀冲击",
                "2020 疫情流动性冻结",
                "2011 欧债危机",
                "2025 关税冲击"
            ],
            correctIndex: 3,
            winningHedge: .gold,
            explanationEN: "In April 2025, broad reciprocal tariff announcements sparked stagflationary uncertainty across global supply chains. With both growth expectations and the dollar under pressure, gold stood out as a resilient reserve hedge.",
            explanationZH: "2025 年 4 月，大范围对等关税宣布引发全球供应链滞胀式不确定性。在增长预期与美元指数双双承压的环境下，黄金作为独立储备对冲资产表现突出。",
            rateBps: -30,
            oilPct: -17,
            vixPts: 27,
            dxyPct: -3.2
        )
    ]

    /// Canonical UTC calendar day key (`YYYY-MM-DD`) delegated to `RegimeHistoryStore`.
    public static func dayKey(for date: Date = Date()) -> String {
        RegimeHistoryStore.dayKey(for: date)
    }

    /// Returns whether the user has already recorded today's UTC Morning Ritual check-in.
    public static func hasCheckedInToday(now: Date = Date(), state: MacroArcadeState) -> Bool {
        state.ritualCheckInDays.contains(dayKey(for: now))
    }

    /// Deterministic 3-asset daily rotation across `featuredAssetPool` (3 disjoint tiers of 3).
    /// Covers all 9 assets across every 3 consecutive UTC days with zero duplicate picks.
    public static func dailyFeaturedAssets(for dayKey: String) -> [MacroAssetID] {
        let pool = featuredAssetPool
        guard pool.count == 9 else {
            return Array(pool.prefix(3))
        }

        let seed: Int
        if let date = utcDate(from: dayKey) {
            seed = MacroFormatting.safeInt(floor(date.timeIntervalSince1970 / secondsPerDay), fallback: 0, min: -10_000_000, max: 10_000_000)
        } else {
            var hash: UInt64 = 14_695_981_039_346_656_037
            for byte in dayKey.utf8 {
                hash ^= UInt64(byte)
                hash = hash &* 1_099_511_628_211
            }
            seed = Int(hash % 1_000_000)
        }

        let base = ((seed % 3) + 3) % 3
        let floorCycle = seed >= 0 ? (seed / 3) : ((seed - 2) / 3)
        let offset = ((floorCycle % 3) + 3) % 3

        let idx0 = base
        let idx1 = 3 + ((base + offset) % 3)
        let idx2 = 6 + ((base + offset * 2) % 3)
        return [pool[idx0], pool[idx1], pool[idx2]]
    }

    /// Upserts an educational directional call for `(todayUTC, asset)`.
    /// Awards `+15 XP` when creating a new daily call (updating an existing call preserves XP).
    public static func submitCall(
        asset: MacroAssetID,
        direction: CallDirection,
        entryPrice: Double,
        note: String = "",
        now: Date = Date(),
        state: MacroArcadeState
    ) -> MacroArcadeState {
        let key = dayKey(for: now)
        let safeEntry = (entryPrice.isFinite && entryPrice > 0.0) ? entryPrice : asset.fallbackPrice
        let trimmedNote = String(note.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxNoteLength))

        var updated = state
        if let existingIndex = updated.calls.firstIndex(where: { $0.dayKey == key && $0.asset == asset }) {
            guard updated.calls[existingIndex].grade == .pending else {
                return updated
            }
            updated.calls[existingIndex].direction = direction
            updated.calls[existingIndex].entryPrice = safeEntry
            updated.calls[existingIndex].note = trimmedNote
            updated.calls[existingIndex].createdAt = now
        } else {
            let call = MacroPredictionCall(
                id: "\(key)_\(asset.rawValue)",
                dayKey: key,
                asset: asset,
                direction: direction,
                entryPrice: safeEntry,
                exitPrice: nil,
                grade: .pending,
                note: trimmedNote,
                createdAt: now
            )
            updated.calls.insert(call, at: 0)
            updated.xp += callSubmitXP
        }

        updated.calls.sort { lhs, rhs in
            if lhs.dayKey != rhs.dayKey {
                return lhs.dayKey > rhs.dayKey
            }
            if lhs.createdAt != rhs.createdAt {
                return lhs.createdAt > rhs.createdAt
            }
            return lhs.id < rhs.id
        }
        if updated.calls.count > maxStoredCalls {
            updated.calls = Array(updated.calls.prefix(maxStoredCalls))
        }
        return updated
    }

    /// Grades any `.pending` call whose `dayKey < todayKey` using current snapshot prices.
    /// `flat` hits if `|pct| <= 0.35%`, `higher` if `pct > 0.35%`, `lower` if `pct < -0.35%`.
    /// Awards `+30 XP` per newly graded `.hit` call. Idempotent across repeated invocations.
    public static func gradePendingCalls(
        snapshot: MarketSnapshot,
        now: Date = Date(),
        state: MacroArcadeState
    ) -> MacroArcadeState {
        let todayKey = dayKey(for: now)
        var updated = state

        for index in updated.calls.indices {
            guard updated.calls[index].grade == .pending,
                  updated.calls[index].dayKey < todayKey else {
                continue
            }
            let asset = updated.calls[index].asset
            let entry = updated.calls[index].entryPrice
            guard let quote = snapshot.quote(for: asset),
                  quote.price.isFinite,
                  quote.price > 0.0,
                  entry.isFinite,
                  entry > 1e-9 else {
                continue
            }

            let pct = ((quote.price - entry) / entry) * 100.0
            guard pct.isFinite else { continue }

            let isHit: Bool
            switch updated.calls[index].direction {
            case .flat:
                isHit = abs(pct) <= flatBandPercent
            case .higher:
                isHit = pct > flatBandPercent
            case .lower:
                isHit = pct < -flatBandPercent
            }

            updated.calls[index].exitPrice = quote.price
            if isHit {
                updated.calls[index].grade = .hit
                updated.xp += callHitXP
            } else {
                updated.calls[index].grade = .miss
            }
        }

        return updated
    }

    /// Records a Time Machine quiz response. Awards `+40 XP` on the first correct solve per question.
    public static func recordQuizAnswer(
        questionID: String,
        selectedIndex: Int,
        state: MacroArcadeState
    ) -> (updated: MacroArcadeState, isCorrect: Bool) {
        guard let question = quizBank.first(where: { $0.id == questionID }) else {
            return (updated: state, isCorrect: false)
        }
        let optionCount = min(question.optionsEN.count, question.optionsZH.count)
        let isCorrect = selectedIndex >= 0 && selectedIndex < optionCount && selectedIndex == question.correctIndex

        var updated = state
        updated.quizAttempts += 1
        if isCorrect {
            updated.quizCorrect += 1
            if updated.solvedQuizIDs.insert(questionID).inserted {
                updated.xp += quizFirstSolveXP
            }
        }
        return (updated: updated, isCorrect: isCorrect)
    }

    /// Records the user's daily Morning Ritual check-in across consecutive UTC calendar days.
    /// Awards `+25 XP` once per UTC day and updates `currentStreak` and `bestStreak`.
    public static func recordRitualCheckIn(
        now: Date = Date(),
        state: MacroArcadeState
    ) -> MacroArcadeState {
        let todayKey = dayKey(for: now)
        var daySet = Set(state.ritualCheckInDays)
        guard daySet.insert(todayKey).inserted else {
            return state
        }

        var updated = state
        updated.xp += ritualCheckInXP

        let sortedDays = daySet.sorted()
        if sortedDays.count > maxStoredCheckInDays {
            updated.ritualCheckInDays = Array(sortedDays.suffix(maxStoredCheckInDays))
        } else {
            updated.ritualCheckInDays = sortedDays
        }

        let calendar = utcCalendar()
        var streak = 1
        if var cursor = utcDate(from: todayKey) {
            var steps = 0
            while steps <= daySet.count {
                steps += 1
                guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else {
                    break
                }
                let prevKey = dayKey(for: previous)
                if daySet.contains(prevKey) {
                    streak += 1
                    cursor = previous
                } else {
                    break
                }
            }
        }

        updated.currentStreak = streak
        updated.bestStreak = max(updated.bestStreak, streak)
        return updated
    }

    /// Increments the Stress Lab simulation counter toward the `Stress Architect` mastery medal.
    public static func recordStressRun(state: MacroArcadeState) -> MacroArcadeState {
        var updated = state
        updated.stressRunsLogged = min(max(updated.stressRunsLogged, 0) + 1, 9999)
        return updated
    }

    /// Increments the PDF monograph export counter toward the `Briefing Publisher` mastery medal.
    public static func recordPDFExport(state: MacroArcadeState) -> MacroArcadeState {
        var updated = state
        updated.pdfExportsLogged = min(max(updated.pdfExportsLogged, 0) + 1, 9999)
        return updated
    }

    /// Maps cumulative XP to one of 8 institutional desk ranks (`Desk Observer` -> `Sovereign Desk`).
    public static func rank(for xp: Int) -> MasteryRank {
        let safeXP = max(0, xp)
        if let matched = allRanks.last(where: { safeXP >= $0.minXP }) {
            return matched
        }
        return MasteryRank(level: 1, titleEN: "Desk Observer", titleZH: "研策观察员", minXP: 0, nextXP: 100)
    }

    /// Evaluates the 8 engraved mastery milestones for the supplied arcade state.
    public static func medals(for state: MacroArcadeState) -> [MasteryMedal] {
        let hitCount = state.calls.filter { $0.grade == .hit }.count
        let solvedCount = state.solvedQuizIDs.count
        let totalQuizzes = quizBank.count

        return [
            MasteryMedal(
                id: "medal_first_call",
                iconName: "scope",
                titleEN: "First Thesis",
                titleZH: "首次预判",
                requirementEN: "Log 1 daily directional call",
                requirementZH: "记录 1 次每日方向预判",
                isUnlocked: state.calls.count >= 1
            ),
            MasteryMedal(
                id: "medal_sharp_eye",
                iconName: "target",
                titleEN: "Calibrated Eye",
                titleZH: "精准校准",
                requirementEN: "Reach 3 verified hit calls",
                requirementZH: "累计 3 次每日预判命中",
                isUnlocked: hitCount >= 3
            ),
            MasteryMedal(
                id: "medal_ritual_streak",
                iconName: "flame.fill",
                titleEN: "Morning Cadence",
                titleZH: "晨读节律",
                requirementEN: "Complete a 3-day ritual streak",
                requirementZH: "连续完成 3 天晨间简报",
                isUnlocked: state.bestStreak >= 3
            ),
            MasteryMedal(
                id: "medal_quiz_explorer",
                iconName: "clock.arrow.circlepath",
                titleEN: "Cycle Historian",
                titleZH: "周期史学家",
                requirementEN: "Solve 4 historical crisis quizzes",
                requirementZH: "答对 4 道历史危机盲测",
                isUnlocked: solvedCount >= 4
            ),
            MasteryMedal(
                id: "medal_quiz_master",
                iconName: "crown.fill",
                titleEN: "Archive Scholar",
                titleZH: "危机通识官",
                requirementEN: "Solve all \(totalQuizzes) crisis episodes",
                requirementZH: "答对全部 \(totalQuizzes) 道历史危机盲测",
                isUnlocked: solvedCount >= totalQuizzes
            ),
            MasteryMedal(
                id: "medal_stress_architect",
                iconName: "waveform.path.ecg",
                titleEN: "Stress Architect",
                titleZH: "压测架构师",
                requirementEN: "Run 3 Stress Lab simulations",
                requirementZH: "运行 3 次压力测试模拟",
                isUnlocked: state.stressRunsLogged >= 3
            ),
            MasteryMedal(
                id: "medal_curve_reader",
                iconName: "chart.xyaxis.line",
                titleEN: "Curve Reader",
                titleZH: "曲线解读者",
                requirementEN: "Inspect the US Yield Curve lab",
                requirementZH: "浏览 1 次美债收益率曲线",
                isUnlocked: state.yieldCurveVisits >= 1
            ),
            MasteryMedal(
                id: "medal_monograph_author",
                iconName: "doc.richtext.fill",
                titleEN: "Briefing Publisher",
                titleZH: "研报归档师",
                requirementEN: "Export 1 PDF macro monograph",
                requirementZH: "导出 1 份 PDF 宏观研报",
                isUnlocked: state.pdfExportsLogged >= 1
            )
        ]
    }

    /// Rounded percentage hit rate (`0...100`) across graded directional calls (`.hit` vs `.miss`),
    /// or `nil` when no calls have been graded yet.
    public static func accuracyPercent(for state: MacroArcadeState) -> Int? {
        var hits = 0
        var graded = 0
        for call in state.calls {
            switch call.grade {
            case .hit:
                hits += 1
                graded += 1
            case .miss:
                graded += 1
            case .pending:
                continue
            }
        }
        guard graded > 0 else { return nil }
        let pct = (Double(hits) / Double(graded)) * 100.0
        return MacroFormatting.safeInt(pct.rounded(), fallback: 0, min: 0, max: 100)
    }

    /// Rounded percentage accuracy (`0...100`) across recorded quiz attempts, or `nil` if unattempted.
    public static func quizAccuracyPercent(for state: MacroArcadeState) -> Int? {
        guard state.quizAttempts > 0 else { return nil }
        let clampedCorrect = min(max(state.quizCorrect, 0), state.quizAttempts)
        let pct = (Double(clampedCorrect) / Double(state.quizAttempts)) * 100.0
        return MacroFormatting.safeInt(pct.rounded(), fallback: 0, min: 0, max: 100)
    }

    // MARK: - Private Helpers

    private static func utcCalendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? TimeZone.current
        return calendar
    }

    private static func utcDate(from dayKey: String) -> Date? {
        let parts = dayKey.split(separator: "-")
        guard parts.count == 3,
              let year = Int(parts[0]),
              let month = Int(parts[1]),
              let day = Int(parts[2]),
              (1...9999).contains(year),
              (1...12).contains(month),
              (1...31).contains(day) else {
            return nil
        }
        let calendar = utcCalendar()
        var comps = DateComponents()
        comps.calendar = calendar
        comps.timeZone = calendar.timeZone
        comps.year = year
        comps.month = month
        comps.day = day
        comps.hour = 0
        comps.minute = 0
        comps.second = 0
        guard let date = calendar.date(from: comps) else {
            return nil
        }
        let verified = calendar.dateComponents([.year, .month, .day], from: date)
        guard verified.year == year, verified.month == month, verified.day == day else {
            return nil
        }
        return date
    }
}

public enum MacroArcadeStore: Sendable {
    public static func load(defaults: UserDefaults = .standard) -> MacroArcadeState {
        guard let data = SnapshotStore.loadArcadeData(defaults: defaults) else {
            return .empty
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let decoded = try? decoder.decode(MacroArcadeState.self, from: data) else {
            return .empty
        }
        return decoded
    }

    public static func save(_ state: MacroArcadeState, defaults: UserDefaults = .standard) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(state) else { return }
        SnapshotStore.saveArcadeData(data, defaults: defaults)
    }
}
