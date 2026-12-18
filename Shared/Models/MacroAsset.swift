import Foundation

public enum AssetCategory: String, CaseIterable, Codable, Identifiable, Hashable, Sendable {
    case rates
    case credit
    case fx
    case volatility
    case commodities
    case equities
    case crypto
    case megaCap

    public var id: String { rawValue }

    public var titleEN: String {
        switch self {
        case .rates: return "RATES"
        case .credit: return "CREDIT"
        case .fx: return "FX"
        case .volatility: return "VOL"
        case .commodities: return "CMDTY"
        case .equities: return "EQUITY"
        case .crypto: return "CRYPTO"
        case .megaCap: return "MEGA-CAP"
        }
    }

    public var titleZH: String {
        switch self {
        case .rates: return "利率"
        case .credit: return "信用债"
        case .fx: return "外汇"
        case .volatility: return "波动"
        case .commodities: return "商品"
        case .equities: return "权益"
        case .crypto: return "加密"
        case .megaCap: return "龙头风向"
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
    case cny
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
    case tip = "TIP"
    case lqd = "LQD"
    case eurusd = "EURUSD=X"
    case usdcny = "CNY=X"
    case silver = "SI=F"
    case natgas = "NG=F"
    case rut = "^RUT"
    case nikkei = "^N225"
    case us5y = "^FVX"
    case us30y = "^TYX"
    case dax = "^GDAXI"
    case eem = "EEM"
    case xlf = "XLF"
    case sol = "SOL-USD"
    case nvda = "NVDA"
    case aapl = "AAPL"
    case msft = "MSFT"
    case tsla = "TSLA"
    case tsm = "TSM"
    case amzn = "AMZN"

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
        case .tip: return "TIP"
        case .lqd: return "LQD"
        case .eurusd: return "EURUSD"
        case .usdcny: return "USDCNY"
        case .silver: return "SILVER"
        case .natgas: return "NATGAS"
        case .rut: return "RUT"
        case .nikkei: return "NIKKEI"
        case .us5y: return "US5Y"
        case .us30y: return "US30Y"
        case .dax: return "DAX"
        case .eem: return "EEM"
        case .xlf: return "XLF"
        case .sol: return "SOL"
        case .nvda: return "NVDA"
        case .aapl: return "AAPL"
        case .msft: return "MSFT"
        case .tsla: return "TSLA"
        case .tsm: return "TSM"
        case .amzn: return "AMZN"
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
        case .tip: return "US TIPS Inflation Bonds"
        case .lqd: return "IG Corporate Credit ETF"
        case .eurusd: return "Euro / US Dollar"
        case .usdcny: return "US / Chinese Yuan"
        case .silver: return "COMEX Silver Futures"
        case .natgas: return "NYMEX Natural Gas"
        case .rut: return "Russell 2000 Small Caps"
        case .nikkei: return "Nikkei 225 Japan"
        case .us5y: return "US 5Y Treasury Yield"
        case .us30y: return "US 30Y Treasury Yield"
        case .dax: return "Germany DAX 40"
        case .eem: return "Emerging Markets ETF"
        case .xlf: return "US Financials ETF"
        case .sol: return "Solana Spot"
        case .nvda: return "NVIDIA"
        case .aapl: return "Apple"
        case .msft: return "Microsoft"
        case .tsla: return "Tesla"
        case .tsm: return "TSMC ADR"
        case .amzn: return "Amazon"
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
        case .tip: return "美国通胀保值债 TIPS"
        case .lqd: return "投资级企业债"
        case .eurusd: return "欧元 / 美元"
        case .usdcny: return "美元 / 人民币"
        case .silver: return "COMEX 白银期货"
        case .natgas: return "NYMEX 天然气期货"
        case .rut: return "罗素 2000 小盘股"
        case .nikkei: return "日经 225 指数"
        case .us5y: return "美债5年收益率"
        case .us30y: return "美债30年收益率"
        case .dax: return "德国DAX40"
        case .eem: return "新兴市场ETF"
        case .xlf: return "美国金融ETF"
        case .sol: return "Solana现货"
        case .nvda: return "英伟达"
        case .aapl: return "苹果"
        case .msft: return "微软"
        case .tsla: return "特斯拉"
        case .tsm: return "台积电"
        case .amzn: return "亚马逊"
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
        case .tip: return "US TIPS Bond"
        case .lqd: return "IG Corp Bond"
        case .eurusd: return "EUR/USD"
        case .usdcny: return "USD/CNY"
        case .silver: return "Silver Futures"
        case .natgas: return "Natural Gas"
        case .rut: return "Russell 2000"
        case .nikkei: return "Nikkei 225"
        case .us5y: return "5Y Treasury"
        case .us30y: return "30Y Treasury"
        case .dax: return "DAX 40"
        case .eem: return "EM Equities"
        case .xlf: return "US Financials"
        case .sol: return "Solana Spot"
        case .nvda: return "NVIDIA"
        case .aapl: return "Apple"
        case .msft: return "Microsoft"
        case .tsla: return "Tesla"
        case .tsm: return "TSMC ADR"
        case .amzn: return "Amazon"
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
        case .tip: return "美通胀债"
        case .lqd: return "投资级债"
        case .eurusd: return "欧元美元"
        case .usdcny: return "美元人民币"
        case .silver: return "白银期货"
        case .natgas: return "天然气"
        case .rut: return "罗素2000"
        case .nikkei: return "日经 225"
        case .us5y: return "美债5年"
        case .us30y: return "美债30年"
        case .dax: return "德国DAX"
        case .eem: return "新兴市场"
        case .xlf: return "美国金融"
        case .sol: return "SOL现货"
        case .nvda: return "英伟达"
        case .aapl: return "苹果"
        case .msft: return "微软"
        case .tsla: return "特斯拉"
        case .tsm: return "台积电"
        case .amzn: return "亚马逊"
        }
    }

    public var category: AssetCategory {
        switch self {
        case .us10y, .us3m, .us5y, .us30y, .tlt, .tip: return .rates
        case .hyg, .lqd: return .credit
        case .dxy, .usdjpy, .eurusd, .usdcny: return .fx
        case .vix: return .volatility
        case .gold, .wti, .copper, .silver, .natgas: return .commodities
        case .ndx, .sox, .spx, .hstech, .rut, .nikkei, .dax, .eem, .xlf: return .equities
        case .btc, .eth, .sol: return .crypto
        case .nvda, .aapl, .msft, .tsla, .tsm, .amzn: return .megaCap
        }
    }

    public var unit: AssetUnit {
        switch self {
        case .us10y, .us3m, .us5y, .us30y: return .percent
        case .gold, .wti, .btc, .hyg, .copper, .eth, .tlt, .tip, .lqd, .silver, .natgas,
             .eem, .xlf, .sol, .nvda, .aapl, .msft, .tsla, .tsm, .amzn: return .usd
        case .hstech: return .hkd
        case .usdjpy, .nikkei: return .jpy
        case .usdcny: return .cny
        case .dxy, .vix, .ndx, .sox, .spx, .eurusd, .rut, .dax: return .points
        }
    }

    /// Indicates whether rising values generally represent tighter financial conditions or macro stress.
    public var isTighteningIndicator: Bool {
        switch self {
        case .us10y, .us3m, .us5y, .us30y, .dxy, .vix, .usdjpy, .usdcny: return true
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
        case .tip: return 104.90
        case .lqd: return 103.79
        case .eurusd: return 1.0791
        case .usdcny: return 6.6762
        case .silver: return 43.68
        case .natgas: return 3.971
        case .rut: return 2646.16
        case .nikkei: return 57564.61
        case .us5y: return 4.705
        case .us30y: return 5.242
        case .dax: return 25176.70
        case .eem: return 56.46
        case .xlf: return 53.66
        case .sol: return 55.70
        case .nvda: return 123.62
        case .aapl: return 332.67
        case .msft: return 428.19
        case .tsla: return 362.57
        case .tsm: return 323.20
        case .amzn: return 253.28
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
        case .tip: return 104.95
        case .lqd: return 103.75
        case .eurusd: return 1.0892
        case .usdcny: return 6.6781
        case .silver: return 43.90
        case .natgas: return 3.974
        case .rut: return 2653.03
        case .nikkei: return 59814.04
        case .us5y: return 4.734
        case .us30y: return 5.267
        case .dax: return 25358.32
        case .eem: return 57.30
        case .xlf: return 54.31
        case .sol: return 55.79
        case .nvda: return 127.53
        case .aapl: return 338.65
        case .msft: return 439.91
        case .tsla: return 349.17
        case .tsm: return 330.97
        case .amzn: return 252.39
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
            return [4073.0, 4048.5, 3985.4, 3940.2, 3895.0, 3862.5, 3828.0, 3855.6, 3819.0, 3794.2, 3768.0, 3745.5, 3772.0, 3748.8, 3715.4, 3698.0, 3679.5, 3770.9, 3728.5, 3692.4, 3660.10]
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
        case .tip:
            return [106.45, 106.60, 106.50, 106.40, 106.05, 105.90, 105.55, 105.30, 105.45, 105.60, 105.75, 105.85, 106.15, 106.05, 106.10, 106.25, 105.80, 105.65, 105.35, 105.12, 104.95, 104.90]
        case .lqd:
            return [105.45, 105.58, 105.42, 105.34, 104.96, 104.78, 104.38, 104.14, 104.30, 104.48, 104.60, 104.68, 105.02, 104.90, 104.95, 105.12, 104.62, 104.45, 104.08, 103.88, 103.75, 103.79]
        case .eurusd:
            return [1.1085, 1.1060, 1.1038, 1.1016, 1.0992, 1.0968, 1.0945, 1.0908, 1.0896, 1.0920, 1.0894, 1.0868, 1.0904, 1.0932, 1.0918, 1.0894, 1.0876, 1.0865, 1.0846, 1.0835, 1.0892, 1.0791]
        case .usdcny:
            return [6.6120, 6.6185, 6.6240, 6.6290, 6.6345, 6.6410, 6.6465, 6.6540, 6.6510, 6.6475, 6.6530, 6.6590, 6.6525, 6.6490, 6.6545, 6.6610, 6.6655, 6.6680, 6.6725, 6.6750, 6.6781, 6.6762]
        case .silver:
            return [48.95, 48.60, 48.10, 47.75, 47.20, 46.65, 46.20, 45.75, 46.15, 45.65, 45.30, 44.95, 44.60, 45.05, 44.75, 44.30, 44.10, 43.85, 44.90, 44.35, 43.90, 43.68]
        case .natgas:
            return [3.620, 3.655, 3.690, 3.645, 3.710, 3.760, 3.815, 3.870, 3.830, 3.795, 3.840, 3.890, 3.925, 3.880, 3.910, 3.945, 3.990, 3.960, 4.015, 3.988, 3.974, 3.971]
        case .rut:
            return [2788.40, 2772.10, 2754.60, 2765.20, 2741.80, 2722.50, 2705.90, 2692.40, 2710.80, 2726.30, 2735.10, 2714.50, 2691.20, 2678.60, 2696.40, 2708.10, 2681.50, 2648.90, 2642.10, 2658.40, 2653.03, 2646.16]
        case .nikkei:
            return [59920.00, 60140.50, 59880.20, 60050.80, 59790.40, 59510.00, 59280.60, 59040.20, 59360.00, 59620.40, 59890.10, 59640.80, 59210.50, 58980.00, 59310.40, 59590.20, 59420.60, 59150.80, 59480.20, 59720.50, 59814.04, 57564.61]
        case .us5y:
            return [4.542, 4.501, 4.518, 4.515, 4.612, 4.630, 4.715, 4.758, 4.730, 4.712, 4.688, 4.670, 4.558, 4.568, 4.552, 4.514, 4.590, 4.576, 4.642, 4.685, 4.734, 4.705]
        case .us30y:
            return [5.062, 5.020, 5.038, 5.040, 5.145, 5.162, 5.248, 5.292, 5.265, 5.246, 5.220, 5.202, 5.082, 5.095, 5.078, 5.034, 5.118, 5.105, 5.174, 5.220, 5.267, 5.242]
        case .dax:
            return [26140.50, 26020.15, 25885.40, 25948.20, 25790.60, 25665.80, 25540.25, 25455.90, 25582.40, 25695.10, 25760.80, 25615.30, 25468.70, 25392.40, 25510.60, 25598.20, 25420.45, 25265.10, 25312.50, 25358.32, 25176.70]
        case .eem:
            return [60.85, 60.48, 60.12, 59.86, 59.45, 59.02, 58.64, 58.18, 58.52, 58.78, 58.42, 57.96, 58.30, 58.55, 58.24, 57.92, 57.68, 57.45, 57.22, 57.08, 57.30, 56.46]
        case .xlf:
            return [56.42, 56.18, 55.88, 56.04, 55.72, 55.44, 55.16, 54.92, 55.20, 55.46, 55.62, 55.28, 54.86, 54.68, 54.98, 55.14, 54.76, 54.24, 54.12, 54.38, 54.31, 53.66]
        case .sol:
            return [78.40, 76.15, 73.90, 72.10, 73.25, 69.80, 67.45, 65.20, 68.10, 65.60, 63.40, 61.55, 62.80, 60.45, 58.60, 59.15, 61.20, 62.40, 58.95, 56.85, 55.79, 55.70]
        case .nvda:
            return [134.80, 133.45, 131.90, 132.85, 129.95, 128.40, 126.85, 125.10, 127.40, 129.80, 131.25, 128.60, 125.90, 124.20, 126.75, 128.30, 126.15, 123.80, 121.95, 125.90, 127.53, 123.62]
        case .aapl:
            return [348.20, 346.85, 345.10, 346.05, 343.90, 342.15, 340.60, 339.20, 341.10, 342.95, 344.20, 342.40, 339.85, 338.40, 340.25, 341.80, 339.10, 336.95, 335.40, 337.90, 338.65, 332.67]
        case .msft:
            return [454.60, 452.40, 450.25, 451.50, 448.30, 445.90, 443.75, 441.60, 444.20, 446.85, 448.90, 446.15, 442.40, 440.10, 442.95, 444.80, 441.20, 438.45, 436.10, 439.15, 439.91, 428.19]
        case .tsla:
            return [378.50, 372.40, 366.80, 370.20, 362.10, 355.90, 349.40, 343.80, 351.60, 358.90, 363.40, 356.20, 347.50, 341.90, 348.70, 354.30, 346.80, 339.50, 336.20, 344.60, 349.17, 362.57]
        case .tsm:
            return [342.60, 340.15, 337.40, 339.10, 333.80, 330.95, 328.20, 325.10, 329.40, 333.85, 336.50, 331.40, 326.75, 323.60, 328.45, 331.20, 327.90, 322.80, 319.15, 327.40, 330.97, 323.20]
        case .amzn:
            return [261.40, 259.95, 258.50, 259.40, 257.20, 255.60, 254.15, 252.80, 254.65, 256.30, 257.80, 255.90, 253.40, 251.95, 253.85, 255.20, 252.60, 250.45, 249.10, 251.55, 252.39, 253.28]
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
        case .tip:
            return "US Treasury Inflation-Protected Securities proxy. Tracks real yields and market-implied inflation breakevens relative to nominal bonds."
        case .lqd:
            return "Investment-grade US corporate bond benchmark. Balances long-duration rate sensitivity with blue-chip corporate credit spreads."
        case .eurusd:
            return "Most liquid global FX pair (~58% of DXY). Reflects Fed–ECB policy differentials, European energy terms of trade, and global risk flows."
        case .usdcny:
            return "Managed renminbi anchor bridging US–China rate differentials, Asian export competitiveness, and emerging-market FX stability."
        case .silver:
            return "Dual-nature precious and industrial metal. Amplifies gold monetary trends alongside solar/AI electrification demand via the Gold/Silver ratio."
        case .natgas:
            return "Regional power-grid and winter heating energy pulse. Tracks LNG export balances, AI data-center power load, and weather shocks."
        case .rut:
            return "US domestic small-cap breadth benchmark. Highly sensitive to regional bank credit conditions, floating-rate debt costs, and cyclical expansion."
        case .nikkei:
            return "Japan flagship equity index capturing global export beta, yen-carry sensitivity, corporate governance reform, and BoJ policy shifts."
        case .us5y:
            return "Belly of the US Treasury curve anchoring medium-term Fed policy expectations, auto and corporate borrowing rates, and curve butterfly convexity."
        case .us30y:
            return "Ultra-long US Treasury benchmark reflecting fiscal deficit term premia, long-run inflation credibility, and institutional pension duration demand."
        case .dax:
            return "Germany flagship blue-chip equity index capturing European industrial exports, global manufacturing cycles, energy costs, and ECB policy."
        case .eem:
            return "Broad emerging-market equity ETF spanning Asia, Latin America, and EMEA. Highly sensitive to DXY liquidity cycles, China demand, and commodity flows."
        case .xlf:
            return "US Financials sector ETF tracking major banks, insurers, and capital markets. Reflects net interest margins, yield-curve slope, and credit quality."
        case .sol:
            return "High-beta Layer-1 smart-contract asset amplifying on-chain retail velocity, crypto risk budgets, and global marginal liquidity shifts."
        case .nvda:
            return "Primary AI compute accelerator bellwether. Directly proxies hyperscaler data-center capex, semiconductor pricing power, and global tech risk appetite."
        case .aapl:
            return "Global consumer-ecosystem and mega-cap quality anchor. Balances hardware replacement cycles, high-margin services cash flow, and defensive equity demand."
        case .msft:
            return "Enterprise cloud and AI software infrastructure flagship. Anchors institutional quality growth through recurring Azure and productivity cash flows."
        case .tsla:
            return "High-beta EV, energy-storage, and autonomous-mobility bellwether. Amplifies equity risk appetite, consumer financing sensitivity, and momentum flows."
        case .tsm:
            return "World-leading advanced semiconductor foundry ADR. Anchors the physical AI and mobile silicon supply chain alongside Asia-Pacific geopolitical risk."
        case .amzn:
            return "Dual-engine global e-commerce and AWS cloud leader. Bridges US household consumption resilience with enterprise AI infrastructure spending."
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
            return "高弹性智能合约生态流动性代理，对全球边际风险偏好与变化具有放大效应。"
        case .tlt:
            return "20年期以上超长久期美债代理，灵敏反映财政期限溢价变化并在通缩/衰退冲击中提供久期缓冲。"
        case .tip:
            return "美国通胀保值国债（TIPS）核心基准，通过与名义长债的相对表现刻画实际利率与盈亏平衡通胀预期。"
        case .lqd:
            return "投资级企业债风向标，融合长端利率久期敏感度与优质蓝筹企业信用利差定价。"
        case .eurusd:
            return "全球流动性最高的外汇货币对（占 DXY 近 58% 权重），直接映射欧美利差、能源贸易条件与美元周期。"
        case .usdcny:
            return "人民币汇率核心锚点，集中体现中美利差、亚洲出口竞争力以及新兴市场外资流动性松紧。"
        case .silver:
            return "兼具贵金属避险与光伏/工业属性的高弹性品种，通过金银比放大反映通胀与制造业景气共振。"
        case .natgas:
            return "北美电力与冬季供暖核心能源脉搏，反映 LNG 出口供需、数据中心用电负荷与季节性气候冲击。"
        case .rut:
            return "美国本土中小盘风险广度基准，对再融资利率、区域银行信用供给及实体经济扩张弹性极高。"
        case .nikkei:
            return "日本旗舰股市基准，融合全球出口景气、日元汇率弹性、企业治理改革与日央行政策路径。"
        case .us5y:
            return "美债曲线中段核心锚点，灵敏反映中期美联储政策利率路径、企业与消费信贷定价以及收益率曲线蝶式凸度。"
        case .us30y:
            return "超长端美债收益率基准，集中刻画财政赤字期限溢价、长期通胀锚定信誉及全球养老金机构久期配置需求。"
        case .dax:
            return "德国旗舰蓝筹股市基准，集中映射欧洲高端制造与出口景气、能源成本变化、全球贸易周期及欧央行政策预期。"
        case .eem:
            return "覆盖亚洲、拉美与欧洲新兴市场的宽基 ETF，对美元流动性周期、中国需求脉冲及全球大宗商品景气高度敏感。"
        case .xlf:
            return "美国金融板块 ETF，涵盖大型银行、保险与资本市场机构，直观反映净息差预期、收益率曲线斜率、信贷资产质量。"
        case .sol:
            return "高弹性高性能公链资产，对链上交易活跃度、加密市场风险预算扩张与全球边际美元流动性拐点具有显著放大效应。"
        case .nvda:
            return "全球 AI 算力芯片核心风向标，直接映射云巨头数据中心资本开支强度、半导体定价权与全球科技股风险偏好。"
        case .aapl:
            return "全球消费科技生态与高质量蓝筹之锚，兼具硬件换机周期、高毛利服务现金流以及震荡市中的防御配置属性。"
        case .msft:
            return "企业级云计算与 AI 软件基础设施旗舰，依托高确定性 Azure 与订阅现金流成为机构核心质量成长配置基准。"
        case .tsla:
            return "高弹性电动车、储能与自动驾驶风向标，放大反映市场动量情绪、消费端利率敏感度与前沿科技风险偏好。"
        case .tsm:
            return "全球领先先进制程晶圆代工龙头 ADR，稳居 AI 与移动芯片实体供应链核心，同时承载亚太出口与地缘风险定价。"
        case .amzn:
            return "全球电商零售与 AWS 云计算双引擎龙头，横跨美国居民消费韧性与企业级 AI 基础设施资本开支两大宏观主线。"
        }
    }

    public var correlatedPeers: [MacroAssetID] {
        switch self {
        case .us10y: return [.tlt, .dxy, .tip]
        case .dxy: return [.eurusd, .us10y, .gold]
        case .vix: return [.spx, .hyg, .rut]
        case .gold: return [.silver, .tip, .dxy]
        case .wti: return [.natgas, .copper, .us10y]
        case .ndx: return [.sox, .spx, .us10y]
        case .sox: return [.ndx, .nikkei, .copper]
        case .btc: return [.eth, .ndx, .dxy]
        case .spx: return [.ndx, .rut, .hyg]
        case .hstech: return [.usdcny, .copper, .sox]
        case .us3m: return [.us10y, .dxy, .tlt]
        case .hyg: return [.lqd, .rut, .spx]
        case .copper: return [.silver, .wti, .hstech]
        case .usdjpy: return [.nikkei, .us10y, .dxy]
        case .eth: return [.btc, .ndx, .rut]
        case .tlt: return [.us10y, .lqd, .tip]
        case .tip: return [.tlt, .lqd, .gold]
        case .lqd: return [.tlt, .hyg, .tip]
        case .eurusd: return [.dxy, .gold, .us10y]
        case .usdcny: return [.dxy, .hstech, .eurusd]
        case .silver: return [.gold, .copper, .dxy]
        case .natgas: return [.wti, .tip, .copper]
        case .rut: return [.spx, .hyg, .vix]
        case .nikkei: return [.usdjpy, .sox, .spx]
        case .us5y: return [.us10y, .us30y, .tlt]
        case .us30y: return [.tlt, .us10y, .us5y]
        case .dax: return [.spx, .nikkei, .vix]
        case .eem: return [.hstech, .dxy, .copper]
        case .xlf: return [.spx, .rut, .hyg]
        case .sol: return [.eth, .btc, .ndx]
        case .nvda: return [.sox, .tsm, .ndx]
        case .aapl: return [.ndx, .spx, .msft]
        case .msft: return [.ndx, .spx, .amzn]
        case .tsla: return [.ndx, .rut, .btc]
        case .tsm: return [.sox, .nvda, .ndx]
        case .amzn: return [.ndx, .spx, .msft]
        }
    }

    /// Top 4 strongest positive/inverse institutional peer relationships across all 36 benchmarks
    /// powering the AssetDetailSheet interactive Peer Correlation Web.
    public static func peerRelationships(
        for asset: MacroAssetID
    ) -> [(peer: MacroAssetID, correlation: Double, rationaleEN: String, rationaleZH: String)] {
        switch asset {
        case .us10y:
            return [
                (.tlt, -0.94, "Inverse bond-price duration mechanics", "长债价格与收益率高度负相关"),
                (.lqd, -0.78, "IG corporate duration tracks Treasury curve", "投资级企业债久期紧贴美债利率"),
                (.tip, -0.72, "Real-yield component drives TIPS repricing", "实际利率抬升直接压制通胀债估值"),
                (.dxy, 0.64, "Wider US yield differentials attract USD flows", "美债利差走阔吸引全球美元买盘")
            ]
        case .dxy:
            return [
                (.eurusd, -0.96, "EUR comprises ~58% of the DXY basket", "欧元在美元指数篮子中占近58%权重"),
                (.usdcny, 0.72, "Stronger broad dollar lifts USD/CNY pressure", "强美元同步推升美元兑人民币压力"),
                (.gold, -0.66, "Dollar-denominated bullion responds inversely", "以美元计价的黄金呈显著反向联动"),
                (.usdjpy, 0.65, "Trans-Pacific rate spreads anchor USD/JPY", "美日利差与强美元共振推升汇率")
            ]
        case .vix:
            return [
                (.spx, -0.82, "Put-hedging demand surges during equity drawdowns", "标普回撤直接触发机构看跌期权对冲"),
                (.rut, -0.78, "Small caps carry high sensitivity to vol spikes", "小盘股对隐含波动率飙升高度敏感"),
                (.hyg, -0.74, "Credit spreads widen alongside implied vol", "波动率跳升往往伴随高收益利差走阔"),
                (.ndx, -0.71, "Long-duration tech de-risks rapidly on VIX spikes", "恐慌升温加速长久期科技板块降杠杆")
            ]
        case .gold:
            return [
                (.silver, 0.86, "Precious-metal complex led by monetary bids", "贵金属板块受避险与货币属性高度共振"),
                (.tip, 0.69, "Lower real yields lift TIPS and bullion together", "实际利率下行同步提振 TIPS 与黄金"),
                (.dxy, -0.66, "Weaker greenback boosts non-USD gold demand", "弱美元降低非资金配置黄金成本"),
                (.eurusd, 0.62, "EUR strength aligns with softer dollar gold bids", "欧元走强对应弱美元环境利好黄金")
            ]
        case .wti:
            return [
                (.copper, 0.62, "Shared global industrial & restocking cycle", "同受全球工业补库与制造景气周期驱动"),
                (.natgas, 0.54, "Broad energy complex & power-input substitution", "大能源板块联动与电力燃料替代效应"),
                (.us10y, 0.44, "Higher energy lifts headline inflation expectations", "油价上行推升名义通胀预期与长债利率"),
                (.tip, 0.42, "Energy inflation feeds directly into CPI resets", "能源涨价直接传导至通胀保值债票息")
            ]
        case .ndx:
            return [
                (.spx, 0.93, "Mega-cap tech drives core S&P 500 capitalization", "科技巨头占据标普500核心权重与盈利引擎"),
                (.sox, 0.85, "AI semiconductor hardware leads Nasdaq beta", "AI 算力半导体周期直接牵动纳指弹性"),
                (.vix, -0.71, "Volatility compression fuels growth multiple bids", "波动率收敛释放长久期成长估值空间"),
                (.btc, 0.61, "High-beta global liquidity positioning overlap", "与比特币共享全球边际流动性风险偏好")
            ]
        case .sox:
            return [
                (.ndx, 0.85, "Core AI hardware engine inside Nasdaq 100", "作为纳斯达克核心算力硬件风向标高度联动"),
                (.spx, 0.78, "Cyclical leadership barometer for broad equities", "引领美股大盘周期与资本开支景气预期"),
                (.nikkei, 0.74, "Japan semiconductor equipment & export overlap", "日经成分与日本半导体设备供应链高度重合"),
                (.copper, 0.58, "Electrification & data-center physical buildout", "算力基建与电网铜耗形成实物景气共振")
            ]
        case .btc:
            return [
                (.eth, 0.88, "Primary digital-asset liquidity anchor", "主导加密资产整体风险预算与流动性周期"),
                (.ndx, 0.61, "Shared high-beta sensitivity to dollar liquidity", "与纳指同享美元流动性与风险偏好弹性"),
                (.dxy, -0.54, "Stronger USD tightens global offshore crypto flows", "强美元收紧离岸流动性压制加密估值"),
                (.rut, 0.52, "High-beta risk appetite across domestic & crypto", "共同反映市场边际高风险偏好扩张与收缩")
            ]
        case .spx:
            return [
                (.ndx, 0.93, "Large-cap growth leadership anchors broad US beta", "科技大盘与标普宽基走势高度同频"),
                (.rut, 0.84, "US domestic earnings & cyclical breadth link", "与罗素2000共同刻画美股企业盈利广度"),
                (.vix, -0.82, "Direct inverse link via S&P 500 option skew", "与自身隐含波动率 VIX 呈现经典强负相关"),
                (.hyg, 0.76, "Corporate earnings health anchors HY credit", "企业盈利稳健同步支撑高收益信用表现")
            ]
        case .hstech:
            return [
                (.usdcny, -0.68, "Yuan firmness relieves offshore China outflow pressure", "人民币走强缓解离岸中概与港股外资压力"),
                (.copper, 0.57, "China manufacturing & stimulus impulse barometer", "同步映射中国稳增长政策与工业需求预期"),
                (.dxy, -0.55, "Weaker USD unlocks offshore EM equity multiples", "弱美元环境打开离岸科技估值修复空间"),
                (.sox, 0.49, "Global AI hardware & cloud platform sentiment", "受全球 AI 算力与互联网资本开支情绪传导")
            ]
        case .us3m:
            return [
                (.us10y, 0.68, "Front-end policy rate anchors overall curve level", "短端政策利率中枢牵引整条美债曲线"),
                (.tlt, -0.62, "Restrictive front-end rates cap long-bond rallies", "短端利率维持高位限制超长债估值反弹"),
                (.dxy, 0.58, "Cash carry advantage supports dollar funding bids", "高无风险现金票息直接强化美元套息优势"),
                (.usdjpy, 0.56, "Short-end US–Japan carry differential driver", "美日短端利差是日元套息交易核心引擎")
            ]
        case .hyg:
            return [
                (.lqd, 0.79, "Shared corporate bond flows & credit cycle", "共享企业债市场资金流与宏观信用周期"),
                (.spx, 0.76, "Default risk mirrors broad corporate equity health", "高收益违约溢价与美股企业盈利高度同步"),
                (.rut, 0.75, "Leveraged small caps share refinancing sensitivity", "中小盘企业与高收益发行人共享再融资周期"),
                (.vix, -0.74, "Credit spreads widen swiftly during vol stress", "波动率跃升迅速引发信用利差走阔抛压")
            ]
        case .copper:
            return [
                (.silver, 0.69, "Industrial electrification & base-precious bridge", "同受光伏电网等工业金属需求高度联动"),
                (.wti, 0.62, "Global manufacturing & cyclical growth barometer", "与原油共同锚定全球实体工业扩张动能"),
                (.sox, 0.58, "AI data-center power & hardware buildout cycle", "算力中心电力配套与半导体周期相互印证"),
                (.hstech, 0.57, "Tracks Asian industrial demand & China stimulus", "紧密映射亚洲制造业景气与政策脉冲")
            ]
        case .usdjpy:
            return [
                (.nikkei, 0.72, "Weaker yen boosts Japanese exporter earnings", "日元走弱显著增厚日本出口企业盈利预期"),
                (.us10y, 0.69, "US–JGB 10Y spread drives carry positioning", "美日10年国债利差主导跨境套息资金方向"),
                (.dxy, 0.65, "JPY is the second-largest DXY constituent (~13.6%)", "日元为美元指数第二大权重货币（约13.6%）"),
                (.us3m, 0.56, "Policy-rate carry wedge sustains USD/JPY demand", "短端政策利差决定日元融资套息吸引力")
            ]
        case .eth:
            return [
                (.btc, 0.88, "High-beta follower of Bitcoin liquidity cycles", "高度跟随比特币引领的加密流动性周期"),
                (.ndx, 0.58, "Tracks global growth & speculative risk appetite", "同步反映美股成长与全球高风险偏好"),
                (.rut, 0.54, "Marginal liquidity beta across high-vol risk tiers", "与中小盘共享边际流动性的高弹性特征"),
                (.dxy, -0.51, "Tighter dollar funding compresses on-chain beta", "强美元收紧风险预算压制链上资产估值")
            ]
        case .tlt:
            return [
                (.us10y, -0.94, "Direct inverse long-duration yield sensitivity", "与10年美债收益率呈现极强反向久期关系"),
                (.lqd, 0.87, "IG corporate bonds inherit long-end rate duration", "投资级企业债共享长久期无风险利率波动"),
                (.tip, 0.82, "Real-rate movements lift nominal & TIPS together", "实际利率回落同步驱动长债与通胀债走强"),
                (.gold, 0.54, "Falling long yields lower bullion opportunity cost", "长端利率下行降低持有黄金的机会成本")
            ]
        case .tip:
            return [
                (.tlt, 0.82, "Shared Treasury duration & real-rate anchor", "共享美债无风险久期与实际利率下行红利"),
                (.lqd, 0.79, "High-grade fixed-income rate sensitivity overlap", "与投资级债券高度共享利率久期波动"),
                (.us10y, -0.72, "Rising real yields weigh on TIPS bond prices", "实际利率走高直接压制通胀保值债价格"),
                (.gold, 0.69, "Twin real-rate hedges against monetary debasement", "与黄金构成抗通胀与实际利率下行双引擎")
            ]
        case .lqd:
            return [
                (.tlt, 0.87, "Long IG corporate duration tracks Treasury curve", "长久期投资级债高度跟随美债基准走势"),
                (.lqd, 0.79, "Corporate credit spread cycle co-movement", "受宏观企业信用利差周期共同驱动"),
                (.us10y, -0.78, "Higher 10Y discount rates weigh directly on LQD", "10年美债收益率上行直接造成价格回撤")
            ]
        case .eurusd:
            return [
                (.dxy, -0.96, "Mirror image of the trade-weighted US Dollar Index", "与美元指数呈现近乎完全镜像负相关"),
                (.usdcny, -0.68, "Global USD cycles steer EUR and CNY together", "受全球美元强弱周期反向同步牵引"),
                (.gold, 0.62, "Stronger euro coincides with supportive bullion FX", "欧元走强对应弱美元环境提振黄金定价"),
                (.us10y, -0.58, "Higher US yields widen Fed–ECB spread against EUR", "美债走高拉大欧美利差压制欧元汇率")
            ]
        case .usdcny:
            return [
                (.dxy, 0.72, "Broad dollar strength pressures Asian FX fixings", "强美元同步推升亚洲外汇及人民币汇价压力"),
                (.hstech, -0.68, "Softer yuan weighs on offshore China equity multiples", "人民币承压往往抑制离岸港股科技估值"),
                (.eurusd, -0.68, "Shared inverse sensitivity to US dollar cycles", "与美元共同受美元周期反向牵引"),
                (.usdjpy, 0.61, "Regional Asian FX cross-currency co-movement", "亚洲核心货币在美元周期中存在联动外溢")
            ]
        case .silver:
            return [
                (.gold, 0.86, "High-beta precious-metal sibling via Gold/Silver", "作为高弹性贵金属与黄金保持核心强正相关"),
                (.copper, 0.69, "Solar & industrial electrification demand overlap", "兼具光伏与工业导电属性，与铜高度共振"),
                (.dxy, -0.63, "Dollar strength pressures commodity metal pricing", "强美元压制工业与贵金属整体计价中枢"),
                (.tip, 0.55, "Real-rate easing supports hard-asset inflation bids", "实际利率下行同步提振白银实物抗通胀需求")
            ]
        case .natgas:
            return [
                (.wti, 0.54, "Energy complex co-movement & thermal substitution", "大能源板块联动与电力燃料边际替代"),
                (.tip, 0.34, "Utility & heating bills pass through to headline CPI", "电价与取暖成本波动传导至名义通胀预期"),
                (.copper, 0.32, "Power-grid & data-center electrification demand", "算力中心用电负荷与电网基建周期交集"),
                (.dxy, -0.28, "USD-priced global LNG export competitiveness", "美元强弱影响全球 LNG 出口定价竞争力")
            ]
        case .rut:
            return [
                (.spx, 0.84, "Domestic US cyclical breadth & earnings beta", "与标普500共同反映美国本土盈利广度"),
                (.vix, -0.78, "Small caps de-risk sharpest during volatility spikes", "波动率跃升阶段小盘股风险出清最为剧烈"),
                (.hyg, 0.75, "Higher floating-rate leverage links small caps & HY", "浮息债务占比高使小盘股紧贴高收益信用"),
                (.ndx, 0.73, "Broad US equity risk-on capital rotation", "与纳指共享美股风险偏好与流动性扩张")
            ]
        case .nikkei:
            return [
                (.sox, 0.74, "Semiconductor equipment & global AI export link", "受日本半导体设备权重与全球算力周期驱动"),
                (.usdjpy, 0.72, "Yen depreciation boosts Nikkei exporter EPS", "日元贬值直接抬升日企海外营收换算盈利"),
                (.spx, 0.71, "Global developed-market equity allocation beta", "与标普500共享全球发达市场机构权益配置"),
                (.vix, -0.65, "Global vol spikes trigger yen carry & Nikkei unwinds", "恐慌升温叠加日元平仓易放大日股回撤")
            ]
        case .us5y:
            return [
                (.us10y, 0.94, "Tight parallel co-movement across the Treasury belly", "美债中长端收益率曲线呈现高度同步联动"),
                (.tlt, -0.88, "Inverse Treasury duration link on rate shifts", "利率变动与长债 ETF 价格呈显著反向久期关系"),
                (.us30y, 0.87, "Shared macro inflation & term-structure repricing", "共同反映宏观通胀预期与期限结构重定价"),
                (.dxy, 0.62, "Medium-term yield spreads anchor broad dollar bids", "中期美债利差走阔直接吸引全球美元买盘")
            ]
        case .us30y:
            return [
                (.tlt, -0.96, "Direct inverse anchor for 20Y+ Treasury bond duration", "作为超长债 ETF 核心定价锚呈极强反向关系"),
                (.us10y, 0.95, "Co-moves tightly with the 10Y benchmark yield", "与10年美债收益率紧密联动刻画长端利率中枢"),
                (.us5y, 0.87, "Curve-wide sensitivity to Fed & fiscal term premia", "同步受美联储路径与财政期限溢价变化牵引"),
                (.lqd, -0.81, "Long-duration IG corporate credit tracks 30Y yields", "长久期投资级企业债高度敏感于30年利率波动")
            ]
        case .dax:
            return [
                (.spx, 0.78, "Global developed-market equity risk-on co-movement", "与标普500共享全球发达市场风险偏好周期"),
                (.nikkei, 0.69, "Export-heavy industrial & automotive beta overlap", "同属出口导向型工业制造基准，周期高度呼应"),
                (.vix, -0.66, "Global implied vol spikes tighten European equity bids", "全球隐含波动率跃升往往触发欧股同步减仓"),
                (.eem, 0.61, "Shared exposure to global trade & Asian demand", "共同受益于全球贸易扩张与亚洲制造需求回暖")
            ]
        case .eem:
            return [
                (.hstech, 0.74, "China & Greater Asia form the core EEM weight", "中国及大中华科技板块构成新兴市场核心权重"),
                (.dxy, -0.68, "Stronger dollar tightens EM external liquidity", "强美元收紧新兴市场离岸美元融资与估值"),
                (.copper, 0.64, "Industrial commodity & global trade cycle proxy", "同受全球工业补库与贸易扩张周期驱动"),
                (.usdcny, -0.62, "Yuan stability anchors regional EM FX & inflows", "人民币汇价趋稳直接支撑亚洲新兴市场外资流入")
            ]
        case .xlf:
            return [
                (.spx, 0.86, "Core cyclical heavyweight inside the S&P 500", "作为标普500核心周期权重板块走势高度同频"),
                (.rut, 0.81, "Shared domestic credit & regional-bank sensitivity", "与罗素小盘共享本土信贷与实体经济景气度"),
                (.hyg, 0.73, "Tighter credit spreads strengthen bank asset quality", "信用利差收窄直接改善银行信贷与盈利预期"),
                (.vix, -0.71, "Volatility spikes depress financial risk valuations", "恐慌升温阶段金融板块风险溢价迅速走阔")
            ]
        case .sol:
            return [
                (.eth, 0.84, "High-beta smart-contract ecosystem liquidity sibling", "同属智能合约公链生态，对风险预算高度共振"),
                (.btc, 0.79, "Amplifies Bitcoin-led global crypto risk cycles", "放大跟随比特币主导的全球加密流动性周期"),
                (.ndx, 0.56, "Tracks speculative growth & tech risk appetite", "与纳指共享高弹性科技成长与流动性偏好"),
                (.dxy, -0.49, "Firmer dollar liquidity compresses high-beta crypto", "强美元收紧边际流动性压制高弹性加密资产")
            ]
        case .nvda:
            return [
                (.sox, 0.88, "Flagship weighting & cycle leader inside PHLX Semis", "作为费城半导体核心权重与算力周期绝对龙头"),
                (.tsm, 0.82, "Direct advanced-node foundry manufacturing partner", "与核心先进制程代工厂台积电形成紧密供应链共振"),
                (.ndx, 0.79, "Primary AI earnings driver for Nasdaq 100", "直接主导纳斯达克100的 AI 盈利预期与估值情绪"),
                (.msft, 0.66, "Hyperscaler AI cloud capex customer linkage", "作为核心云巨头算力买家，资本开支周期高度绑定")
            ]
        case .aapl:
            return [
                (.ndx, 0.83, "Anchor constituent driving Nasdaq 100 index beta", "作为纳斯达克100压舱石权重走势高度同频"),
                (.spx, 0.80, "Core mega-cap weighting across institutional S&P 500", "占据标普500核心权重，反映机构大盘配置动向"),
                (.msft, 0.68, "Shared quality mega-cap & ecosystem leadership flows", "同享全球高质量科技巨头与被动指数配置资金"),
                (.vix, -0.61, "Calm volatility supports mega-cap multiple stability", "低波动环境有利于龙头高确定性估值保持稳健")
            ]
        case .msft:
            return [
                (.ndx, 0.87, "Core cloud & AI weight anchoring Nasdaq 100", "作为纳指核心云计算与 AI 权重股高度联动"),
                (.spx, 0.82, "Institutional quality-growth bellwether in S&P 500", "代表标普500机构级质量成长的核心盈利基准"),
                (.amzn, 0.72, "Twin hyperscaler cloud (Azure & AWS) capex peer", "同为全球超大规模云巨头，企业 IT 需求高度同步"),
                (.aapl, 0.68, "Shared passive & defensive mega-cap capital flows", "共享全球被动与防御型科技龙头资金流")
            ]
        case .tsla:
            return [
                (.ndx, 0.67, "High-beta growth constituent inside Nasdaq 100", "作为纳指高弹性成长权重放大跟随科技趋势"),
                (.rut, 0.58, "Shared retail risk appetite & rate-sensitive beta", "与小盘股共享市场风险偏好及利率敏感度"),
                (.btc, 0.52, "High-beta momentum & retail liquidity overlap", "与比特币在动量情绪与边际流动性上高度呼应"),
                (.vix, -0.50, "Volatility jumps compress high-duration growth multiples", "恐慌抬头迅速压缩高估值高弹性成长溢价")
            ]
        case .tsm:
            return [
                (.sox, 0.87, "Cornerstone foundry inside the semiconductor index", "作为费城半导体核心代工基石与芯片周期高度同频"),
                (.nvda, 0.82, "Primary manufacturing backbone for AI accelerators", "承载核心 AI 芯片先进制程代工，订单高度绑定"),
                (.ndx, 0.76, "Tracks global hyperscaler & consumer-tech demand", "紧密映射纳指科技巨头硬件与算力采购需求"),
                (.nikkei, 0.65, "Asian semiconductor supply-chain & export overlap", "与日股半导体设备及亚洲高端出口链条共振")
            ]
        case .amzn:
            return [
                (.ndx, 0.84, "Core consumer-tech & cloud driver of Nasdaq 100", "作为纳指消费科技与云基础设施核心成分高度联动"),
                (.spx, 0.79, "Reflects broad US consumption & enterprise IT spend", "同步刻画美国居民消费韧性与企业云支出景气"),
                (.msft, 0.72, "Shared AWS vs Azure enterprise cloud demand cycle", "与微软共享超大规模云计算与 AI 商业化周期"),
                (.vix, -0.62, "Lower implied vol expands mega-cap growth appetite", "波动率回落释放机构对高质量成长龙头的风险预算")
            ]
        }
    }

    /// Concise educational 4-quadrant historical behavior playbook for each of the 36 benchmarks.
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
            return isChinese ? "美国利差优势支撑美元维持强势，压制高敏感离岸与商品定价。" : "Widening US yield differentials keep the greenback firm against cyclical peers."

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
            return isChinese ? "高利率叠加去杠杆导致估值与风险偏好同步收缩，波动幅度放大。" : "Simultaneous rate pressure and parity deleveraging compress high-multiple tech valuations."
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
            return isChinese ? "弱美元缓解离岸资金外流压力，配合估值修复弹性显著放大。" : "Softer USD eases offshore capital pressure, unlocking high-beta valuation recovery."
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
            return isChinese ? "经济过热与再通胀预期封锁降息空间，短端基准利率维持高位粘性。" : "Resilient growth delays rate cuts, keeping 3M bill yields at elevated policy levels."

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
            return isChinese ? "通胀粘性与财政发债供给压制长端价格，久期防御效果显著弱于纯粹衰退期。" : "Sticky inflation and fiscal supply limit long-bond upside compared to deflationary slowdowns."
        case (.tlt, .panicFlush):
            return isChinese ? "一旦恐慌转向增长衰退与避险买盘，超长久期美债往往展现突出的组合缓冲属性。" : "Once stress shifts toward growth fear, long-duration Treasuries often provide strong defensive convexity."
        case (.tlt, .reflation):
            return isChinese ? "长久期资产在再通胀象限最为敏感：利率上行直接转化为显著久期价格回撤。" : "High duration sensitivity makes 20Y+ Treasuries most vulnerable when reflation lifts long yields."

        // TIP
        case (.tip, .expansion):
            return isChinese ? "实际利率缓步下行推动 TIPS 稳健修复，整体温和落后高弹性权益但回撤可控。" : "Gradually declining real yields support steady TIPS appreciation with low drawdown volatility."
        case (.tip, .stagflation):
            return isChinese ? "通胀保值债的核心主场：CPI 指数化本金补偿与偏低实际利率使其显著跑赢名义长债。" : "Classic relative-strength quadrant: inflation indexation lets TIPS outperform nominal duration."
        case (.tip, .panicFlush):
            return isChinese ? "初期随实际利率跃升短暂承压，随后在衰退避险买盘与降息定价中企稳回升。" : "Briefly pressured by acute real-rate spikes before stabilizing on safe-haven policy easing bids."
        case (.tip, .reflation):
            return isChinese ? "盈亏平衡通胀走阔提供缓冲，但实际利率走高仍对久期形成结构性阻力。" : "Wider inflation breakeven cushions nominal losses, though firmer real yields cap price upside."

        // LQD
        case (.lqd, .expansion):
            return isChinese ? "利率温和下行叠加投资级信用利差收窄，LQD 兼具票息与久期资本利得。" : "Orderly yields and tight investment-grade spreads deliver balanced carry and price gains."
        case (.lqd, .stagflation):
            return isChinese ? "长端利率粘性与温和信用利差走阔相互叠加，投资级债多呈区间承压整理。" : "Sticky long yields and modest spread widening keep investment-grade returns range-bound."
        case (.lqd, .panicFlush):
            return isChinese ? "流动性紧张初期随信用利差回调，但在国债避险回流后往往快于高收益债企稳。" : "Faces initial spread widening during liquidity squeezes before Treasury bids stabilize quality credit."
        case (.lqd, .reflation):
            return isChinese ? "较高久期敞口使 LQD 对收益率上行敏感，表现通常弱于短久期与高收益信用债。" : "Longer rate duration makes IG corporate credit lag shorter-duration high yield during reflation."

        // EURUSD
        case (.eurusd, .expansion):
            return isChinese ? "全球风险偏好回暖叠加美联储宽松周期，弱美元环境往往推动欧元稳步走强。" : "Broad risk appetite and softer US rate differentials typically support steady euro appreciation."
        case (.eurusd, .stagflation):
            return isChinese ? "欧洲能源输入敏感度叠加欧美滞胀博弈，欧元易呈偏弱震荡格局。" : "Energy-import sensitivity and uneven growth weigh on EUR upside during stagflationary spells."
        case (.eurusd, .panicFlush):
            return isChinese ? "全球美元现金回补与避险需求主导外汇市场，欧元兑美元往往承受快速下行压力。" : "Global USD liquidity demand and risk aversion typically press EUR/USD sharply lower."
        case (.eurusd, .reflation):
            return isChinese ? "美国名义增长与美债利差优势突出，压制欧元在欧美利差走阔背景下震荡偏弱。" : "Wider US yield differentials and resilient American growth tend to cap EUR/USD rallies."

        // USDCNY
        case (.usdcny, .expansion):
            return isChinese ? "美元走软与跨境资本回流新兴市场，人民币汇价趋稳偏强并提振离岸资产。" : "Softer greenback and renewed EM inflows anchor yuan strength and ease offshore financial conditions."
        case (.usdcny, .stagflation):
            return isChinese ? "外需降温与中美利差博弈并存，汇价依托政策逆周期调节维持有序区间波动。" : "External trade headwinds meet managed FX policy stability, keeping USD/CNY in controlled bands."
        case (.usdcny, .panicFlush):
            return isChinese ? "强美元避险潮加大离岸人民币贬值张力，汇价往往上探政策防线区间。" : "Global dollar squeezes lift USD/CNY toward managed upper bands as capital turns defensive."
        case (.usdcny, .reflation):
            return isChinese ? "美债收益率上行扩大中美利差，推动美元/人民币偏强运行并制约离岸风险偏好。" : "Higher US yield differentials keep upward pressure on USD/CNY."

        // SILVER
        case (.silver, .expansion):
            return isChinese ? "货币宽松与光伏/制造业复苏共振，白银常以更高 Beta 跑赢黄金并压缩金银比。" : "Monetary easing plus industrial electrification fuel high-beta rallies that compress Gold/Silver."
        case (.silver, .stagflation):
            return isChinese ? "抗通胀贵金属属性提供支撑，但工业需求放缓使其弹性略逊于纯避险黄金。" : "Precious-metal inflation bids offer support, though softer manufacturing makes silver trail gold."
        case (.silver, .panicFlush):
            return isChinese ? "工业属性叠加高杠杆持仓在去杠杆期引发急跌，金银比往往迅速冲高至极端避险区。" : "Industrial beta and leveraged positioning drive sharp drawdowns, pushing Gold/Silver to extremes."
        case (.silver, .reflation):
            return isChinese ? "制造业补库与通胀升温形成双轮驱动，白银在实物再通胀周期中弹性显著。" : "Industrial restocking and rising inflation expectations unlock outsized cyclical silver momentum."

        // NATGAS
        case (.natgas, .expansion):
            return isChinese ? "工业与数据中心用电需求稳步扩张，气价走势更多由库存与季节性气候节奏主导。" : "Steady industrial and power-grid load supports demand, while inventories and weather steer swings."
        case (.natgas, .stagflation):
            return isChinese ? "能源供给瓶颈叠加电力成本传导，天然气飙升易成为放大滞胀压力的重要推手。" : "Supply bottlenecks and power-cost pass-through can amplify headline inflation and margin strain."
        case (.natgas, .panicFlush):
            return isChinese ? "工业发电需求预期下修叠加大宗去杠杆，气价波动率放大且易向边际成本回落。" : "Lower industrial power projections and commodity deleveraging weigh on prompt natural gas."
        case (.natgas, .reflation):
            return isChinese ? "制造业高负荷运转与 LNG 全球贸易活跃，为天然气价格提供较强周期底部支撑。" : "Firm industrial utilization and active global LNG flows underpin constructive cyclical pricing."

        // RUT
        case (.rut, .expansion):
            return isChinese ? "融资成本下行与经济广度扩散共振，小盘股往往迎来估值与盈利双重修复领跑。" : "Easier financing and broadening domestic growth historically spark vigorous small-cap leadership."
        case (.rut, .stagflation):
            return isChinese ? "成本黏性与较高浮息债务负担挤压盈利，罗素 2000 往往显著跑输大盘质量龙头。" : "Cost stickiness and floating-rate debt sensitivity cause small caps to lag quality large caps."
        case (.rut, .panicFlush):
            return isChinese ? "信用利差走阔与区域银行惜贷直接冲击中小盘融资，回撤幅度常大于标普 500。" : "Tighter bank credit and wider HY spreads weigh disproportionately on leveraged small caps."
        case (.rut, .reflation):
            return isChinese ? "本土周期与金融工业权重受益名义增长，但需密切观察高利率对再融资的压制阈值。" : "Domestic cyclical weights gain from nominal growth, tempered when yields tighten refinancing."

        // NIKKEI
        case (.nikkei, .expansion):
            return isChinese ? "全球风险偏好回暖与科技出口链扩张驱动外资流入，日股多呈现稳健趋势上行。" : "Global equity breadth and semiconductor export momentum attract steady foreign inflows into Tokyo."
        case (.nikkei, .stagflation):
            return isChinese ? "全球贸易放缓叠加输入性通胀压力，日股表现高度取决于日元汇率与企业回购支撑。" : "Global trade drag and import costs challenge margins, shifting focus to yen trends and buybacks."
        case (.nikkei, .panicFlush):
            return isChinese ? "日元套息急剧平仓叠加日元飙升形成双重打击，日经 225 常承受跨市场放大波动。" : "Abrupt yen appreciation during carry unwinds compounds global equity selloffs in Tokyo."
        case (.nikkei, .reflation):
            return isChinese ? "名义通胀回归、弱日元增厚出口盈利叠加日企治理改革，往往成为日股相对强势象限。" : "Domestic nominal reflation, firmer USD/JPY, and governance reforms historically favor Nikkei beta."

        // US5Y
        case (.us5y, .expansion):
            return isChinese ? "降息预期温和兑现推动中端收益率回落，直接降低企业与居民中期融资成本。" : "Orderly easing expectations pull 5Y yields lower, lowering medium-term corporate borrowing costs."
        case (.us5y, .stagflation):
            return isChinese ? "滞胀制约央行宽松节奏，5年期收益率易维持高位粘性并推高曲线蝶式凸度。" : "Sticky inflation curbs easing speed, pinning 5Y yields elevated and lifting belly convexity."
        case (.us5y, .panicFlush):
            return isChinese ? "避险买盘与降息定价共振，中端美债收益率通常率先快速下行并推动曲线牛陡。" : "Flight-to-safety bids and rapid cut pricing typically pull the 5Y belly sharply lower."
        case (.us5y, .reflation):
            return isChinese ? "强劲名义增长抬升中性利率预期，5年期收益率同步上行收紧信用定价基准。" : "Firm nominal growth lifts neutral-rate pricing, pushing 5Y yields higher across credit markets."

        // US30Y
        case (.us30y, .expansion):
            return isChinese ? "温和通胀与稳健增长锚定长期预期，30年期收益率趋于平稳或缓步下行。" : "Benign inflation expectations keep ultra-long yields anchored or drifting gently lower."
        case (.us30y, .stagflation):
            return isChinese ? "通胀粘性叠加上行财政赤字供给，推升30年期期限溢价使其难现顺畅回落。" : "Sticky inflation and fiscal issuance expand the 30Y term premium, capping bond rallies."
        case (.us30y, .panicFlush):
            return isChinese ? "流动性冲击消退后，机构长期避险配置往往压低超长端收益率提供久期缓冲。" : "Once acute liquidity stress clears, pension and haven bids pull 30Y yields lower."
        case (.us30y, .reflation):
            return isChinese ? "名义增长与通胀溢价共振是超长端最敏感阶段，30年期收益率易领涨并引发曲线熊陡。" : "Rising nominal growth and inflation premia lift 30Y yields fastest, driving bear steepening."

        // DAX
        case (.dax, .expansion):
            return isChinese ? "全球贸易回暖与温和能源成本提振欧洲工业出口，DAX 40 估值与盈利同步修复。" : "Firmer global trade and calm energy costs lift European exporter earnings and DAX multiples."
        case (.dax, .stagflation):
            return isChinese ? "能源价格粘性与外需放缓双重挤压制造利润，德国蓝筹相对美股质量股承压。" : "Elevated energy input costs and softer external demand squeeze European industrial margins."
        case (.dax, .panicFlush):
            return isChinese ? "全球去杠杆与强美元避险压制周期性出口股，DAX 40 往往伴随高波动深度回调。" : "Global deleveraging and cyclical export exposure drive sharp drawdowns across German equities."
        case (.dax, .reflation):
            return isChinese ? "全球制造业补库与资本品需求扩张为工业权重股提供强劲名义盈利支撑。" : "Global industrial restocking and capital-goods demand underpin constructive cyclical DAX gains."

        // EEM
        case (.eem, .expansion):
            return isChinese ? "弱美元与美联储宽松释放跨境资本，新兴市场往往迎来汇率与估值双击行情。" : "Softer USD and easing policy unlock capital inflows, creating classic EM expansion tailwinds."
        case (.eem, .stagflation):
            return isChinese ? "高利率叠加全球贸易减速拖累出口型经济体，内部走势向资源国与政策国分化。" : "Sticky global rates and slower trade weigh on broad EM, favoring commodity exporters over importers."
        case (.eem, .panicFlush):
            return isChinese ? "强美元现金回补触发新兴市场资金集中流出，离岸权益与本币汇价易同步承压。" : "Defensive USD squeezes spark sharp EM outflows, pressuring both equities and local currencies."
        case (.eem, .reflation):
            return isChinese ? "大宗商品景气提供盈利缓冲，但需警惕美债收益率上行与强美元的估值阻力。" : "Firmer commodity demand aids cyclical earnings, tempered by higher US yields and a firm dollar."

        // XLF
        case (.xlf, .expansion):
            return isChinese ? "低违约率、温和正斜率曲线与活跃资本市场活动共同支撑金融板块稳健上行。" : "Benign credit losses, healthy curve slope, and active dealmaking support steady financial gains."
        case (.xlf, .stagflation):
            return isChinese ? "增长放缓引发拨备担忧叠加曲线趋平，银行净息差与估值扩张空间受限。" : "Slowing growth and flatter curves curb net interest margins while lifting credit-loss scrutiny."
        case (.xlf, .panicFlush):
            return isChinese ? "信用利差急剧走阔与流动性紧张直接冲击金融估值，板块往往同步承受显著抛压。" : "Widening credit spreads and funding stress weigh directly on bank and capital-market valuations."
        case (.xlf, .reflation):
            return isChinese ? "曲线熊陡增厚净息差叠加强劲名义信贷需求，金融板块常成为再通胀期轮动主力。" : "Bear-steepening curves lift net interest margins, making financials a classic reflation leader."

        // SOL
        case (.sol, .expansion):
            return isChinese ? "充裕美元流动性推动资金向高弹性链上生态扩散，Solana 往往展现放大领涨弹性。" : "Abundant liquidity fuels rotation down the risk curve, amplifying high-beta Solana upside."
        case (.sol, .stagflation):
            return isChinese ? "风险预算收缩阶段高弹性山寨公链承压显著，波动率远高于比特币与主流权益。" : "Tighter risk budgets weigh heavily on high-beta Layer-1 tokens relative to Bitcoin."
        case (.sol, .panicFlush):
            return isChinese ? "跨资产去杠杆与链上清算共振，Solana 通常录得高于大盘的剧烈回撤波动。" : "Cross-asset deleveraging and leveraged liquidations typically trigger outsized Solana drawdowns."
        case (.sol, .reflation):
            return isChinese ? "高利率压制高风险溢价，走势高度依赖比特币动量与全球边际流动性边际改善。" : "Higher discount rates cap speculative multiples, keeping returns tied to net liquidity shifts."

        // NVDA
        case (.nvda, .expansion):
            return isChinese ? "低贴现率叠加云巨头 AI 资本开支扩张，盈利上修与估值弹性形成强劲双击。" : "Benign discount rates plus accelerating AI data-center capex fuel powerful earnings and multiple gains."
        case (.nvda, .stagflation):
            return isChinese ? "宏观放缓引发资本开支增速审视，高预期估值端易出现阶段性高波动消化。" : "Macro deceleration triggers scrutiny of hyperscaler capex pacing, elevating valuation volatility."
        case (.nvda, .panicFlush):
            return isChinese ? "作为机构高拥挤高弹性算力龙头，系统性降杠杆期往往伴随剧烈流动性回撤。" : "High-beta institutional crowding exposes NVDA to sharp swings during systematic deleveraging."
        case (.nvda, .reflation):
            return isChinese ? "刚性算力需求与强劲营收增速对冲利率上行，但高估值仍对长端美债飙升敏感。" : "Strong AI compute earnings cushion higher yields, though rapid rate spikes cap multiples."

        // AAPL
        case (.aapl, .expansion):
            return isChinese ? "温和利率与稳健消费需求支撑生态变现，苹果通常展现低波动稳健复利走势。" : "Benign yields and resilient consumer demand support steady compounding across hardware and services."
        case (.aapl, .stagflation):
            return isChinese ? "充沛现金流与持续回购赋予防御避风港属性，往往在滞胀期跑赢高弹性成长股。" : "Fortress cash flows and steady buybacks often make Apple a relative quality haven inside tech."
        case (.aapl, .panicFlush):
            return isChinese ? "虽难完全免受指数被动抛压，但优质资产负债表使其回撤通常浅于高 Beta 科技股。" : "Exposed to passive index selling, yet balance-sheet quality typically cushions drawdowns vs peers."
        case (.aapl, .reflation):
            return isChinese ? "名义消费韧性与定价权提供盈利支撑，但长久期估值端易跑输强周期价值板块。" : "Pricing power supports steady earnings, though multiples tend to lag cyclical value sectors."

        // MSFT
        case (.msft, .expansion):
            return isChinese ? "企业云支出扩张叠加温和贴现率，高质量 AI 订阅盈利推动估值与股价稳步走高。" : "Expanding enterprise cloud budgets and calm yields lift recurring AI and software multiples."
        case (.msft, .stagflation):
            return isChinese ? "任务关键型企业软件与现金流确定性突出，往往成为机构防御科技配置的核心首选。" : "Mission-critical enterprise subscriptions and AAA balance-sheet strength anchor relative resilience."
        case (.msft, .panicFlush):
            return isChinese ? "去杠杆冲击下随宽基同步回撤，但高粘性经常性收入常使其成为率先企稳的龙头。" : "Pulls back with broad equities during risk-off waves, though recurring revenue aids early stabilization."
        case (.msft, .reflation):
            return isChinese ? "企业名义 IT 预算韧性与 AI 商业化抵消部分利率阻力，整体表现趋于稳健平衡。" : "Nominal IT spending resilience and AI monetization partially offset rising long-end discount rates."

        // TSLA
        case (.tsla, .expansion):
            return isChinese ? "融资利率下行提振车贷需求与高久期成长溢价，特斯拉往往呈现显著高弹性领涨。" : "Lower financing rates boost auto affordability and long-duration growth multiples simultaneously."
        case (.tsla, .stagflation):
            return isChinese ? "高利率挤压消费端月供能力叠加供应链成本压力，盈利预期与波动率双向承压。" : "Elevated borrowing costs and cost stickiness weigh on vehicle demand and margin elasticity."
        case (.tsla, .panicFlush):
            return isChinese ? "高 Beta 动量属性在恐慌去杠杆阶段被迅速放大，回撤幅度通常显著高于纳指。" : "High-beta momentum positioning amplifies downside swings sharply during acute risk-off flushes."
        case (.tsla, .reflation):
            return isChinese ? "需求韧性与自动驾驶叙事提供阶段性弹性，但美债收益率上行直接压制高估值空间。" : "Growth narratives spark tactical rallies, though rising yields impose friction on long-dated multiples."

        // TSM
        case (.tsm, .expansion):
            return isChinese ? "全球 AI 与消费电子晶圆产能利用率爬坡，配合弱美元外资回流展现强劲趋势。" : "Rising leading-edge fab utilization and softer-USD foreign inflows drive strong cyclical upside."
        case (.tsm, .stagflation):
            return isChinese ? "终端电子库存消化放缓压制传统制程，先进制程 AI 订单成为核心盈利护城河。" : "Softer consumer-electronics demand weighs on mature nodes while leading-edge AI orders cushion margins."
        case (.tsm, .panicFlush):
            return isChinese ? "受全球半导体高 Beta 去杠杆与离岸亚太风险偏好收缩双重影响，波动显著放大。" : "Global semiconductor deleveraging and offshore Asia risk aversion amplify drawdown volatility."
        case (.tsm, .reflation):
            return isChinese ? "全球制造业与算力硬件资本开支景气支撑代工定价权，相对纯软件成长更具韧性。" : "Firm global hardware capex and pricing power support earnings momentum relative to pure software."

        // AMZN
        case (.amzn, .expansion):
            return isChinese ? "美国居民消费健康叠加 AWS 云支出加速，双重增长引擎驱动显著经营杠杆释放。" : "Healthy US consumption and accelerating AWS workloads unlock strong operating leverage."
        case (.amzn, .stagflation):
            return isChinese ? "物流与成本粘性考验零售利润率，高毛利云服务与广告业务提供关键盈利缓冲。" : "Cost inflation tests retail margins, while high-margin AWS and advertising cushion total profit."
        case (.amzn, .panicFlush):
            return isChinese ? "消费预期转弱与长久期估值收缩叠加，回撤深度往往介于防御巨头与高 Beta 芯片之间。" : "Softer consumption outlook and multiple compression weigh on shares during broad de-risking."
        case (.amzn, .reflation):
            return isChinese ? "强劲名义零售额与企业数字化投入支撑营收增长，对冲部分长端收益率上行压力。" : "Resilient nominal retail sales and enterprise cloud demand help offset higher discount rates."
        }
    }

    /// Convenience alias forwarding directly to `regimePlaybook(for:isChinese:)`.
    public func playbook(for regime: MacroRegime, isChinese: Bool) -> String {
        regimePlaybook(for: regime, isChinese: isChinese)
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
        guard price.isFinite, high30D.isFinite, low30D.isFinite else { return 0.5 }
        let span = high30D - low30D
        guard span.isFinite, span > 1e-9 else { return 0.5 }
        let raw = (price - low30D) / span
        guard raw.isFinite else { return 0.5 }
        return min(max(raw, 0.0), 1.0)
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
        // `last` mirrors quoteMap's uniquingKeysWith `latest`: when persisted/merged data contains
        // duplicate asset entries, both accessors resolve to the same most-recent quote.
        quotes.last { $0.asset == id }
    }

    public var quoteMap: [MacroAssetID: AssetQuote] {
        Dictionary(quotes.map { ($0.asset, $0) }, uniquingKeysWith: { _, latest in latest })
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
