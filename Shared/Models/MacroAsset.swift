import Foundation

public enum AssetCategory: String, CaseIterable, Codable, Identifiable, Hashable, Sendable {
    case rates
    case fx
    case volatility
    case commodities
    case equities
    case crypto

    public var id: String { rawValue }

    public var titleEN: String {
        switch self {
        case .rates: return "RATES"
        case .fx: return "FX"
        case .volatility: return "VOL"
        case .commodities: return "CMDTY"
        case .equities: return "EQUITY"
        case .crypto: return "CRYPTO"
        }
    }

    public var titleZH: String {
        switch self {
        case .rates: return "利率"
        case .fx: return "外汇"
        case .volatility: return "波动"
        case .commodities: return "商品"
        case .equities: return "权益"
        case .crypto: return "加密"
        }
    }

    public func title(isChinese: Bool) -> String {
        isChinese ? titleZH : titleEN
    }
}

public enum AssetUnit: String, Codable, Hashable, Sendable {
    case percent
    case usd
    case hkd
    case jpy
    case points
}

public enum MacroAssetID: String, CaseIterable, Codable, Identifiable, Hashable, Sendable {
    case us10y = "^TNX"
    case dxy = "DX-Y.NYB"
    case vix = "^VIX"
    case gold = "GC=F"
    case wti = "CL=F"
    case ndx = "^NDX"
    case sox = "^SOX"
    case btc = "BTC-USD"
    case spx = "^GSPC"
    case hstech = "3033.HK"
    case us3m = "^IRX"
    case hyg = "HYG"
    case copper = "HG=F"
    case usdjpy = "JPY=X"
    case eth = "ETH-USD"
    case tlt = "TLT"

    public var id: String { rawValue }

    public var yahooSymbol: String { rawValue }

    public var shortTicker: String {
        switch self {
        case .us10y: return "US10Y"
        case .dxy: return "DXY"
        case .vix: return "VIX"
        case .gold: return "GOLD"
        case .wti: return "WTI"
        case .ndx: return "NDX"
        case .sox: return "SOX"
        case .btc: return "BTC"
        case .spx: return "SPX"
        case .hstech: return "HSTECH"
        case .us3m: return "US3M"
        case .hyg: return "HYG"
        case .copper: return "COPPER"
        case .usdjpy: return "USDJPY"
        case .eth: return "ETH"
        case .tlt: return "TLT"
        }
    }

    public var englishName: String {
        switch self {
        case .us10y: return "US 10Y Treasury Yield"
        case .dxy: return "US Dollar Index"
        case .vix: return "CBOE Volatility Index"
        case .gold: return "COMEX Gold Futures"
        case .wti: return "WTI Crude Oil"
        case .ndx: return "Nasdaq 100"
        case .sox: return "PHLX Semiconductor"
        case .btc: return "Bitcoin Spot"
        case .spx: return "S&P 500"
        case .hstech: return "Hang Seng Tech ETF"
        case .us3m: return "US 3M T-Bill"
        case .hyg: return "High-Yield Credit"
        case .copper: return "Dr. Copper"
        case .usdjpy: return "USD / JPY Carry"
        case .eth: return "Ethereum"
        case .tlt: return "20Y+ Treasury ETF"
        }
    }

    public var chineseName: String {
        switch self {
        case .us10y: return "美债10年收益率"
        case .dxy: return "美元指数"
        case .vix: return "恐慌指数 VIX"
        case .gold: return "COMEX 黄金期货"
        case .wti: return "WTI 原油期货"
        case .ndx: return "纳斯达克 100"
        case .sox: return "费城半导体指数"
        case .btc: return "比特币现货"
        case .spx: return "标普 500"
        case .hstech: return "恒生科技 ETF"
        case .us3m: return "美债3个月"
        case .hyg: return "高收益信用债"
        case .copper: return "铜博士期货"
        case .usdjpy: return "美元/日元套息"
        case .eth: return "以太坊"
        case .tlt: return "20年+长债ETF"
        }
    }

    /// Concise display label engineered for 2-column Heatmap tiles with zero ellipsis truncation.
    public var compactNameEN: String {
        switch self {
        case .us10y: return "10Y Treasury"
        case .dxy: return "US Dollar"
        case .vix: return "Volatility"
        case .gold: return "Gold Futures"
        case .wti: return "WTI Crude"
        case .ndx: return "Nasdaq 100"
        case .sox: return "PHLX Semis"
        case .btc: return "Bitcoin Spot"
        case .spx: return "S&P 500"
        case .hstech: return "Hang Seng Tech"
        case .us3m: return "3M Bill"
        case .hyg: return "HY Credit"
        case .copper: return "Copper"
        case .usdjpy: return "USD/JPY"
        case .eth: return "Ethereum"
        case .tlt: return "20Y Bond"
        }
    }

    public var compactNameZH: String {
        switch self {
        case .us10y: return "美债10年"
        case .dxy: return "美元指数"
        case .vix: return "恐慌指数"
        case .gold: return "黄金期货"
        case .wti: return "WTI 原油"
        case .ndx: return "纳指 100"
        case .sox: return "费城半导体"
        case .btc: return "比特币现货"
        case .spx: return "标普 500"
        case .hstech: return "恒生科技"
        case .us3m: return "3月美债"
        case .hyg: return "高收益债"
        case .copper: return "铜博士"
        case .usdjpy: return "美元日元"
        case .eth: return "以太坊"
        case .tlt: return "长债TLT"
        }
    }

    public var category: AssetCategory {
        switch self {
        case .us10y, .us3m, .hyg, .tlt: return .rates
        case .dxy, .usdjpy: return .fx
        case .vix: return .volatility
        case .gold, .wti, .copper: return .commodities
        case .ndx, .sox, .spx, .hstech: return .equities
        case .btc, .eth: return .crypto
        }
    }

    public var unit: AssetUnit {
        switch self {
        case .us10y, .us3m: return .percent
        case .gold, .wti, .btc, .hyg, .copper, .eth, .tlt: return .usd
        case .hstech: return .hkd
        case .usdjpy: return .jpy
        case .dxy, .vix, .ndx, .sox, .spx: return .points
        }
    }

    /// Indicates whether rising values generally represent tighter financial conditions or macro stress.
    public var isTighteningIndicator: Bool {
        switch self {
        case .us10y, .us3m, .dxy, .vix, .usdjpy: return true
        default: return false
        }
    }

    public var fallbackPrice: Double {
        switch self {
        case .us10y: return 5.08
        case .dxy: return 105.20
        case .vix: return 20.07
        case .gold: return 3660.10
        case .wti: return 82.39
        case .ndx: return 27610.99
        case .sox: return 10002.29
        case .btc: return 51906.14
        case .spx: return 7405.98
        case .hstech: return 3.38
        case .us3m: return 4.23
        case .hyg: return 76.03
        case .copper: return 5.45
        case .usdjpy: return 161.21
        case .eth: return 1414.59
        case .tlt: return 81.94
        }
    }

    public var fallbackPreviousClose: Double {
        switch self {
        case .us10y: return 4.95
        case .dxy: return 104.85
        case .vix: return 19.42
        case .gold: return 3692.40
        case .wti: return 83.50
        case .ndx: return 27790.20
        case .sox: return 10140.50
        case .btc: return 53120.00
        case .spx: return 7442.10
        case .hstech: return 3.44
        case .us3m: return 4.12
        case .hyg: return 77.35
        case .copper: return 6.27
        case .usdjpy: return 158.71
        case .eth: return 2055.88
        case .tlt: return 80.92
        }
    }

    /// Realistic 22-session Dec-2026 embedded fallback trajectory ending at `fallbackPrice`.
    public var fallback30DCloses: [Double] {
        switch self {
        case .us10y:
            return [4.89, 4.84, 4.86, 4.86, 4.98, 5.00, 5.10, 5.15, 5.12, 5.10, 5.07, 5.05, 4.91, 4.92, 4.90, 4.85, 4.94, 4.92, 4.99, 5.02, 4.95, 5.08]
        case .dxy:
            return [101.51, 101.88, 102.15, 102.40, 102.75, 103.10, 103.42, 103.95, 104.12, 103.88, 104.20, 104.55, 104.10, 103.75, 103.90, 104.18, 104.45, 104.60, 104.84, 105.04, 104.85, 105.20]
        case .vix:
            return [16.61, 16.95, 17.20, 16.80, 17.55, 18.10, 18.90, 19.65, 19.10, 18.40, 17.95, 18.60, 19.30, 18.75, 17.80, 18.15, 18.45, 18.38, 18.46, 19.12, 19.42, 20.07]
        case .gold:
            return [4073.0, 4048.5, 4012.0, 3985.4, 3940.2, 3895.0, 3862.5, 3828.0, 3855.6, 3819.0, 3794.2, 3768.0, 3745.5, 3772.0, 3748.8, 3715.4, 3698.0, 3679.5, 3770.9, 3728.5, 3692.4, 3660.10]
        case .wti:
            return [88.12, 87.65, 86.90, 87.40, 86.25, 85.80, 86.45, 87.10, 86.75, 85.90, 85.15, 84.80, 85.40, 86.10, 86.85, 87.30, 86.99, 85.60, 84.36, 83.90, 83.50, 82.39]
        case .ndx:
            return [28437.2, 28310.5, 28195.0, 28260.4, 28080.1, 27940.8, 27815.6, 27690.0, 27845.2, 27990.5, 28110.3, 27960.4, 27740.0, 27620.8, 27795.4, 27910.2, 27680.5, 27523.8, 27367.6, 27695.0, 27790.2, 27610.99]
        case .sox:
            return [10268.7, 10210.4, 10145.0, 10190.2, 10040.5, 9965.8, 9890.4, 9810.2, 9920.6, 10055.0, 10125.4, 9980.0, 9845.6, 9760.8, 9895.4, 9975.2, 9883.2, 9740.5, 9626.8, 9985.0, 10140.5, 10002.29]
        case .btc:
            return [72450.0, 70820.0, 69150.0, 67890.0, 68400.0, 66120.0, 64500.0, 63200.0, 64950.0, 62800.0, 61150.0, 59800.0, 60450.0, 58900.0, 57400.0, 56850.0, 58200.0, 58868.0, 55420.0, 53890.0, 53120.0, 51906.14]
        case .spx:
            return [7688.6, 7654.2, 7612.8, 7635.0, 7590.4, 7552.1, 7518.6, 7495.2, 7530.4, 7565.8, 7582.0, 7540.5, 7490.2, 7468.0, 7505.6, 7528.4, 7472.1, 7404.2, 7401.3, 7428.5, 7442.1, 7405.98]
        case .hstech:
            return [3.85, 3.81, 3.78, 3.74, 3.71, 3.68, 3.64, 3.61, 3.65, 3.62, 3.58, 3.55, 3.52, 3.56, 3.53, 3.49, 3.47, 3.46, 3.45, 3.42, 3.44, 3.38]
        case .us3m:
            return [4.18, 4.17, 4.19, 4.16, 4.20, 4.21, 4.22, 4.24, 4.21, 4.19, 4.18, 4.17, 4.15, 4.14, 4.16, 4.15, 4.13, 4.14, 4.11, 4.13, 4.12, 4.23]
        case .hyg:
            return [78.90, 78.72, 78.55, 78.64, 78.30, 78.10, 77.85, 77.60, 77.90, 78.05, 78.20, 77.95, 77.70, 77.50, 77.80, 77.92, 77.65, 77.40, 77.18, 77.42, 77.35, 76.03]
        case .copper:
            return [6.08, 6.12, 6.05, 6.14, 6.09, 6.02, 5.98, 5.94, 6.01, 6.07, 6.15, 6.11, 6.04, 5.99, 6.06, 6.13, 6.18, 6.12, 6.09, 6.21, 6.27, 5.45]
        case .usdjpy:
            return [154.60, 155.10, 155.45, 155.80, 156.25, 156.70, 157.15, 157.85, 157.40, 156.95, 157.30, 157.90, 157.55, 157.10, 157.65, 158.10, 158.40, 158.25, 158.60, 158.95, 158.71, 161.21]
        case .eth:
            return [2180.0, 2135.0, 2090.0, 2040.0, 2075.0, 1985.0, 1920.0, 1870.0, 1945.0, 1890.0, 1840.0, 1795.0, 1825.0, 1760.0, 1715.0, 1740.0, 1810.0, 1885.0, 1940.0, 2010.0, 2055.88, 1414.59]
        case .tlt:
            return [84.80, 85.15, 84.90, 84.70, 83.85, 83.55, 82.80, 82.30, 82.55, 82.75, 82.95, 83.10, 84.20, 84.05, 84.15, 84.55, 83.60, 83.40, 82.45, 81.85, 80.92, 81.94]
        }
    }

    public var driverSummaryEN: String {
        switch self {
        case .us10y:
            return "Global risk-free discount anchor. Rising yields compress long-duration equity multiples and tighten cross-border dollar funding."
        case .dxy:
            return "Trade-weighted US dollar liquidity gauge. Sustained strength pressures commodities, emerging markets, and offshore tech."
        case .vix:
            return "30-day implied S&P 500 volatility. Readings above 20 signal elevated institutional hedging demand and thinner market depth."
        case .gold:
            return "Real-rate inverse and sovereign reserve hedge. Outperforms when real yields fall or geopolitical and fiscal stress rises."
        case .wti:
            return "Core energy inflation pulse. Supply-driven spikes act as a global growth tax and complicate central bank easing paths."
        case .ndx:
            return "Long-duration US mega-cap growth benchmark. Highly sensitive to real 10Y yields, AI capex velocity, and liquidity cycles."
        case .sox:
            return "High-beta semiconductor cycle bellwether. Leads global industrial demand, AI compute infrastructure, and equity risk appetite."
        case .btc:
            return "24/7 marginal global liquidity barometer. Exhibits high beta to dollar liquidity inflection points and cross-asset risk-on flows."
        case .spx:
            return "Broad US corporate earnings and valuation benchmark anchoring institutional equity allocation worldwide."
        case .hstech:
            return "Offshore China internet & AI platform beta proxy (3033.HK). Sensitive to US-China rate differentials, DXY, and domestic stimulus."
        case .us3m:
            return "Front-end US Treasury bill anchoring Federal Reserve policy expectations and the 10Y–3M recession curve spread."
        case .hyg:
            return "Liquid US high-yield corporate credit barometer. Widening credit spreads often lead equity volatility and funding squeezes."
        case .copper:
            return "Global industrial cycle bellwether (Dr. Copper). Tracks electrification capex, Chinese manufacturing, and Copper/Gold growth breadth."
        case .usdjpy:
            return "Global yen-carry funding pressure valve. Extreme highs invite BOJ intervention risk; abrupt drops trigger cross-asset carry unwinds."
        case .eth:
            return "High-beta smart-contract liquidity proxy. Amplifies marginal risk-on capital velocity and on-chain financial conditions."
        case .tlt:
            return "Long-duration (20Y+) US Treasury bond proxy. Captures fiscal term-premium shifts and serves as a classic deflationary shock buffer."
        }
    }

    public var driverSummaryZH: String {
        switch self {
        case .us10y:
            return "全球无风险贴现率之锚。收益率上行压缩长久期科技股估值，并收紧全球美元融资条件。"
        case .dxy:
            return "全球美元流动性晴雨表。美元走强通常对大宗商品、新兴市场及离岸科技资产构成压制。"
        case .vix:
            return "标普500未来30天隐含波动率。高于20通常代表机构对冲需求升温、流动性深度变薄。"
        case .gold:
            return "实际利率镜像与主权信用对冲资产。在实际利率下行或地缘/财政风险抬头时表现突出。"
        case .wti:
            return "核心能源通胀脉冲指标。供给端油价飙升将充当“全球增长税”并制约央行宽松空间。"
        case .ndx:
            return "美股长久期科技龙头基准，对10年美债实际利率、AI资本开支周期与流动性变化高度敏感。"
        case .sox:
            return "高弹性全球半导体周期风向标，领先反映算力基础设施景气度与风险偏好拐点。"
        case .btc:
            return "7x24小时全球边际流动性温度计，对美元流动性拐点与跨资产风险偏好变化具有高Beta弹性。"
        case .spx:
            return "美国宽基企业盈利与估值核心基准，是全球机构权益配置的锚定资产。"
        case .hstech:
            return "离岸中国科技与AI平台高弹性代理（3033.HK），受中美利差、美元强弱及政策脉冲共同驱动。"
        case .us3m:
            return "美国3个月期国库券收益率，紧密锚定美联储短端政策利率预期及 10Y-3M 衰退利差曲线。"
        case .hyg:
            return "美国高收益企业信用债核心温度计。信用利差走阔往往领先股市波动率与融资链条收紧。"
        case .copper:
            return "全球工业景气风向标“铜博士”，综合反映电网算力基建、制造业周期与铜金比扩张动能。"
        case .usdjpy:
            return "全球日元套息交易压力阀。高位紧绷放大日央行干预风险，骤跌则易触发跨资产平仓共振。"
        case .eth:
            return "高弹性智能合约生态流动性代理，对全球边际风险偏好与链上金融条件变化具有放大效应。"
        case .tlt:
            return "20年期以上超长久期美债代理，灵敏反映财政期限溢价变化并在通缩/衰退冲击中提供久期缓冲。"
        }
    }

    public var correlatedPeers: [MacroAssetID] {
        switch self {
        case .us10y: return [.dxy, .tlt, .gold]
        case .dxy: return [.us10y, .usdjpy, .gold]
        case .vix: return [.spx, .hyg, .ndx]
        case .gold: return [.us10y, .dxy, .copper]
        case .wti: return [.us10y, .copper, .gold]
        case .ndx: return [.sox, .spx, .us10y]
        case .sox: return [.ndx, .copper, .spx]
        case .btc: return [.eth, .ndx, .dxy]
        case .spx: return [.ndx, .hyg, .vix]
        case .hstech: return [.dxy, .sox, .copper]
        case .us3m: return [.us10y, .dxy, .tlt]
        case .hyg: return [.spx, .vix, .us10y]
        case .copper: return [.gold, .wti, .sox]
        case .usdjpy: return [.us10y, .dxy, .vix]
        case .eth: return [.btc, .ndx, .dxy]
        case .tlt: return [.us10y, .us3m, .gold]
        }
    }

    /// Concise educational 4-quadrant historical behavior playbook for each of the 16 benchmarks.
    public func regimePlaybook(for regime: MacroRegime, isChinese: Bool) -> String {
        switch (self, regime) {
        // US10Y
        case (.us10y, .expansion):
            return isChinese ? "收益率温和锚定或缓降，压低贴现率并释放长久期成长估值空间。" : "Yields stay anchored or drift lower, easing discount rates and supporting duration expansion."
        case (.us10y, .stagflation):
            return isChinese ? "增长放缓与粘性通胀拉锯，长端利率易呈高位宽幅震荡。" : "Tug-of-war between slowing growth and sticky inflation keeps long yields choppy near highs."
        case (.us10y, .panicFlush):
            return isChinese ? "先因紧缩冲高施压风险资产，极端避险阶段常转入避险买盘回落。" : "Initial rate spike tightens funding before acute flight-to-safety bids pull yields back."
        case (.us10y, .reflation):
            return isChinese ? "名义增长与通胀预期共振推升长端收益率，曲线趋向熊陡。" : "Nominal growth and inflation expectations lift long yields, driving bear-steepening pressure."

        // DXY
        case (.dxy, .expansion):
            return isChinese ? "美元温和走软释放离岸流动性，利好大宗商品与非美风险资产。" : "Softer dollar eases offshore funding conditions, providing tailwinds for global beta."
        case (.dxy, .stagflation):
            return isChinese ? "避险需求与利差博弈并存，美元在避险货币属性与滞胀承压间震荡。" : "Safe-haven demand competes with stagflation headwinds, producing two-way dollar ranges."
        case (.dxy, .panicFlush):
            return isChinese ? "全球去杠杆触发美元现金回补，强美元进一步放大跨资产紧缩效应。" : "Cross-asset deleveraging sparks defensive USD cash bids, tightening global liquidity."
        case (.dxy, .reflation):
            return isChinese ? "美国利差优势支撑美元维持强势，压制高敏感离岸与商品定价。" : "Widening US rate differentials keep the greenback firm against cyclical peers."

        // VIX
        case (.vix, .expansion):
            return isChinese ? "隐含波动率收敛于低位区间（12-16），做市商顺周期环境稳定。" : "Implied volatility compresses into calm ranges (12–16), supporting steady risk-taking."
        case (.vix, .stagflation):
            return isChinese ? "尾部对冲需求抬升使 VIX 中枢上移至 18-24，波动率期限结构趋平。" : "Persistent macro uncertainty lifts the VIX floor into 18–24 with flatter term structure."
        case (.vix, .panicFlush):
            return isChinese ? "机构集中买入看跌保护，VIX 跃升至 24+ 并伴随现货流动性变薄。" : "Institutional tail hedging drives spikes above 24 alongside thinner order-book depth."
        case (.vix, .reflation):
            return isChinese ? "权益盈利韧性压制恐慌，但利率快速重定价仍会引发阶段性脉冲。" : "Earnings resilience caps sustained fear, though rapid rate repricing triggers brief spikes."

        // GOLD
        case (.gold, .expansion):
            return isChinese ? "实际利率下行与弱美元共振，黄金通常呈现稳健上行趋势。" : "Falling real yields and a softer greenback create a constructive backdrop for bullion."
        case (.gold, .stagflation):
            return isChinese ? "黄金的典型主场象限：实际回报承压叠加避险与主权储备需求走强。" : "Gold's classic relative-strength regime: sticky inflation and slowing growth fuel reserve bids."
        case (.gold, .panicFlush):
            return isChinese ? "流动性挤兑初期或随保证金平仓短暂回调，随后迅速展现避险缓冲。" : "May dip briefly during initial margin-call liquidations before reasserting safe-haven resilience."
        case (.gold, .reflation):
            return isChinese ? "名义与实际利率齐升提高持有机会成本，黄金多呈相对承压或横盘。" : "Rising real rates lift opportunity cost, often capping bullion momentum versus cyclicals."

        // WTI
        case (.wti, .expansion):
            return isChinese ? "温和需求复苏支撑油价维持均衡中枢，未对经济构成过度通胀税。" : "Steady global demand supports balanced crude pricing without choking industrial margins."
        case (.wti, .stagflation):
            return isChinese ? "供给扰动推升油价高位运行，成为压制消费与企业利润的核心滞胀源。" : "Supply-driven crude spikes act as a growth tax and complicate central bank easing paths."
        case (.wti, .panicFlush):
            return isChinese ? "衰退担忧与强美元双重打压需求预期，原油常出现快速回撤。" : "Demand contraction fears and a firm dollar typically weigh heavily on energy benchmarks."
        case (.wti, .reflation):
            return isChinese ? "周期景气与补库需求共振，原油往往领跑实物再通胀主线。" : "Broad cyclical restocking and firm industrial throughput drive constructive crude momentum."

        // NDX
        case (.ndx, .expansion):
            return isChinese ? "低贴现率与充裕流动性双重驱动，长久期科技成长板块弹性突出。" : "Benign discount rates and ample liquidity historically favor long-duration mega-cap tech."
        case (.ndx, .stagflation):
            return isChinese ? "高成本与盈利增速放缓令估值承压，资金向现金流确定性巨头集中。" : "Margin pressure and slowing breadth challenge multiples, narrowing leadership to quality balance sheets."
        case (.ndx, .panicFlush):
            return isChinese ? "高利率叠加去杠杆导致估值与风险偏好同步收缩，波动幅度放大。" : "Simultaneous rate pressure and risk-parity deleveraging compress high-multiple tech valuations."
        case (.ndx, .reflation):
            return isChinese ? "盈利韧性与AI开支对冲部分利率阻力，但高估值端仍受美债上行制约。" : "Earnings velocity offsets higher yields partially, though valuation multiples face rate ceilings."

        // SOX
        case (.sox, .expansion):
            return isChinese ? "周期扩产与风险偏好扩散叠加，半导体往往展现高 Beta 领涨特征。" : "Expanding capex cycles and rising risk appetite amplify high-beta semiconductor leadership."
        case (.sox, .stagflation):
            return isChinese ? "资本开支预期降温使芯片板块承压，相对宽基往往呈现折价防御。" : "Capex caution and inventory digestion weigh on cyclical semiconductor multiples."
        case (.sox, .panicFlush):
            return isChinese ? "作为高弹性前沿指标，在波动率飙升阶段往往率先经历深度风险出清。" : "High-beta positioning typically absorbs outsized drawdowns during acute deleveraging waves."
        case (.sox, .reflation):
            return isChinese ? "工业与AI硬件景气提供盈利支撑，但需密切防范长端利率过快上冲。" : "Hardware demand supports earnings momentum, tempered by sensitivity to abrupt yield spikes."

        // BTC
        case (.btc, .expansion):
            return isChinese ? "全球边际美元流动性扩张期的典型高弹性受益者，资金流入加速。" : "High-beta barometer of expanding global dollar liquidity and accelerating risk-on flows."
        case (.btc, .stagflation):
            return isChinese ? "抗法币稀释叙事与风险资产属性拉锯，走势高度依赖实际流动性边际变化。" : "Balances monetary-hedge narratives against equity beta; sensitive to net liquidity inflection."
        case (.btc, .panicFlush):
            return isChinese ? "7×24小时连续流动性使其常充当跨资产去杠杆的先行泄压阀。" : "Continuous 24/7 liquidity often makes BTC an early pressure valve during global deleveraging."
        case (.btc, .reflation):
            return isChinese ? "强美元与高名义利率形成阻力，往往呈区间整固并弱于低利率扩张期。" : "Firmer dollar funding and higher yields create headwinds relative to pure liquidity-easing regimes."

        // SPX
        case (.spx, .expansion):
            return isChinese ? "盈利扩张与估值温和抬升共振，市场广度向中盘与周期板块健康扩散。" : "Broadening earnings growth and orderly volatility support steady institutional equity breadth."
        case (.spx, .stagflation):
            return isChinese ? "名义营收承压叠加成本粘性，防御必需消费与高质量现金流相对抗跌。" : "Multiple compression and cost stickiness shift relative resilience toward defensive cash flows."
        case (.spx, .panicFlush):
            return isChinese ? "系统性波动率控制策略减仓引发普跌，回撤深度取决于信用与利率拐点。" : "Systematic vol-targeting unwinds pressure broad indices until funding stress peaks."
        case (.spx, .reflation):
            return isChinese ? "名义盈利增长支撑指数韧性，金融、能源与工业板块相对跑赢长久期。" : "Nominal earnings resilience underpins the index with cyclical rotation offsetting rate friction."

        // HSTECH
        case (.hstech, .expansion):
            return isChinese ? "弱美元缓解离岸资金外流压力，配合估值修复弹性往往显著放大。" : "Softer USD eases offshore capital pressure, unlocking high-beta valuation recovery."
        case (.hstech, .stagflation):
            return isChinese ? "外需放缓压制盈利预期，表现更多取决于内需政策脉冲节奏。" : "External demand drag weighs on sentiment unless offset by targeted domestic stimulus."
        case (.hstech, .panicFlush):
            return isChinese ? "强美元与全球风险去杠杆叠加，离岸高弹性科技板块易承受流动性折价。" : "Strong dollar and global risk-off flows typically amplify offshore tech liquidity discounts."
        case (.hstech, .reflation):
            return isChinese ? "美债利率走高构成贴现压制，但全球制造业回暖提供阶段性盈利缓冲。" : "Higher US yields constrain multiples, partially cushioned by firmer Asian cyclical trade."

        // US3M
        case (.us3m, .expansion):
            return isChinese ? "短端利率随政策宽松预期缓步下移，推动 10Y-3M 曲线恢复健康正斜率。" : "Front-end bill yields soften alongside easing policy expectations, normalizing the curve."
        case (.us3m, .stagflation):
            return isChinese ? "央行受制于粘性通胀维持短端偏高，曲线易再度走平甚至倒挂。" : "Sticky inflation keeps central banks cautious, pinning front-end yields high relative to long bonds."
        case (.us3m, .panicFlush):
            return isChinese ? "市场迅速计价紧急降息预期，3月期美债收益率往往较长端更快下行。" : "Rapid pricing of defensive policy easing pulls front-end T-bill yields lower."
        case (.us3m, .reflation):
            return isChinese ? "经济过热与再通胀预期封锁降息空间，短端基准利率维持高位粘性。" : "Resilient growth delays rate cuts, anchoring 3M bill yields at elevated policy levels."

        // HYG
        case (.hyg, .expansion):
            return isChinese ? "违约预期低位、信用利差收窄，高收益债同步享有票息与估值稳步修复。" : "Benign default outlook and tightening credit spreads support steady high-yield carry."
        case (.hyg, .stagflation):
            return isChinese ? "企业利润率受挤压引发再融资担忧，高收益信用利差易逐步走阔。" : "Margin compression and refinancing scrutiny widen high-yield credit spreads gradually."
        case (.hyg, .panicFlush):
            return isChinese ? "融资渠道收紧与违约风险重定价触发信用债抛压，是股市回撤的重要领先指标。" : "Tightening funding and rising default premia drive drawdowns that often lead equity stress."
        case (.hyg, .reflation):
            return isChinese ? "强劲名义现金流压缩信用违约风险，使高收益债相对纯久期国债更具抗跌性。" : "Firm nominal corporate cash flows keep spreads contained, outperforming pure rate duration."

        // COPPER
        case (.copper, .expansion):
            return isChinese ? "全球制造业与电网算力投资扩张直接提振铜需求，铜金比趋于走强。" : "Broad manufacturing and electrification capex lift industrial copper demand and Cu/Au ratios."
        case (.copper, .stagflation):
            return isChinese ? "工业需求放缓与能源高成本形成双向拉扯，铜价往往弱于黄金避险表现。" : "Industrial slowdown weighs on demand, causing Dr. Copper to lag safe-haven gold."
        case (.copper, .panicFlush):
            return isChinese ? "全球衰退预期与强美元同步施压工业金属，铜价常迅速回调释放降温信号。" : "Recession fears and dollar strength trigger swift industrial repricing across base metals."
        case (.copper, .reflation):
            return isChinese ? "再通胀周期的核心实物风向标，库存低位叠加工业补库驱动显著上行动能。" : "Core real-economy reflation barometer; tight inventories and restocking fuel cyclical gains."

        // USDJPY
        case (.usdjpy, .expansion):
            return isChinese ? "美日利差温和收窄叠加低波动环境，汇率趋于有序回落而无剧烈平仓冲击。" : "Narrowing rate spreads amid low volatility permit orderly yen stabilization without shock."
        case (.usdjpy, .stagflation):
            return isChinese ? "避险回流日元与美日利差博弈加剧，汇价双向波动率显著上升。" : "Competing safe-haven yen bids and rate spreads elevate two-way FX volatility."
        case (.usdjpy, .panicFlush):
            return isChinese ? "套息交易集中平仓易引发美元/日元急跌，并通过跨境杠杆反向冲击全球风险资产。" : "Acute carry-trade unwinding drives sharp USD/JPY drops that reverberate across global equities."
        case (.usdjpy, .reflation):
            return isChinese ? "美债收益率上行扩大美日利差，推升美元/日元测试高位干预警戒区间。" : "Rising US yields widen the carry differential, pushing USD/JPY toward intervention-watch zones."

        // ETH
        case (.eth, .expansion):
            return isChinese ? "充裕流动性推动资金向高弹性链上生态扩散，以太坊 Beta 放大效应明显。" : "Abundant risk liquidity fuels capital rotation into high-beta smart-contract ecosystems."
        case (.eth, .stagflation):
            return isChinese ? "风险预算收缩阶段常相对比特币走弱，波动区间随实际利率预期放大。" : "Tighter risk budgets typically weigh on higher-beta digital assets relative to BTC."
        case (.eth, .panicFlush):
            return isChinese ? "跨资产去杠杆与链上杠杆清算叠加，往往承受高于大盘的剧烈回撤波动。" : "Cross-asset deleveraging and on-chain liquidations produce amplified drawdown sensitivity."
        case (.eth, .reflation):
            return isChinese ? "高利率压制高风险偏好溢价，走势多跟随美元流动性边际变化震荡整固。" : "Higher discount rates cap speculative multiples, keeping performance tethered to dollar liquidity."

        // TLT
        case (.tlt, .expansion):
            return isChinese ? "通胀温和与降息周期推动长端利率回落，超长久期美债迎来资本利得修复。" : "Disinflation and policy easing pull long yields lower, lifting 20Y+ Treasury bond prices."
        case (.tlt, .stagflation):
            return isChinese ? "通胀粘性与财政发债供给压制长债价格，久期防御效果显著弱于纯粹衰退期。" : "Sticky inflation and fiscal supply limit long-bond upside compared to deflationary slowdowns."
        case (.tlt, .panicFlush):
            return isChinese ? "一旦恐慌转向增长衰退与避险买盘，超长久期美债往往展现突出的组合缓冲属性。" : "Once stress shifts toward growth fear, long-duration Treasuries often provide strong defensive convexity."
        case (.tlt, .reflation):
            return isChinese ? "长久期资产在再通胀象限最为敏感：利率上行直接转化为显著久期价格回撤。" : "High duration sensitivity makes 20Y+ Treasuries most vulnerable when reflation lifts long yields."
        }
    }

    /// Primary 8 assets shown in the 8x8 correlation heatmap and Morning Brief grid.
    public static let coreEight: [MacroAssetID] = [
        .us10y, .dxy, .vix, .gold, .wti, .ndx, .sox, .btc
    ]

    public func formattedPrice(_ value: Double, compact: Bool = false) -> String {
        MacroFormatting.price(value, asset: self, compact: compact)
    }
}

public struct PricePoint: Codable, Identifiable, Hashable, Sendable {
    public let timestamp: TimeInterval
    public let close: Double

    public var id: TimeInterval { timestamp }
    public var date: Date { Date(timeIntervalSince1970: timestamp) }

    public init(timestamp: TimeInterval, close: Double) {
        self.timestamp = timestamp
        self.close = close
    }

    public init(date: Date, close: Double) {
        self.timestamp = date.timeIntervalSince1970
        self.close = close
    }
}

public enum QuoteSource: String, Codable, Hashable, Sendable {
    case yahooFinance = "Yahoo v8"
    case coinbase = "Coinbase"
    case kraken = "Kraken"
    case cached = "Cached"
    case embeddedBaseline = "Baseline"

    public var isLive: Bool {
        switch self {
        case .yahooFinance, .coinbase, .kraken:
            return true
        case .cached, .embeddedBaseline:
            return false
        }
    }
}

public enum DataFreshness: String, Codable, Hashable, Sendable {
    case live
    case partialLive
    case cached
    case baseline

    public var isLiveAny: Bool {
        self == .live || self == .partialLive
    }
}

public struct AssetQuote: Codable, Identifiable, Hashable, Sendable {
    public let asset: MacroAssetID
    public let price: Double
    public let previousClose: Double
    public let change1D: Double
    public let change1DPercent: Double
    public let change30DPercent: Double
    public let high30D: Double
    public let low30D: Double
    public let history: [PricePoint]
    public let source: QuoteSource
    public let marketTimestamp: Date

    public var id: MacroAssetID { asset }

    /// For US 10Y Treasury yield (`^TNX`), 0.01% = 1.0 bps.
    public var change1DBps: Double {
        change1D * 100.0
    }

    /// Position of current price inside the 30-day high-low band, clamped to 0...1.
    public var rangePosition30D: Double {
        let span = high30D - low30D
        guard span > 1e-9 else { return 0.5 }
        return min(max((price - low30D) / span, 0.0), 1.0)
    }

    public var isPositive1D: Bool {
        change1D >= 0
    }

    public init(
        asset: MacroAssetID,
        price: Double,
        previousClose: Double,
        change1D: Double,
        change1DPercent: Double,
        change30DPercent: Double,
        high30D: Double,
        low30D: Double,
        history: [PricePoint],
        source: QuoteSource,
        marketTimestamp: Date
    ) {
        self.asset = asset
        self.price = price
        self.previousClose = previousClose
        self.change1D = change1D
        self.change1DPercent = change1DPercent
        self.change30DPercent = change30DPercent
        self.high30D = high30D
        self.low30D = low30D
        self.history = history
        self.source = source
        self.marketTimestamp = marketTimestamp
    }
}

public struct MarketSnapshot: Codable, Hashable, Sendable {
    public let quotes: [AssetQuote]
    public let updatedAt: Date
    public let freshness: DataFreshness
    public let liveCount: Int
    public let totalCount: Int

    public init(
        quotes: [AssetQuote],
        updatedAt: Date,
        freshness: DataFreshness,
        liveCount: Int,
        totalCount: Int
    ) {
        self.quotes = quotes
        self.updatedAt = updatedAt
        self.freshness = freshness
        self.liveCount = liveCount
        self.totalCount = totalCount
    }

    public func quote(for id: MacroAssetID) -> AssetQuote? {
        quotes.first { $0.asset == id }
    }

    public var quoteMap: [MacroAssetID: AssetQuote] {
        Dictionary(uniqueKeysWithValues: quotes.map { ($0.asset, $0) })
    }
}

public enum ChartTimeframe: String, CaseIterable, Codable, Identifiable, Hashable, Sendable {
    case oneWeek = "1W"
    case oneMonth = "1M"
    case threeMonths = "3M"
    case oneYear = "1Y"

    public var id: String { rawValue }

    public var labelEN: String { rawValue }

    public var labelZH: String {
        switch self {
        case .oneWeek: return "1周"
        case .oneMonth: return "1月"
        case .threeMonths: return "3月"
        case .oneYear: return "1年"
        }
    }

    public func label(isChinese: Bool) -> String {
        isChinese ? labelZH : labelEN
    }

    public var yahooRange: String {
        switch self {
        case .oneWeek: return "5d"
        case .oneMonth: return "1mo"
        case .threeMonths: return "3mo"
        case .oneYear: return "1y"
        }
    }

    public var yahooInterval: String {
        switch self {
        case .oneWeek: return "1h"
        case .oneMonth: return "1d"
        case .threeMonths: return "1d"
        case .oneYear: return "1wk"
        }
    }

    public var cacheTTLSeconds: TimeInterval {
        switch self {
        case .oneWeek: return 180
        case .oneMonth: return 300
        case .threeMonths: return 600
        case .oneYear: return 900
        }
    }
}

