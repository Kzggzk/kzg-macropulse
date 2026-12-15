import Foundation

public enum MacroWatchlistDesk: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case all24
    case pinned
    case asiaChinaDesk
    case usTechLiquidity
    case inflationCommodities
    case creditRecession
    case aiMegaCap
    case europeGlobal

    public var id: String { rawValue }

    public var iconName: String {
        switch self {
        case .all24: return "globe.americas"
        case .pinned: return "star.fill"
        case .asiaChinaDesk: return "building.2.crop.circle"
        case .usTechLiquidity: return "cpu"
        case .inflationCommodities: return "flame"
        case .creditRecession: return "shield.lefthalf.filled"
        case .aiMegaCap: return "sparkles"
        case .europeGlobal: return "globe.europe.africa"
        }
    }

    public func title(isChinese: Bool) -> String {
        switch self {
        case .all24:
            return isChinese ? "全部 36 项" : "All 36"
        case .pinned:
            return isChinese ? "已置顶" : "Pinned"
        case .asiaChinaDesk:
            return isChinese ? "亚太宏观" : "Asia & China"
        case .usTechLiquidity:
            return isChinese ? "美股流动性" : "US Tech & AI"
        case .inflationCommodities:
            return isChinese ? "通胀商品" : "Inflation & Real"
        case .creditRecession:
            return isChinese ? "信用与衰退" : "Credit & Cycle"
        case .aiMegaCap:
            return isChinese ? "AI 龙头" : "AI & Mega-Cap"
        case .europeGlobal:
            return isChinese ? "欧亚新兴" : "Europe & EM"
        }
    }

    public func subtitle(isChinese: Bool) -> String {
        switch self {
        case .all24:
            return isChinese
                ? "覆盖 8 大宏观类别的 36 项全球实时基准全景雷达。"
                : "Complete 36-benchmark global cross-asset radar across all 8 macro classes."
        case .pinned:
            return isChinese
                ? "您手动星标置顶的核心观察基准，随时一键追踪。"
                : "Your starred macro benchmarks pinned for instant desk monitoring."
        case .asiaChinaDesk:
            return isChinese
                ? "恒生科技、人民币与日元套息汇率、日经、金铜及美债美元融资锚。"
                : "Offshore HK tech, CNY/JPY carry FX, Nikkei, bullion, copper & US funding anchors."
        case .usTechLiquidity:
            return isChinese
                ? "纳指、费城半导体、标普 500、10 年美债贴现率、VIX、美元与加密流动性。"
                : "Nasdaq 100, PHLX Semis, S&P 500, 10Y discount rate, VIX, DXY & crypto liquidity."
        case .inflationCommodities:
            return isChinese
                ? "原油天然气、金银铜实物链叠加 TIPS 通胀保值债与美债美元主线。"
                : "Energy, precious & industrial metals paired with TIPS breakevens and dollar yield drivers."
        case .creditRecession:
            return isChinese
                ? "高收益与投资级信用债、罗素小盘、10Y-3M 曲线、长债 TLT、恐慌与黄金。"
                : "HY/IG credit spreads, Russell small caps, 10Y–3M yield curve, TLT, VIX & gold."
        case .aiMegaCap:
            return isChinese
                ? "英伟达、台积电、微软、苹果、亚马逊、特斯拉与费城半导体、纳指 100。"
                : "NVIDIA, TSMC, Microsoft, Apple, Amazon, Tesla paired with PHLX Semis & Nasdaq 100."
        case .europeGlobal:
            return isChinese
                ? "德国 DAX40、新兴市场、日经、恒生科技叠加欧元、人民币、日元与美元指数。"
                : "Germany DAX 40, EM equities, Nikkei, Hang Seng Tech paired with EUR, CNY, JPY & DXY."
        }
    }

    public func assets(pinned: [MacroAssetID]) -> [MacroAssetID] {
        switch self {
        case .all24:
            return MacroAssetID.allCases
        case .pinned:
            var seen = Set<MacroAssetID>()
            return pinned.filter { seen.insert($0).inserted }
        case .asiaChinaDesk:
            return [.hstech, .usdcny, .usdjpy, .nikkei, .gold, .copper, .us10y, .dxy]
        case .usTechLiquidity:
            return [.ndx, .sox, .spx, .us10y, .vix, .dxy, .btc, .eth]
        case .inflationCommodities:
            return [.wti, .natgas, .gold, .silver, .copper, .tip, .us10y, .dxy]
        case .creditRecession:
            return [.hyg, .lqd, .rut, .tlt, .us10y, .us3m, .vix, .gold]
        case .aiMegaCap:
            return [.nvda, .tsm, .msft, .aapl, .amzn, .tsla, .sox, .ndx]
        case .europeGlobal:
            return [.dax, .eem, .nikkei, .hstech, .eurusd, .usdcny, .usdjpy, .dxy]
        }
    }
}
