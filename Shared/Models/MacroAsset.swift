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
}

public enum AssetUnit: String, Codable, Hashable, Sendable {
    case percent
    case usd
    case hkd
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
        }
    }

    public var compactNameZH: String {
        switch self {
        case .us10y: return "美债10年"
        case .dxy: return "美元指数"
        case .vix: return "恐慌指数"
        case .gold: return "黄金期货"
        case .wti: return "WTI 原油"
        case .ndx: return "纳斯达克100"
        case .sox: return "费城半导体"
        case .btc: return "比特币现货"
        case .spx: return "标普 500"
        case .hstech: return "恒生科技"
        }
    }

    public var category: AssetCategory {
        switch self {
        case .us10y: return .rates
        case .dxy: return .fx
        case .vix: return .volatility
        case .gold, .wti: return .commodities
        case .ndx, .sox, .spx, .hstech: return .equities
        case .btc: return .crypto
        }
    }

    public var unit: AssetUnit {
        switch self {
        case .us10y: return .percent
        case .gold, .wti, .btc: return .usd
        case .hstech: return .hkd
        case .dxy, .vix, .ndx, .sox, .spx: return .points
        }
    }

    /// Indicates whether rising values generally represent tighter financial conditions or macro stress.
    public var isTighteningIndicator: Bool {
        switch self {
        case .us10y, .dxy, .vix: return true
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
        }
    }

    public var correlatedPeers: [MacroAssetID] {
        switch self {
        case .us10y: return [.dxy, .gold, .ndx]
        case .dxy: return [.us10y, .gold, .hstech]
        case .vix: return [.spx, .ndx, .btc]
        case .gold: return [.us10y, .dxy, .wti]
        case .wti: return [.us10y, .gold, .spx]
        case .ndx: return [.sox, .spx, .us10y]
        case .sox: return [.ndx, .spx, .hstech]
        case .btc: return [.ndx, .dxy, .vix]
        case .spx: return [.ndx, .vix, .sox]
        case .hstech: return [.dxy, .sox, .ndx]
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

