import Foundation

public enum MoverSortMode: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case oneDay
    case thirtyDay
    case zScore

    public var id: String { rawValue }

    public func label(isChinese: Bool) -> String {
        switch self {
        case .oneDay: return isChinese ? "1日涨跌" : "1D"
        case .thirtyDay: return isChinese ? "30日涨跌" : "30D"
        case .zScore: return isChinese ? "Z值偏离" : "Z-Score"
        }
    }
}

public struct RankedMover: Identifiable, Hashable, Sendable {
    public let id: String
    public let asset: MacroAssetID
    public let quote: AssetQuote
    public let metricValue: Double
    public let formattedMetric: String
    public let isPositive: Bool
    public let zScore: Double

    public init(
        id: String,
        asset: MacroAssetID,
        quote: AssetQuote,
        metricValue: Double,
        formattedMetric: String,
        isPositive: Bool,
        zScore: Double
    ) {
        self.id = id
        self.asset = asset
        self.quote = quote
        self.metricValue = metricValue
        self.formattedMetric = formattedMetric
        self.isPositive = isPositive
        self.zScore = zScore
    }
}

public struct TopMoversSummary: Hashable, Sendable {
    public let mode: MoverSortMode
    public let gainers: [RankedMover]
    public let losers: [RankedMover]
    public let stretched: [RankedMover]
    public let advancingCount: Int
    public let decliningCount: Int

    public init(
        mode: MoverSortMode,
        gainers: [RankedMover],
        losers: [RankedMover],
        stretched: [RankedMover],
        advancingCount: Int,
        decliningCount: Int
    ) {
        self.mode = mode
        self.gainers = gainers
        self.losers = losers
        self.stretched = stretched
        self.advancingCount = advancingCount
        self.decliningCount = decliningCount
    }
}

public enum TopMoversEngine: Sendable {
    public static func rank(
        snapshot: MarketSnapshot,
        mode: MoverSortMode,
        limit: Int = 5
    ) -> TopMoversSummary {
        let safeLimit = max(0, limit)
        let quotesByAsset = Dictionary(
            snapshot.quotes.map { ($0.asset, $0) },
            uniquingKeysWith: { _, latest in latest }
        )

        let entries: [RankedMover] = MacroAssetID.allCases.compactMap { asset -> RankedMover? in
            guard let quote = quotesByAsset[asset] else { return nil }
            let rawZ = TechnicalIndicators.zScore30D(points: quote.history, spotPrice: quote.price)
            let zScore = rawZ.isFinite ? rawZ : 0.0

            let metricValue: Double
            let formattedMetric: String
            switch mode {
            case .oneDay:
                let raw = quote.change1DPercent.isFinite ? quote.change1DPercent : 0.0
                metricValue = raw
                formattedMetric = MacroFormatting.signedPercent(raw, decimals: 2)
            case .thirtyDay:
                let raw = quote.change30DPercent.isFinite ? quote.change30DPercent : 0.0
                metricValue = raw
                formattedMetric = MacroFormatting.signedPercent(raw, decimals: 2)
            case .zScore:
                metricValue = zScore
                formattedMetric = formatZScore(zScore)
            }

            return RankedMover(
                id: asset.rawValue,
                asset: asset,
                quote: quote,
                metricValue: metricValue,
                formattedMetric: formattedMetric,
                isPositive: metricValue >= 0.0,
                zScore: zScore
            )
        }

        let advancingCount = entries.reduce(0) { count, item in
            count + (item.metricValue > 0.0 ? 1 : 0)
        }
        let decliningCount = entries.reduce(0) { count, item in
            count + (item.metricValue < 0.0 ? 1 : 0)
        }

        let gainers = Array(
            entries
                .filter { $0.metricValue > 0.0 }
                .sorted { lhs, rhs in
                    if lhs.metricValue != rhs.metricValue {
                        return lhs.metricValue > rhs.metricValue
                    }
                    return lhs.asset.shortTicker < rhs.asset.shortTicker
                }
                .prefix(safeLimit)
        )

        let losers = Array(
            entries
                .filter { $0.metricValue < 0.0 }
                .sorted { lhs, rhs in
                    if lhs.metricValue != rhs.metricValue {
                        return lhs.metricValue < rhs.metricValue
                    }
                    return lhs.asset.shortTicker < rhs.asset.shortTicker
                }
                .prefix(safeLimit)
        )

        let stretched = Array(
            entries
                .sorted { lhs, rhs in
                    let lhsAbs = abs(lhs.zScore)
                    let rhsAbs = abs(rhs.zScore)
                    if lhsAbs != rhsAbs {
                        return lhsAbs > rhsAbs
                    }
                    if abs(lhs.metricValue) != abs(rhs.metricValue) {
                        return abs(lhs.metricValue) > abs(rhs.metricValue)
                    }
                    return lhs.asset.shortTicker < rhs.asset.shortTicker
                }
                .prefix(safeLimit)
                .map { item in
                    RankedMover(
                        id: item.id,
                        asset: item.asset,
                        quote: item.quote,
                        metricValue: item.zScore,
                        formattedMetric: formatZScore(item.zScore),
                        isPositive: item.zScore >= 0.0,
                        zScore: item.zScore
                    )
                }
        )

        return TopMoversSummary(
            mode: mode,
            gainers: gainers,
            losers: losers,
            stretched: stretched,
            advancingCount: advancingCount,
            decliningCount: decliningCount
        )
    }

    private static func formatZScore(_ value: Double) -> String {
        guard value.isFinite else { return "--" }
        let normalized = abs(value) < 0.005 ? 0.0 : value
        let sign = normalized > 0.0 ? "+" : ""
        return "\(sign)\(String(format: "%.2f", normalized))σ"
    }
}

public enum MacroSearchCategory: String, Hashable, Sendable {
    case asset
    case ratio
    case quadrant
    case tool
}

public struct MacroSearchResult: Identifiable, Hashable, Sendable {
    public let id: String
    public let category: MacroSearchCategory
    public let titleEN: String
    public let titleZH: String
    public let subtitleEN: String
    public let subtitleZH: String
    public let badge: String
    public let assetID: MacroAssetID?
    public let ratioBreadthID: String?
    public let regime: MacroRegime?
    public let deepLinkPath: String?

    public init(
        id: String,
        category: MacroSearchCategory,
        titleEN: String,
        titleZH: String,
        subtitleEN: String,
        subtitleZH: String,
        badge: String,
        assetID: MacroAssetID? = nil,
        ratioBreadthID: String? = nil,
        regime: MacroRegime? = nil,
        deepLinkPath: String? = nil
    ) {
        self.id = id
        self.category = category
        self.titleEN = titleEN
        self.titleZH = titleZH
        self.subtitleEN = subtitleEN
        self.subtitleZH = subtitleZH
        self.badge = badge
        self.assetID = assetID
        self.ratioBreadthID = ratioBreadthID
        self.regime = regime
        self.deepLinkPath = deepLinkPath
    }

    public func title(isChinese: Bool) -> String {
        isChinese ? titleZH : titleEN
    }

    public func subtitle(isChinese: Bool) -> String {
        isChinese ? subtitleZH : subtitleEN
    }
}

public enum MacroSearchEngine: Sendable {
    private static let posixLocale = Locale(identifier: "en_US_POSIX")

    private struct SearchField: Sendable {
        let text: String
        let weight: Int
        let allowFuzzy: Bool
    }

    private struct IndexedItem: Sendable {
        let result: MacroSearchResult
        let fields: [SearchField]
        let order: Int
    }

    private struct ScoredItem: Sendable {
        let result: MacroSearchResult
        let score: Int
        let categoryRank: Int
        let order: Int
    }

    private struct QueryToken: Sendable {
        let folded: String
        let compact: String
    }

    private struct ToolSpec: Sendable {
        let id: String
        let titleEN: String
        let titleZH: String
        let subtitleEN: String
        let subtitleZH: String
        let badge: String
        let path: String
        let keywords: String
    }

    private struct RatioSpec: Sendable {
        let breadthID: String
        let badge: String
        let titleEN: String
        let titleZH: String
        let descEN: String
        let descZH: String
        let reading: String?
        let keywords: String
    }

    public static func search(
        query: String,
        snapshot: MarketSnapshot
    ) -> [MacroSearchResult] {
        let quotesByAsset = Dictionary(
            snapshot.quotes.map { ($0.asset, $0) },
            uniquingKeysWith: { _, latest in latest }
        )
        let catalog = buildCatalog(quotesByAsset: quotesByAsset)

        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return catalog.map(\.result)
        }

        let foldedQuery = fold(trimmed)
        let compactQuery = compactToken(foldedQuery)
        guard !foldedQuery.isEmpty, !compactQuery.isEmpty else {
            return []
        }

        let queryTokens: [QueryToken] = foldedQuery
            .split(whereSeparator: { $0.isWhitespace })
            .compactMap { part -> QueryToken? in
                let token = String(part)
                let compact = compactToken(token)
                guard !token.isEmpty, !compact.isEmpty else { return nil }
                return QueryToken(folded: token, compact: compact)
            }

        guard !queryTokens.isEmpty else { return [] }

        var matches: [ScoredItem] = []
        matches.reserveCapacity(catalog.count)

        for item in catalog {
            let fullScore = bestFieldScore(
                queryFolded: foldedQuery,
                queryCompact: compactQuery,
                fields: item.fields
            )

            let tokenScore: Int
            if queryTokens.count > 1 {
                var sum = 0
                var allMatched = true
                for token in queryTokens {
                    let s = bestFieldScore(
                        queryFolded: token.folded,
                        queryCompact: token.compact,
                        fields: item.fields
                    )
                    if s <= 0 {
                        allMatched = false
                        break
                    }
                    sum += s
                }
                tokenScore = allMatched ? (sum / queryTokens.count) : 0
            } else {
                tokenScore = 0
            }

            let finalScore = max(fullScore, tokenScore)
            if finalScore > 0 {
                matches.append(
                    ScoredItem(
                        result: item.result,
                        score: finalScore,
                        categoryRank: categoryPriority(item.result.category),
                        order: item.order
                    )
                )
            }
        }

        matches.sort { lhs, rhs in
            if lhs.score != rhs.score {
                return lhs.score > rhs.score
            }
            if lhs.categoryRank != rhs.categoryRank {
                return lhs.categoryRank < rhs.categoryRank
            }
            return lhs.order < rhs.order
        }

        return matches.map(\.result)
    }

    private static func categoryPriority(_ category: MacroSearchCategory) -> Int {
        switch category {
        case .asset: return 0
        case .tool: return 1
        case .ratio: return 2
        case .quadrant: return 3
        }
    }

    private static func buildCatalog(quotesByAsset: [MacroAssetID: AssetQuote]) -> [IndexedItem] {
        var items: [IndexedItem] = []
        items.reserveCapacity(MacroAssetID.allCases.count + 20)
        var order = 0

        for entry in quickToolEntries() {
            items.append(IndexedItem(result: entry.result, fields: entry.fields, order: order))
            order += 1
        }

        for asset in MacroAssetID.allCases {
            let subtitleEN = "\(asset.category.titleEN) · \(asset.yahooSymbol)"
            let subtitleZH = "\(asset.category.titleZH) · \(asset.yahooSymbol)"

            let result = MacroSearchResult(
                id: "asset_\(asset.shortTicker.lowercased())",
                category: .asset,
                titleEN: asset.englishName,
                titleZH: asset.chineseName,
                subtitleEN: subtitleEN,
                subtitleZH: subtitleZH,
                badge: asset.shortTicker,
                assetID: asset
            )

            let fields: [SearchField] = [
                SearchField(text: asset.shortTicker, weight: 500, allowFuzzy: true),
                SearchField(text: asset.yahooSymbol, weight: 460, allowFuzzy: true),
                SearchField(text: asset.englishName, weight: 420, allowFuzzy: true),
                SearchField(text: asset.compactNameEN, weight: 410, allowFuzzy: true),
                SearchField(text: asset.chineseName, weight: 420, allowFuzzy: true),
                SearchField(text: asset.compactNameZH, weight: 410, allowFuzzy: true),
                SearchField(text: asset.category.titleEN, weight: 220, allowFuzzy: false),
                SearchField(text: asset.category.titleZH, weight: 220, allowFuzzy: false),
                SearchField(text: asset.category.rawValue, weight: 200, allowFuzzy: false)
            ]

            items.append(IndexedItem(result: result, fields: fields, order: order))
            order += 1
        }

        for entry in breadthRatioEntries(quotesByAsset: quotesByAsset) {
            items.append(IndexedItem(result: entry.result, fields: entry.fields, order: order))
            order += 1
        }

        for regime in MacroRegime.allCases {
            let profile = regime.encyclopediaProfile
            let badge = String(regime.code.prefix(2))
            let result = MacroSearchResult(
                id: "quadrant_\(regime.rawValue)",
                category: .quadrant,
                titleEN: regime.titleEN,
                titleZH: regime.titleZH,
                subtitleEN: profile.taglineEN,
                subtitleZH: profile.taglineZH,
                badge: badge,
                regime: regime
            )
            let fields: [SearchField] = [
                SearchField(text: badge, weight: 380, allowFuzzy: false),
                SearchField(text: regime.code, weight: 360, allowFuzzy: false),
                SearchField(text: regime.titleEN, weight: 380, allowFuzzy: true),
                SearchField(text: regime.titleZH, weight: 380, allowFuzzy: true),
                SearchField(text: regime.shortTagEN, weight: 350, allowFuzzy: true),
                SearchField(text: regime.shortTagZH, weight: 350, allowFuzzy: true),
                SearchField(text: regime.rawValue, weight: 300, allowFuzzy: false),
                SearchField(text: profile.taglineEN, weight: 220, allowFuzzy: false),
                SearchField(text: profile.taglineZH, weight: 220, allowFuzzy: false),
                SearchField(text: "quadrant regime cycle 象限 周期 宏观", weight: 150, allowFuzzy: false)
            ]
            items.append(IndexedItem(result: result, fields: fields, order: order))
            order += 1
        }

        return items
    }

    private static func quickToolEntries() -> [(result: MacroSearchResult, fields: [SearchField])] {
        let specs: [ToolSpec] = [
            ToolSpec(
                id: "tool_yield_curve",
                titleEN: "Yield Curve",
                titleZH: "美债收益率曲线",
                subtitleEN: "Live 4-tenor Treasury curve (3M · 5Y · 10Y · 30Y)",
                subtitleZH: "四期限实时美债曲线（3M · 5Y · 10Y · 30Y）",
                badge: "CURVE",
                path: "yield-curve",
                keywords: "yield curve treasury term structure 3m 5y 10y 30y butterfly steepener 美债 收益率 曲线 期限结构 蝶式"
            ),
            ToolSpec(
                id: "tool_macro_arena",
                titleEN: "Macro Arena",
                titleZH: "宏观竞技场",
                subtitleEN: "Daily educational calls, 12-crisis quiz & 8 medals",
                subtitleZH: "每日趋势预判、12大危机盲测与8枚勋章",
                badge: "ARENA",
                path: "arena",
                keywords: "macro arena arcade quiz time machine daily call medal xp rank 竞技场 预判 盲测 危机 勋章 问答"
            ),
            ToolSpec(
                id: "tool_morning_ritual",
                titleEN: "Morning Ritual",
                titleZH: "晨间 60 秒简报",
                subtitleEN: "60-second 5-card daily briefing & check-in streak",
                subtitleZH: "60秒五卡每日简报与连续打卡记录",
                badge: "RITUAL",
                path: "ritual",
                keywords: "morning ritual brief briefing daily checkin check-in streak deck 60s 晨间 简报 打卡 连胜"
            ),
            ToolSpec(
                id: "tool_stress_compare",
                titleEN: "Stress Compare",
                titleZH: "压力情景对比",
                subtitleEN: "Side-by-side 6-factor shock & crisis simulator",
                subtitleZH: "六因子宏观冲击与历史危机双栏对比",
                badge: "STRESS",
                path: "stress/compare",
                keywords: "stress compare lab shock scenario crisis simulation sensitivity 压力测试 情景 对比 冲击 危机 实验室"
            ),
            ToolSpec(
                id: "tool_asset_duel",
                titleEN: "Asset Duel",
                titleZH: "资产对决 PK",
                subtitleEN: "Head-to-head Base-100 & ratio comparison",
                subtitleZH: "双资产基期100归一化与比值相关性PK",
                badge: "DUEL",
                path: "duel",
                keywords: "asset duel pk vs versus head to head compare pair indexed correlation 对决 资产对比 比较 归一化 比值"
            ),
            ToolSpec(
                id: "tool_regime_ledger",
                titleEN: "Regime Ledger",
                titleZH: "象限演进账本",
                subtitleEN: "90-day realized regime tape & session deltas",
                subtitleZH: "90天已实现象限历史记录与日度变动",
                badge: "LEDGER",
                path: "ledger",
                keywords: "regime ledger history tape 90 day log checkpoint delta 账本 象限 历史 记录 轨迹"
            ),
            ToolSpec(
                id: "tool_alerts",
                titleEN: "Alerts",
                titleZH: "宏观预警规则",
                subtitleEN: "Custom price, spread & stress threshold rules",
                subtitleZH: "自定义价格、利差与压力指数阈值提醒",
                badge: "ALERTS",
                path: "alerts",
                keywords: "alerts alarm threshold rule notification trigger watch 预警 提醒 警报 规则 阈值"
            )
        ]

        return specs.map { spec in
            let result = MacroSearchResult(
                id: spec.id,
                category: .tool,
                titleEN: spec.titleEN,
                titleZH: spec.titleZH,
                subtitleEN: spec.subtitleEN,
                subtitleZH: spec.subtitleZH,
                badge: spec.badge,
                deepLinkPath: spec.path
            )
            let fields: [SearchField] = [
                SearchField(text: spec.titleEN, weight: 450, allowFuzzy: true),
                SearchField(text: spec.titleZH, weight: 450, allowFuzzy: true),
                SearchField(text: spec.badge, weight: 400, allowFuzzy: true),
                SearchField(text: spec.path, weight: 320, allowFuzzy: false),
                SearchField(text: spec.keywords, weight: 240, allowFuzzy: false)
            ]
            return (result: result, fields: fields)
        }
    }

    private static func breadthRatioEntries(
        quotesByAsset: [MacroAssetID: AssetQuote]
    ) -> [(result: MacroSearchResult, fields: [SearchField])] {
        let curveReading: String? = {
            guard let us10y = quotesByAsset[.us10y]?.price,
                  let us3m = quotesByAsset[.us3m]?.price,
                  us10y.isFinite, us3m.isFinite else { return nil }
            let bps = (us10y - us3m) * 100.0
            let normalized = abs(bps) < 0.5 ? 0.0 : bps
            let sign = normalized > 0.0 ? "+" : ""
            return "\(sign)\(String(format: "%.0f", normalized)) bps"
        }()

        let hygReading: String? = quotesByAsset[.hyg].flatMap { quote -> String? in
            quote.change30DPercent.isFinite
                ? "\(MacroFormatting.signedPercent(quote.change30DPercent, decimals: 1)) (30D)"
                : nil
        }

        let cuAuReading: String? = {
            guard let copper = quotesByAsset[.copper]?.price,
                  let gold = quotesByAsset[.gold]?.price,
                  copper.isFinite, gold.isFinite, gold > 1e-6 else { return nil }
            return String(format: "%.2f", (copper / gold) * 1_000.0)
        }()

        let jpyReading: String? = quotesByAsset[.usdjpy].flatMap { quote -> String? in
            quote.price.isFinite ? String(format: "¥%.1f", quote.price) : nil
        }

        let auAgReading: String? = {
            guard let gold = quotesByAsset[.gold]?.price,
                  let silver = quotesByAsset[.silver]?.price,
                  gold.isFinite, silver.isFinite, silver > 1e-6 else { return nil }
            return String(format: "%.1fx", gold / silver)
        }()

        let rutSpxReading: String? = relativeSpread30D(
            legA: .rut,
            legB: .spx,
            quotesByAsset: quotesByAsset
        )

        let hygLqdReading: String? = relativeSpread30D(
            legA: .hyg,
            legB: .lqd,
            quotesByAsset: quotesByAsset
        )

        let tipTltReading: String? = relativeSpread30D(
            legA: .tip,
            legB: .tlt,
            quotesByAsset: quotesByAsset
        )

        let specs: [RatioSpec] = [
            RatioSpec(
                breadthID: "breadth_curve_10y_3m",
                badge: "10Y-3M",
                titleEN: "Yield Curve Slope",
                titleZH: "美债期限利差",
                descEN: "Treasury spread",
                descZH: "美债利差",
                reading: curveReading,
                keywords: "10y 3m 10y3m yield curve slope spread inversion recession tnx irx 美债 利差 曲线 倒挂"
            ),
            RatioSpec(
                breadthID: "breadth_hyg_credit",
                badge: "HYG",
                titleEN: "High-Yield Credit",
                titleZH: "高收益信用脉搏",
                descEN: "Credit pulse",
                descZH: "信用脉搏",
                reading: hygReading,
                keywords: "hyg high yield junk credit bond spread pulse ratio 高收益 信用债 利差"
            ),
            RatioSpec(
                breadthID: "breadth_copper_gold",
                badge: "CU/AU",
                titleEN: "Copper / Gold Ratio",
                titleZH: "铜金比增长脉冲",
                descEN: "Growth ratio",
                descZH: "增长脉冲",
                reading: cuAuReading,
                keywords: "cu au cuau copper gold ratio growth dr copper industrial 铜金比 铜 黄金 增长 工业"
            ),
            RatioSpec(
                breadthID: "breadth_usdjpy_carry",
                badge: "USD/JPY",
                titleEN: "Yen Carry Tension",
                titleZH: "日元套息张力",
                descEN: "Carry gauge",
                descZH: "套息指标",
                reading: jpyReading,
                keywords: "usdjpy usd jpy yen carry trade boj tension ratio 日元 套息 汇率 日央行"
            ),
            RatioSpec(
                breadthID: "breadth_gold_silver",
                badge: "AU/AG",
                titleEN: "Gold / Silver Ratio",
                titleZH: "金银比避险温度",
                descEN: "Metals ratio",
                descZH: "贵金属比值",
                reading: auAgReading,
                keywords: "au ag auag gold silver ratio gsr precious safe haven 金银比 黄金 白银 避险"
            ),
            RatioSpec(
                breadthID: "breadth_rut_spx",
                badge: "RUT/SPX",
                titleEN: "Small-Cap Breadth",
                titleZH: "小盘股风险广度",
                descEN: "Equity breadth",
                descZH: "权益广度",
                reading: rutSpxReading,
                keywords: "rut spx russell small cap breadth equity rotation ratio 罗素 小盘股 广度 标普"
            ),
            RatioSpec(
                breadthID: "breadth_hyg_lqd",
                badge: "HYG/LQD",
                titleEN: "Credit Appetite",
                titleZH: "高低信用利差",
                descEN: "HY vs IG credit",
                descZH: "高收益对投资级",
                reading: hygLqdReading,
                keywords: "hyg lqd credit appetite ig investment grade risk spread ratio 信用 利差 投资级 高收益"
            ),
            RatioSpec(
                breadthID: "breadth_tip_tlt",
                badge: "TIP/TLT",
                titleEN: "Real-Rate Breakeven",
                titleZH: "通胀盈亏平衡",
                descEN: "TIPS vs nominal",
                descZH: "通胀债对长债",
                reading: tipTltReading,
                keywords: "tip tips tlt breakeven inflation real rate treasury ratio 通胀 保值债 实际利率 盈亏平衡"
            )
        ]

        return specs.map { spec in
            let suffix = spec.reading.map { " · \($0)" } ?? ""
            let result = MacroSearchResult(
                id: "ratio_\(spec.breadthID)",
                category: .ratio,
                titleEN: spec.titleEN,
                titleZH: spec.titleZH,
                subtitleEN: "\(spec.descEN)\(suffix)",
                subtitleZH: "\(spec.descZH)\(suffix)",
                badge: spec.badge,
                ratioBreadthID: spec.breadthID
            )
            let fields: [SearchField] = [
                SearchField(text: spec.badge, weight: 400, allowFuzzy: true),
                SearchField(text: spec.titleEN, weight: 390, allowFuzzy: true),
                SearchField(text: spec.titleZH, weight: 390, allowFuzzy: true),
                SearchField(text: spec.breadthID, weight: 260, allowFuzzy: false),
                SearchField(text: spec.keywords, weight: 230, allowFuzzy: false)
            ]
            return (result: result, fields: fields)
        }
    }

    private static func relativeSpread30D(
        legA: MacroAssetID,
        legB: MacroAssetID,
        quotesByAsset: [MacroAssetID: AssetQuote]
    ) -> String? {
        guard let a = quotesByAsset[legA]?.change30DPercent,
              let b = quotesByAsset[legB]?.change30DPercent,
              a.isFinite, b.isFinite else { return nil }
        return "\(MacroFormatting.signedPercent(a - b, decimals: 1)) (30D)"
    }

    private static func bestFieldScore(
        queryFolded: String,
        queryCompact: String,
        fields: [SearchField]
    ) -> Int {
        var best = 0
        for field in fields {
            let candidate = scoreField(
                queryFolded: queryFolded,
                queryCompact: queryCompact,
                fieldRaw: field.text,
                weight: field.weight,
                allowFuzzy: field.allowFuzzy
            )
            if candidate > best {
                best = candidate
            }
        }
        return best
    }

    private static func scoreField(
        queryFolded: String,
        queryCompact: String,
        fieldRaw: String,
        weight: Int,
        allowFuzzy: Bool
    ) -> Int {
        let fieldFolded = fold(fieldRaw)
        if fieldFolded == queryFolded {
            return weight + 1_000
        }

        let fieldCompact = compactToken(fieldFolded)
        if fieldCompact == queryCompact {
            return weight + 950
        }

        if fieldFolded.hasPrefix(queryFolded) {
            let penalty = min(max(0, fieldFolded.count - queryFolded.count), 100)
            return weight + 720 - penalty
        }

        if fieldCompact.hasPrefix(queryCompact) {
            let penalty = min(max(0, fieldCompact.count - queryCompact.count), 100)
            return weight + 660 - penalty
        }

        let words = fieldFolded.split(whereSeparator: { !$0.isLetter && !$0.isNumber })
        var bestWordScore = 0
        for rawWord in words {
            let word = String(rawWord)
            if word == queryFolded || word == queryCompact {
                bestWordScore = max(bestWordScore, weight + 600)
            } else if word.hasPrefix(queryFolded) || word.hasPrefix(queryCompact) {
                let penalty = min(max(0, word.count - queryCompact.count), 80)
                bestWordScore = max(bestWordScore, weight + 500 - penalty)
            }
        }
        if bestWordScore > 0 {
            return bestWordScore
        }

        if fieldFolded.contains(queryFolded) {
            let penalty = min(fieldFolded.count, 100)
            return weight + 360 - penalty
        }

        if fieldCompact.contains(queryCompact) {
            let penalty = min(fieldCompact.count, 100)
            return weight + 310 - penalty
        }

        if allowFuzzy {
            let fuzzyBonus = subsequenceBonus(query: queryCompact, target: fieldCompact)
            if fuzzyBonus > 0 {
                return weight + fuzzyBonus
            }
        }

        return 0
    }

    private static func subsequenceBonus(query: String, target: String) -> Int {
        let qChars = Array(query)
        let tChars = Array(target)
        let qCount = qChars.count
        let tCount = tChars.count
        guard qCount >= 2, tCount >= qCount else { return 0 }

        var qIndex = 0
        var firstMatch = -1
        var lastMatch = -1
        var previousMatch = -2
        var consecutive = 0

        for tIndex in 0..<tCount {
            if tChars[tIndex] == qChars[qIndex] {
                if firstMatch < 0 {
                    firstMatch = tIndex
                }
                if tIndex == previousMatch + 1 {
                    consecutive += 1
                }
                previousMatch = tIndex
                lastMatch = tIndex
                qIndex += 1
                if qIndex == qCount {
                    break
                }
            }
        }

        guard qIndex == qCount, firstMatch >= 0, lastMatch >= firstMatch else {
            return 0
        }

        let span = lastMatch - firstMatch + 1
        if qCount == 2 {
            guard span <= 3, tCount <= 6 else { return 0 }
        } else {
            guard span <= (qCount * 2) + 2 else { return 0 }
        }

        let gapPenalty = min(max(0, span - qCount) * 12, 96)
        let streakBonus = min(consecutive * 15, 90)
        return max(10, 120 - gapPenalty + streakBonus)
    }

    private static func fold(_ value: String) -> String {
        value.folding(
            options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive],
            locale: posixLocale
        )
    }

    private static func compactToken(_ value: String) -> String {
        var scalars = String.UnicodeScalarView()
        scalars.reserveCapacity(value.unicodeScalars.count)
        for scalar in value.unicodeScalars where CharacterSet.alphanumerics.contains(scalar) {
            scalars.append(scalar)
        }
        return String(scalars)
    }
}
