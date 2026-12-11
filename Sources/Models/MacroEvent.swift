import Foundation
import UserNotifications

public enum EventTier: String, CaseIterable, Codable, Identifiable, Hashable, Sendable {
    case tier1
    case tier2

    public var id: String { rawValue }

    public func label(isChinese: Bool) -> String {
        switch self {
        case .tier1: return isChinese ? "一级重磅" : "TIER 1"
        case .tier2: return isChinese ? "二级关注" : "TIER 2"
        }
    }
}

public enum EventCategory: String, CaseIterable, Codable, Identifiable, Hashable, Sendable {
    case centralBank
    case inflation
    case labor
    case earnings

    public var id: String { rawValue }

    public func label(isChinese: Bool) -> String {
        switch self {
        case .centralBank: return isChinese ? "央行决议" : "CENTRAL BANK"
        case .inflation: return isChinese ? "通胀数据" : "INFLATION"
        case .labor: return isChinese ? "就业报告" : "LABOR"
        case .earnings: return isChinese ? "芯片财报" : "SEMI EARNINGS"
        }
    }
}

public struct EventVolatilityBar: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let asset: MacroAssetID
    public let moveLabel: String
    /// Relative historical volatility intensity normalized to 0.0...1.0.
    public let intensity: Double

    public init(id: String, asset: MacroAssetID, moveLabel: String, intensity: Double) {
        self.id = id
        self.asset = asset
        self.moveLabel = moveLabel
        self.intensity = min(max(intensity, 0.08), 1.0)
    }
}

public struct CatalystShockProfile: Codable, Hashable, Sendable {
    public let shocks: ShockParameters
    public let scenarioTitleEN: String
    public let scenarioTitleZH: String
    public let rationaleEN: String
    public let rationaleZH: String

    public init(
        shocks: ShockParameters,
        scenarioTitleEN: String,
        scenarioTitleZH: String,
        rationaleEN: String,
        rationaleZH: String
    ) {
        self.shocks = shocks
        self.scenarioTitleEN = scenarioTitleEN
        self.scenarioTitleZH = scenarioTitleZH
        self.rationaleEN = rationaleEN
        self.rationaleZH = rationaleZH
    }

    public func scenarioTitle(isChinese: Bool) -> String {
        isChinese ? scenarioTitleZH : scenarioTitleEN
    }

    public func rationale(isChinese: Bool) -> String {
        isChinese ? rationaleZH : rationaleEN
    }
}

public struct MacroEvent: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let code: String
    public let countryCode: String
    public let titleEN: String
    public let titleZH: String
    public let date: Date
    public let tier: EventTier
    public let category: EventCategory
    public let historicalVolTag: String
    public let impactAssets: [MacroAssetID]
    public let watchNoteEN: String
    public let watchNoteZH: String
    public let volatilityIntensity: Double
    public let assetVolBenchmarks: [EventVolatilityBar]
    public let prepBulletsEN: [String]
    public let prepBulletsZH: [String]
    public let shockProfile: CatalystShockProfile

    public func title(isChinese: Bool) -> String { isChinese ? titleZH : titleEN }
    public func watchNote(isChinese: Bool) -> String { isChinese ? watchNoteZH : watchNoteEN }
    public func prepBullets(isChinese: Bool) -> [String] { isChinese ? prepBulletsZH : prepBulletsEN }

    /// Deduplicated region + code tag (e.g., `US CPI` rather than `US US CPI`, `US FOMC`, `JP BOJ`).
    public var eyebrowTag: String {
        let region = countryCode.trimmingCharacters(in: .whitespacesAndNewlines)
        let shortCode = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !region.isEmpty else { return shortCode }
        let upperRegion = region.uppercased()
        let upperCode = shortCode.uppercased()
        if upperCode == upperRegion
            || upperCode.hasPrefix("\(upperRegion) ")
            || upperCode.hasPrefix("\(upperRegion)·")
            || upperCode.hasPrefix("\(upperRegion)-") {
            return shortCode
        }
        return "\(region) \(shortCode)"
    }
}

public enum MacroEventSchedule: Sendable {
    /// Curated 2026–2027 global macro catalyst calendar (UTC release timestamps).
    public static let allEvents: [MacroEvent] = [
        // December 2026
        event(
            id: "us_cpi_2026_12",
            code: "US CPI",
            country: "US",
            titleEN: "US Consumer Price Index (Nov)",
            titleZH: "美国 11 月 CPI 通胀数据",
            year: 2026, month: 12, day: 10, hourUTC: 13, minuteUTC: 30,
            tier: .tier1,
            category: .inflation,
            volTag: "10Y ±10 bps · NDX ±1.6%",
            assets: [.us10y, .dxy, .gold, .ndx],
            noteEN: "Watch core services ex-shelter momentum and 10Y breakeven reaction.",
            noteZH: "重点关注超级核心服务通胀黏性与10年美债瞬时波动。"
        ),
        event(
            id: "fomc_2026_12",
            code: "FOMC",
            country: "US",
            titleEN: "FOMC Rate Decision & SEP Dot Plot",
            titleZH: "美联储 FOMC 利率决议与点阵图",
            year: 2026, month: 12, day: 16, hourUTC: 19, minuteUTC: 0,
            tier: .tier1,
            category: .centralBank,
            volTag: "SPX ±1.4% · 10Y ±12 bps",
            assets: [.us10y, .dxy, .spx, .btc],
            noteEN: "Focus on 2027 median rate path and balance-sheet runoff commentary.",
            noteZH: "聚焦 2027 年利率点阵图中位数与缩表节奏措辞变化。"
        ),
        event(
            id: "ecb_2026_12",
            code: "ECB",
            country: "EU",
            titleEN: "ECB Monetary Policy Decision",
            titleZH: "欧洲央行利率决议",
            year: 2026, month: 12, day: 17, hourUTC: 13, minuteUTC: 15,
            tier: .tier2,
            category: .centralBank,
            volTag: "DXY ±0.7% · GOLD ±0.9%",
            assets: [.dxy, .gold, .us10y],
            noteEN: "Rate differential against Fed path drives DXY and European duration.",
            noteZH: "欧美利差预期变化直接牵动美元指数与黄金避险定价。"
        ),
        event(
            id: "boj_2026_12",
            code: "BOJ",
            country: "JP",
            titleEN: "Bank of Japan Policy Statement",
            titleZH: "日本央行货币政策决议",
            year: 2026, month: 12, day: 18, hourUTC: 3, minuteUTC: 0,
            tier: .tier1,
            category: .centralBank,
            volTag: "DXY ±0.9% · NDX ±1.1%",
            assets: [.dxy, .us10y, .ndx, .btc],
            noteEN: "Yen carry-trade sensitivity can spill swiftly into global tech & crypto liquidity.",
            noteZH: "日元套息交易敏感度极高，易快速外溢至美股科技与加密流动性。"
        ),
        event(
            id: "us_pce_2026_12",
            code: "CORE PCE",
            country: "US",
            titleEN: "US Core PCE Price Index (Nov)",
            titleZH: "美国 11 月核心 PCE 物价指数",
            year: 2026, month: 12, day: 23, hourUTC: 13, minuteUTC: 30,
            tier: .tier1,
            category: .inflation,
            volTag: "10Y ±7 bps · GOLD ±1.0%",
            assets: [.us10y, .gold, .spx],
            noteEN: "Federal Reserve's preferred inflation gauge entering thin year-end liquidity.",
            noteZH: "美联储最看重的通胀锚定指标，年末流动性偏薄时段易放大波动。"
        ),

        // Q1 2027
        event(
            id: "us_nfp_2027_01",
            code: "US NFP",
            country: "US",
            titleEN: "US Non-Farm Payrolls & Unemployment (Dec)",
            titleZH: "美国 12 月非农就业与失业率",
            year: 2027, month: 1, day: 8, hourUTC: 13, minuteUTC: 30,
            tier: .tier1,
            category: .labor,
            volTag: "10Y ±11 bps · SPX ±1.2%",
            assets: [.us10y, .dxy, .spx, .vix],
            noteEN: "Payrolls breadth and average hourly earnings set early-2027 growth tone.",
            noteZH: "新增就业广度与时薪增速将定调 2027 年初增长与利率路径。"
        ),
        event(
            id: "us_cpi_2027_01",
            code: "US CPI",
            country: "US",
            titleEN: "US Consumer Price Index (Dec)",
            titleZH: "美国 12 月 CPI 通胀数据",
            year: 2027, month: 1, day: 13, hourUTC: 13, minuteUTC: 30,
            tier: .tier1,
            category: .inflation,
            volTag: "10Y ±10 bps · NDX ±1.5%",
            assets: [.us10y, .dxy, .ndx, .gold],
            noteEN: "Year-end goods & energy pass-through into headline inflation.",
            noteZH: "观察年末商品与能源价格向整体通胀的传导幅度。"
        ),
        event(
            id: "tsmc_q4_2026",
            code: "TSM",
            country: "TW",
            titleEN: "TSMC Quarterly Earnings & CapEx Outlook",
            titleZH: "台积电季度财报与年度资本开支指引",
            year: 2027, month: 1, day: 14, hourUTC: 6, minuteUTC: 0,
            tier: .tier2,
            category: .earnings,
            volTag: "SOX ±2.6% · NDX ±1.1%",
            assets: [.sox, .ndx, .hstech],
            noteEN: "Leading foundry utilization and CoWoS AI packaging capex guide global semis.",
            noteZH: "先进制程产能利用率与 CoWoS AI 封装资本开支是全球半导体核心风向标。"
        ),
        event(
            id: "boj_2027_01",
            code: "BOJ",
            country: "JP",
            titleEN: "Bank of Japan Outlook & Policy Rate",
            titleZH: "日本央行政策利率与经济展望报告",
            year: 2027, month: 1, day: 22, hourUTC: 3, minuteUTC: 0,
            tier: .tier2,
            category: .centralBank,
            volTag: "DXY ±0.8% · 10Y ±6 bps",
            assets: [.dxy, .us10y, .hstech],
            noteEN: "Quarterly inflation forecast updates shape JGB curve steepening.",
            noteZH: "季度通胀预测调整将直接影响日债曲线与亚洲科技估值。"
        ),
        event(
            id: "fomc_2027_01",
            code: "FOMC",
            country: "US",
            titleEN: "FOMC Monetary Policy Decision",
            titleZH: "美联储 1 月 FOMC 利率决议",
            year: 2027, month: 1, day: 27, hourUTC: 19, minuteUTC: 0,
            tier: .tier1,
            category: .centralBank,
            volTag: "SPX ±1.3% · VIX ±1.8 pts",
            assets: [.us10y, .dxy, .spx, .vix],
            noteEN: "Press conference tone on neutral rate and financial-conditions tightness.",
            noteZH: "关注发布会关于中性利率水平与金融条件松紧的表态。"
        ),
        event(
            id: "us_pce_2027_01",
            code: "CORE PCE",
            country: "US",
            titleEN: "US Core PCE Price Index (Dec)",
            titleZH: "美国 12 月核心 PCE 物价指数",
            year: 2027, month: 1, day: 29, hourUTC: 13, minuteUTC: 30,
            tier: .tier2,
            category: .inflation,
            volTag: "10Y ±6 bps · GOLD ±0.8%",
            assets: [.us10y, .gold, .spx],
            noteEN: "Confirms whether Q4 disinflation held steady across core services.",
            noteZH: "验证四季度核心服务去通胀趋势是否延续。"
        ),
        event(
            id: "us_nfp_2027_02",
            code: "US NFP",
            country: "US",
            titleEN: "US Non-Farm Payrolls & Benchmark Revision",
            titleZH: "美国 1 月非农就业与年度基准修正",
            year: 2027, month: 2, day: 5, hourUTC: 13, minuteUTC: 30,
            tier: .tier1,
            category: .labor,
            volTag: "10Y ±12 bps · DXY ±0.9%",
            assets: [.us10y, .dxy, .spx, .gold],
            noteEN: "Annual payroll benchmark revisions often create sharp two-way yield swings.",
            noteZH: "年度基准修正叠加新季调因子，常在利率市场引发剧烈双向波动。"
        ),
        event(
            id: "us_cpi_2027_02",
            code: "US CPI",
            country: "US",
            titleEN: "US Consumer Price Index (Jan)",
            titleZH: "美国 1 月 CPI 通胀数据",
            year: 2027, month: 2, day: 10, hourUTC: 13, minuteUTC: 30,
            tier: .tier1,
            category: .inflation,
            volTag: "10Y ±11 bps · NDX ±1.7%",
            assets: [.us10y, .ndx, .gold, .btc],
            noteEN: "January price resets historically produce the largest seasonal CPI surprises.",
            noteZH: "1月企业年度调价效应显著，历史上最易出现超预期通胀脉冲。"
        ),
        event(
            id: "nvda_q4_fy27",
            code: "NVDA",
            country: "US",
            titleEN: "NVIDIA Quarterly Earnings & AI Demand Guide",
            titleZH: "英伟达季度财报与 AI 算力指引",
            year: 2027, month: 2, day: 24, hourUTC: 21, minuteUTC: 20,
            tier: .tier1,
            category: .earnings,
            volTag: "SOX ±3.4% · NDX ±1.5%",
            assets: [.sox, .ndx, .spx, .vix],
            noteEN: "Global AI infrastructure bellwether directly driving SOX and Nasdaq 100 risk appetite.",
            noteZH: "全球 AI 算力周期总龙头，直接牵动费城半导体与纳斯达克 100 风险偏好。"
        ),
        event(
            id: "fomc_2027_03",
            code: "FOMC",
            country: "US",
            titleEN: "FOMC Rate Decision & Updated Dot Plot",
            titleZH: "美联储 3 月 FOMC 决议与季度点阵图",
            year: 2027, month: 3, day: 17, hourUTC: 18, minuteUTC: 0,
            tier: .tier1,
            category: .centralBank,
            volTag: "SPX ±1.5% · 10Y ±12 bps",
            assets: [.us10y, .dxy, .spx, .btc],
            noteEN: "Updated GDP, PCE, and terminal-rate projections anchor Q2 cross-asset pricing.",
            noteZH: "最新经济增长、通胀预测与利率路径将重塑二季度跨资产定价。"
        ),
        event(
            id: "ecb_2027_03",
            code: "ECB",
            country: "EU",
            titleEN: "ECB Rate Decision & Staff Projections",
            titleZH: "欧洲央行利率决议与宏观预测",
            year: 2027, month: 3, day: 18, hourUTC: 13, minuteUTC: 15,
            tier: .tier2,
            category: .centralBank,
            volTag: "DXY ±0.7% · GOLD ±0.8%",
            assets: [.dxy, .gold, .us10y],
            noteEN: "Eurozone growth-inflation balance shifts EUR/USD and global dollar liquidity.",
            noteZH: "欧元区增长与通胀再平衡将直接左右美元指数与全球流动性松紧。"
        ),

        // Q2 2027
        event(
            id: "us_nfp_2027_04",
            code: "US NFP",
            country: "US",
            titleEN: "US Non-Farm Payrolls (Mar)",
            titleZH: "美国 3 月非农就业报告",
            year: 2027, month: 4, day: 2, hourUTC: 12, minuteUTC: 30,
            tier: .tier1,
            category: .labor,
            volTag: "10Y ±10 bps · SPX ±1.1%",
            assets: [.us10y, .dxy, .spx],
            noteEN: "Checks labor-market resilience at the start of Q2.",
            noteZH: "检验二季度开局美国劳动力市场韧性与薪资增速。"
        ),
        event(
            id: "us_cpi_2027_04",
            code: "US CPI",
            country: "US",
            titleEN: "US Consumer Price Index (Mar)",
            titleZH: "美国 3 月 CPI 通胀数据",
            year: 2027, month: 4, day: 13, hourUTC: 12, minuteUTC: 30,
            tier: .tier1,
            category: .inflation,
            volTag: "10Y ±9 bps · NDX ±1.4%",
            assets: [.us10y, .ndx, .gold],
            noteEN: "Energy and shelter components dictate real-yield trajectory.",
            noteZH: "能源与房租分项决定实际利率走势与黄金强弱。"
        ),
        event(
            id: "tsmc_q1_2027",
            code: "TSM",
            country: "TW",
            titleEN: "TSMC Q1 Earnings & Node Ramp Update",
            titleZH: "台积电一季报与先进制程进展",
            year: 2027, month: 4, day: 15, hourUTC: 6, minuteUTC: 0,
            tier: .tier2,
            category: .earnings,
            volTag: "SOX ±2.4% · HSTECH ±1.2%",
            assets: [.sox, .ndx, .hstech],
            noteEN: "2nm ramp visibility and hyperscaler AI order book update.",
            noteZH: "关注 2nm 量产爬坡节奏与云厂商 AI 算力订单能见度。"
        ),
        event(
            id: "fomc_2027_04",
            code: "FOMC",
            country: "US",
            titleEN: "FOMC Monetary Policy Decision",
            titleZH: "美联储 4 月 FOMC 利率决议",
            year: 2027, month: 4, day: 28, hourUTC: 18, minuteUTC: 0,
            tier: .tier1,
            category: .centralBank,
            volTag: "SPX ±1.2% · 10Y ±10 bps",
            assets: [.us10y, .dxy, .spx, .vix],
            noteEN: "Mid-year policy calibration ahead of June projections.",
            noteZH: "年中货币政策校准窗口，为 6 月点阵图提供前瞻线索。"
        ),
        event(
            id: "nvda_q1_fy28",
            code: "NVDA",
            country: "US",
            titleEN: "NVIDIA Q1 Earnings & Data Center Margin",
            titleZH: "英伟达一季报与数据中心毛利率",
            year: 2027, month: 5, day: 26, hourUTC: 20, minuteUTC: 20,
            tier: .tier1,
            category: .earnings,
            volTag: "SOX ±3.2% · NDX ±1.4%",
            assets: [.sox, .ndx, .spx],
            noteEN: "Next-gen GPU rack shipment cadence sets global semiconductor cycle tone.",
            noteZH: "新一代机柜出货节奏决定全球半导体周期斜率。"
        ),
        event(
            id: "fomc_2027_06",
            code: "FOMC",
            country: "US",
            titleEN: "FOMC Rate Decision & Mid-Year SEP",
            titleZH: "美联储 6 月 FOMC 决议与年中经济预测",
            year: 2027, month: 6, day: 16, hourUTC: 18, minuteUTC: 0,
            tier: .tier1,
            category: .centralBank,
            volTag: "SPX ±1.4% · 10Y ±11 bps",
            assets: [.us10y, .dxy, .spx, .btc],
            noteEN: "Mid-year dot plot refresh impacts H2 liquidity expectations across all risk assets.",
            noteZH: "年中点阵图更新将重定下半年全球跨资产流动性预期。"
        ),

        // H2 2027
        event(
            id: "fomc_2027_07",
            code: "FOMC",
            country: "US",
            titleEN: "FOMC Monetary Policy Decision",
            titleZH: "美联储 7 月 FOMC 利率决议",
            year: 2027, month: 7, day: 28, hourUTC: 18, minuteUTC: 0,
            tier: .tier1,
            category: .centralBank,
            volTag: "SPX ±1.2% · 10Y ±9 bps",
            assets: [.us10y, .dxy, .spx, .gold],
            noteEN: "Sets positioning heading into Jackson Hole Symposium.",
            noteZH: "杰克逊霍尔全球央行年会前的关键政策定调会议。"
        ),
        event(
            id: "nvda_q2_fy28",
            code: "NVDA",
            country: "US",
            titleEN: "NVIDIA Q2 Earnings Report",
            titleZH: "英伟达二季报与算力订单展望",
            year: 2027, month: 8, day: 25, hourUTC: 20, minuteUTC: 20,
            tier: .tier1,
            category: .earnings,
            volTag: "SOX ±3.1% · NDX ±1.4%",
            assets: [.sox, .ndx, .spx],
            noteEN: "Late-summer liquidity test for AI hardware and hyperscaler capex.",
            noteZH: "夏末流动性环境下检验 AI 算力硬件与云厂商资本开支兑现度。"
        ),
        event(
            id: "fomc_2027_09",
            code: "FOMC",
            country: "US",
            titleEN: "FOMC Rate Decision & Q3 Dot Plot",
            titleZH: "美联储 9 月 FOMC 决议与三季度点阵图",
            year: 2027, month: 9, day: 22, hourUTC: 18, minuteUTC: 0,
            tier: .tier1,
            category: .centralBank,
            volTag: "SPX ±1.5% · 10Y ±12 bps",
            assets: [.us10y, .dxy, .spx, .btc],
            noteEN: "First look at longer-run 2028 policy projections entering Q4.",
            noteZH: "首次引入 2028 年长期利率预测，奠定四季度资产轮动主线。"
        ),
        event(
            id: "fomc_2027_11",
            code: "FOMC",
            country: "US",
            titleEN: "FOMC Monetary Policy Decision",
            titleZH: "美联储 11 月 FOMC 利率决议",
            year: 2027, month: 11, day: 3, hourUTC: 19, minuteUTC: 0,
            tier: .tier1,
            category: .centralBank,
            volTag: "SPX ±1.3% · VIX ±1.7 pts",
            assets: [.us10y, .dxy, .spx, .vix],
            noteEN: "Late-year rate guidance amid Q4 institutional rebalancing.",
            noteZH: "四季度机构再平衡背景下的年末利率指引。"
        ),
        event(
            id: "fomc_2027_12",
            code: "FOMC",
            country: "US",
            titleEN: "FOMC Year-End Rate Decision & SEP",
            titleZH: "美联储 12 月年末决议与点阵图",
            year: 2027, month: 12, day: 15, hourUTC: 19, minuteUTC: 0,
            tier: .tier1,
            category: .centralBank,
            volTag: "SPX ±1.4% · 10Y ±11 bps",
            assets: [.us10y, .dxy, .spx, .gold],
            noteEN: "Year-end monetary stance setting up the 2028 macro regime.",
            noteZH: "年度收官货币政策定调，确立 2028 年宏观流动性基调。"
        )
    ].sorted { $0.date < $1.date }

    public static func upcomingEvents(
        from now: Date = Date(),
        tierFilter: EventTier? = nil,
        categoryFilter: EventCategory? = nil
    ) -> [MacroEvent] {
        // Keep events up to 2 hours after start so active releases remain visible briefly
        let cutoff = now.addingTimeInterval(-7_200)
        let upcoming = allEvents.filter { event in
            let matchesTime = event.date >= cutoff
            let matchesTier = tierFilter == nil || event.tier == tierFilter
            let matchesCategory = categoryFilter == nil || event.category == categoryFilter
            return matchesTime && matchesTier && matchesCategory
        }
        if !upcoming.isEmpty {
            return upcoming
        }
        // Fallback if device clock is set past 2027: still show filtered schedule cleanly
        return allEvents.filter { event in
            let matchesTier = tierFilter == nil || event.tier == tierFilter
            let matchesCategory = categoryFilter == nil || event.category == categoryFilter
            return matchesTier && matchesCategory
        }
    }

    /// Returns macro catalysts released within the trailing `withinHours` window, sorted most-recent first.
    public static func recentEvents(
        withinHours: Double = 72.0,
        from now: Date = Date(),
        tierFilter: EventTier? = nil,
        categoryFilter: EventCategory? = nil
    ) -> [MacroEvent] {
        let clampedHours = max(withinHours, 0.0)
        let windowStart = now.addingTimeInterval(-clampedHours * 3_600.0)
        return allEvents
            .filter { event in
                let inWindow = event.date <= now && event.date >= windowStart
                let matchesTier = tierFilter == nil || event.tier == tierFilter
                let matchesCategory = categoryFilter == nil || event.category == categoryFilter
                return inWindow && matchesTier && matchesCategory
            }
            .sorted { $0.date > $1.date }
    }

    private static func event(
        id: String,
        code: String,
        country: String,
        titleEN: String,
        titleZH: String,
        year: Int,
        month: Int,
        day: Int,
        hourUTC: Int,
        minuteUTC: Int,
        tier: EventTier,
        category: EventCategory,
        volTag: String,
        assets: [MacroAssetID],
        noteEN: String,
        noteZH: String
    ) -> MacroEvent {
        var components = DateComponents()
        components.calendar = Calendar(identifier: .gregorian)
        components.timeZone = TimeZone(secondsFromGMT: 0)
        components.year = year
        components.month = month
        components.day = day
        components.hour = hourUTC
        components.minute = minuteUTC
        components.second = 0

        let resolvedDate = components.date ?? Date(timeIntervalSince1970: 1_796_909_400)
        let profile = volatilityProfile(code: code, tier: tier, titleEN: titleEN, assets: assets)
        let prep = institutionalPrepBullets(code: code, titleEN: titleEN)
        let shock = catalystShockProfile(code: code, tier: tier, titleEN: titleEN)

        return MacroEvent(
            id: id,
            code: code,
            countryCode: country,
            titleEN: titleEN,
            titleZH: titleZH,
            date: resolvedDate,
            tier: tier,
            category: category,
            historicalVolTag: volTag,
            impactAssets: assets,
            watchNoteEN: noteEN,
            watchNoteZH: noteZH,
            volatilityIntensity: profile.overall,
            assetVolBenchmarks: profile.bars,
            prepBulletsEN: prep.en,
            prepBulletsZH: prep.zh,
            shockProfile: shock
        )
    }

    private static func volatilityProfile(
        code: String,
        tier: EventTier,
        titleEN: String,
        assets: [MacroAssetID]
    ) -> (overall: Double, bars: [EventVolatilityBar]) {
        switch code {
        case "FOMC":
            let hasDotPlot = titleEN.contains("Dot Plot") || titleEN.contains("SEP")
            return (
                overall: hasDotPlot ? 0.94 : 0.84,
                bars: [
                    EventVolatilityBar(id: "fomc_10y", asset: .us10y, moveLabel: hasDotPlot ? "±12 bps" : "±10 bps", intensity: hasDotPlot ? 0.95 : 0.84),
                    EventVolatilityBar(id: "fomc_spx", asset: .spx, moveLabel: hasDotPlot ? "±1.5%" : "±1.3%", intensity: hasDotPlot ? 0.86 : 0.76),
                    EventVolatilityBar(id: "fomc_dxy", asset: .dxy, moveLabel: hasDotPlot ? "±0.9%" : "±0.7%", intensity: hasDotPlot ? 0.78 : 0.66)
                ]
            )
        case "US CPI":
            return (
                overall: 0.90,
                bars: [
                    EventVolatilityBar(id: "cpi_10y", asset: .us10y, moveLabel: "±11 bps", intensity: 0.92),
                    EventVolatilityBar(id: "cpi_ndx", asset: .ndx, moveLabel: "±1.6%", intensity: 0.88),
                    EventVolatilityBar(id: "cpi_gold", asset: .gold, moveLabel: "±1.3%", intensity: 0.74)
                ]
            )
        case "US NFP":
            return (
                overall: 0.86,
                bars: [
                    EventVolatilityBar(id: "nfp_10y", asset: .us10y, moveLabel: "±11 bps", intensity: 0.90),
                    EventVolatilityBar(id: "nfp_spx", asset: .spx, moveLabel: "±1.2%", intensity: 0.76),
                    EventVolatilityBar(id: "nfp_dxy", asset: .dxy, moveLabel: "±0.8%", intensity: 0.72)
                ]
            )
        case "BOJ":
            return (
                overall: tier == .tier1 ? 0.80 : 0.68,
                bars: [
                    EventVolatilityBar(id: "boj_dxy", asset: .dxy, moveLabel: "±0.9%", intensity: 0.82),
                    EventVolatilityBar(id: "boj_ndx", asset: .ndx, moveLabel: "±1.1%", intensity: 0.70),
                    EventVolatilityBar(id: "boj_10y", asset: .us10y, moveLabel: "±7 bps", intensity: 0.62)
                ]
            )
        case "CORE PCE":
            return (
                overall: tier == .tier1 ? 0.70 : 0.60,
                bars: [
                    EventVolatilityBar(id: "pce_10y", asset: .us10y, moveLabel: "±7 bps", intensity: 0.72),
                    EventVolatilityBar(id: "pce_gold", asset: .gold, moveLabel: "±1.0%", intensity: 0.65),
                    EventVolatilityBar(id: "pce_spx", asset: .spx, moveLabel: "±0.9%", intensity: 0.56)
                ]
            )
        case "ECB":
            return (
                overall: 0.58,
                bars: [
                    EventVolatilityBar(id: "ecb_dxy", asset: .dxy, moveLabel: "±0.7%", intensity: 0.68),
                    EventVolatilityBar(id: "ecb_gold", asset: .gold, moveLabel: "±0.9%", intensity: 0.58),
                    EventVolatilityBar(id: "ecb_10y", asset: .us10y, moveLabel: "±5 bps", intensity: 0.48)
                ]
            )
        case "NVDA":
            return (
                overall: 0.95,
                bars: [
                    EventVolatilityBar(id: "nvda_sox", asset: .sox, moveLabel: "±3.4%", intensity: 0.96),
                    EventVolatilityBar(id: "nvda_ndx", asset: .ndx, moveLabel: "±1.5%", intensity: 0.82),
                    EventVolatilityBar(id: "nvda_vix", asset: .vix, moveLabel: "±2.1 pts", intensity: 0.74)
                ]
            )
        case "TSM":
            return (
                overall: 0.76,
                bars: [
                    EventVolatilityBar(id: "tsm_sox", asset: .sox, moveLabel: "±2.5%", intensity: 0.84),
                    EventVolatilityBar(id: "tsm_ndx", asset: .ndx, moveLabel: "±1.1%", intensity: 0.64),
                    EventVolatilityBar(id: "tsm_hstech", asset: .hstech, moveLabel: "±1.3%", intensity: 0.68)
                ]
            )
        default:
            let fallbackBars = assets.prefix(3).enumerated().map { idx, asset in
                EventVolatilityBar(
                    id: "\(code)_\(asset.shortTicker)_\(idx)",
                    asset: asset,
                    moveLabel: "±1.0%",
                    intensity: max(0.45, 0.72 - Double(idx) * 0.12)
                )
            }
            return (overall: tier == .tier1 ? 0.78 : 0.56, bars: fallbackBars)
        }
    }

    private static func institutionalPrepBullets(
        code: String,
        titleEN: String
    ) -> (en: [String], zh: [String]) {
        switch code {
        case "FOMC":
            let hasDotPlot = titleEN.contains("Dot Plot") || titleEN.contains("SEP")
            return (
                en: [
                    hasDotPlot
                        ? "Dot Plot & Neutral Rate: Watch median policy-rate dots and long-run r* drift for multi-quarter multiple repricing."
                        : "Statement Delta: Scan opening-paragraph edits on inflation persistence and labor-market balance.",
                    "Press Conference Tone: Chair commentary on financial conditions tightness and QT balance-sheet taper pace.",
                    "Cross-Asset Confirmation: Track 2Y–10Y curve reaction vs DXY knee-jerk reversal during the first 30 minutes."
                ],
                zh: [
                    hasDotPlot
                        ? "点阵图与中性利率：紧盯中位数利率路径与长期 r* 预期上移/下移对远期估值的影响。"
                        : "声明措辞变化：重点比对通胀黏性与劳动力市场平衡表述的逐词微调。",
                    "发布会与缩表节奏：关注美联储主席对金融条件松紧及资产负债表缩减步调的定调。",
                    "跨资产验证窗口：观察决议后 30 分钟内美债曲线形态与美元指数是否出现假突破反转。"
                ]
            )
        case "US CPI":
            return (
                en: [
                    "Supercore Services Ex-Shelter: Key gauge of domestic wage-driven inflation stickiness watched closely by the Fed.",
                    "Shelter & Core Goods Lag: Confirm whether OER rent disinflation offsets tariff or supply-chain goods pressure.",
                    "Real-Yield Spillover: Immediate US10Y spike above +8 bps typically compresses NDX multiples and weighs on Gold."
                ],
                zh: [
                    "超级核心服务通胀（剔除住房）：衡量美国本土薪资驱动通胀黏性的核心锚。",
                    "房租与核心商品分项：验证 OER 房租回落能否对冲商品端及能源传导压力。",
                    "实际利率外溢效应：若 10 年美债瞬时上行超 8 bps，往往同步压制纳指估值与黄金。"
                ]
            )
        case "US NFP":
            return (
                en: [
                    "Payrolls Breadth & 2-Month Revisions: Prior-month downward revisions often dominate the headline number.",
                    "Average Hourly Earnings (MoM/YoY): Wage growth re-acceleration pushes front-end yields higher even on softer hiring.",
                    "Household Unemployment Rate: Watch Sahm-rule trajectory and labor-force participation shifts for growth regime cues."
                ],
                zh: [
                    "非农广度与前值修正：过去两个月就业数据的上修/下修往往比单月 headline 更具定价权。",
                    "平均时薪增速（环比/同比）：若薪资重新抬头，即便新增就业偏弱仍将推升短端利率。",
                    "家庭调查失业率与参与率：观察劳动力供需缺口变化以判断增长象限是否切向防御。"
                ]
            )
        case "BOJ":
            return (
                en: [
                    "Policy Rate & JGB Purchase Taper: Hawkish yield-curve adjustments push global term premiums higher.",
                    "Yen Carry-Trade Sensitivity: Rapid USD/JPY appreciation can trigger forced cross-asset deleveraging in NDX and BTC.",
                    "Outlook Report Revisions: Track FY inflation projections above 2.0% and spring wage negotiation momentum."
                ],
                zh: [
                    "政策利率与购债缩减：日央行鹰派表态将直接抬升全球无风险长端期限溢价。",
                    "日元套息平仓外溢：日元急升易触发跨市场融资链去杠杆，迅速波及纳指与比特币。",
                    "通胀展望与薪资循环：关注核心 CPI 预测上调幅度及企业涨薪传导的持续性。"
                ]
            )
        case "CORE PCE":
            return (
                en: [
                    "Healthcare & Financial Services Weights: Key components diverging from CPI that drive Fed Core PCE prints.",
                    "3M & 6M Annualized Run-Rate: Markets price the annualized momentum trajectory relative to the 2.0% mandate.",
                    "Liquidity Backdrop: Late-month positioning can amplify 10Y Treasury and Gold intraday tails on ±0.1% misses."
                ],
                zh: [
                    "医疗与金融服务权重差异：核心 PCE 与 CPI 的结构差异往往带来超预期惊喜或惊吓。",
                    "3个月/6个月年化折率：机构更看重短周期年化斜率是否稳定向 2.0% 目标收敛。",
                    "月末流动性放大效应：盘口偏薄时段，±0.1% 的偏差即可放大美债与黄金日内波幅。"
                ]
            )
        case "ECB":
            return (
                en: [
                    "ECB–Fed Policy Divergence: Widening transatlantic rate spreads steer EUR/USD and the US Dollar Index (DXY).",
                    "Services Inflation & Wage Tracker: Determines pace of successive policy-rate adjustments across the Eurozone.",
                    "Sovereign Spread Stability: Monitor peripheral European bond yields alongside EUR-denominated Gold demand."
                ],
                zh: [
                    "欧美货币政策剪刀差：欧央行与美联储利差预期直接主导欧元及美元指数方向。",
                    "欧元区服务通胀与薪资增速：决定后续降息或观望路径的斜率与终点。",
                    "主权债利差稳定性：关注边缘国债利差波动及欧洲资金对黄金的避险配置节奏。"
                ]
            )
        case "NVDA":
            return (
                en: [
                    "Data-Center Architecture Ramp: Next-generation GPU rack delivery cadence and gross-margin floor guidance.",
                    "Hyperscaler & Sovereign AI CapEx: Visibility into multi-quarter cloud demand sustains SOX leadership over SPX.",
                    "Implied Options Move: Post-earnings volatility crush or breakaway sets global AI risk appetite across NDX & VIX."
                ],
                zh: [
                    "数据中心新架构爬坡：新一代算力机柜出货节奏与毛利率底线指引是核心焦点。",
                    "云巨头与主权 AI 资本开支：订单能见度决定费城半导体能否继续跑赢标普大盘。",
                    "期权隐含波幅外溢：盘后波动率释放将直接牵动纳指 100、VIX 与全球科技风险偏好。"
                ]
            )
        case "TSM":
            return (
                en: [
                    "Leading-Edge N2 / N3 Utilization: Wafer pricing power and AI accelerator share of total foundry revenue.",
                    "CoWoS Advanced Packaging CapEx: Annual capital-expenditure guidance leads semiconductor equipment demand.",
                    "Asia & Global Tech Read-Through: Directly anchors SOX momentum and offshore HSTECH hardware sentiment."
                ],
                zh: [
                    "2nm/3nm 先进制程稼动率：晶圆定价权与 AI 加速芯片营收占比反映真实算力需求。",
                    "CoWoS 先进封装与年度 CapEx：资本开支上修/下修领先反映全球半导体设备周期。",
                    "跨太平洋科技联动：业绩指引直接牵动费城半导体与离岸港股科技供应链情绪。"
                ]
            )
        default:
            return (
                en: [
                    "Headline vs Core Surprise: Compare consensus expectations against underlying trend components.",
                    "Rates & Dollar First-Order Move: Watch US10Y and DXY during the opening 15-minute price-discovery window.",
                    "Cross-Asset Regime Confirmation: Verify whether equities and volatility confirm the bond-market signal."
                ],
                zh: [
                    "预期差与核心分项：重点对比市场一致预期与核心趋势分项的偏离幅度。",
                    "利率与美元第一反应：紧盯数据公布后 15 分钟内美债收益率与美元指数方向。",
                    "跨资产共振验证：确认权益与波动率是否与债市定价发出同向宏观信号。"
                ]
            )
        }
    }

    private static func catalystShockProfile(
        code: String,
        tier: EventTier,
        titleEN: String
    ) -> CatalystShockProfile {
        switch code {
        case "FOMC":
            let hasDotPlot = titleEN.contains("Dot Plot") || titleEN.contains("SEP")
            if hasDotPlot {
                return CatalystShockProfile(
                    shocks: ShockParameters(
                        rateShockBps: 50,
                        oilShockPercent: 4,
                        vixShockPoints: 6,
                        dxyShockPercent: 2.0
                    ),
                    scenarioTitleEN: "Hawkish Dot-Plot Surprise",
                    scenarioTitleZH: "鹰派点阵图冲击",
                    rationaleEN: "Models a +50 bps median-dot repricing with firmer USD (+2.0%) and equity vol expansion (+6 VIX).",
                    rationaleZH: "模拟点阵图中位数上移推升美债 +50 bps、美元 +2.0% 及波动率走扩（VIX +6）。"
                )
            }
            return CatalystShockProfile(
                shocks: ShockParameters(
                    rateShockBps: 35,
                    oilShockPercent: 2,
                    vixShockPoints: 4,
                    dxyShockPercent: 1.5
                ),
                scenarioTitleEN: "Hawkish Statement Repricing",
                scenarioTitleZH: "鹰派声明重定价",
                rationaleEN: "Captures a +35 bps curve shift and tighter dollar funding (+1.5% DXY) on firmer Fed guidance.",
                rationaleZH: "刻画美联储指引偏鹰触发美债 +35 bps、美元走强 +1.5% 的跨资产紧缩传导。"
            )
        case "US CPI":
            return CatalystShockProfile(
                shocks: ShockParameters(
                    rateShockBps: 45,
                    oilShockPercent: 6,
                    vixShockPoints: 5,
                    dxyShockPercent: 2.0
                ),
                scenarioTitleEN: "Hot Core CPI Print",
                scenarioTitleZH: "美国 CPI 超预期升温",
                rationaleEN: "Simulates sticky supercore inflation lifting US 10Y +45 bps, DXY +2.0%, and compressing long-duration tech & gold.",
                rationaleZH: "模拟核心服务通胀超预期，推升美债 +45 bps 与美元 +2.0%，压制科技估值与黄金。"
            )
        case "US NFP":
            return CatalystShockProfile(
                shocks: ShockParameters(
                    rateShockBps: 35,
                    oilShockPercent: 4,
                    vixShockPoints: 3,
                    dxyShockPercent: 1.5
                ),
                scenarioTitleEN: "Hot Payrolls & Wage Surprise",
                scenarioTitleZH: "非农就业与时薪超预期",
                rationaleEN: "Models resilient hiring & wage acceleration lifting yields (+35 bps) and USD (+1.5%) while testing equity multiples.",
                rationaleZH: "模拟强劲就业与时薪增速推升利率 +35 bps、美元 +1.5%，检验权益估值承压幅度。"
            )
        case "BOJ":
            let vixBump: Double = tier == .tier1 ? 7.0 : 5.0
            let rateBump: Double = tier == .tier1 ? 25.0 : 20.0
            return CatalystShockProfile(
                shocks: ShockParameters(
                    rateShockBps: rateBump,
                    oilShockPercent: -4,
                    vixShockPoints: vixBump,
                    dxyShockPercent: -2.5
                ),
                scenarioTitleEN: "Hawkish BOJ & Yen Carry Unwind",
                scenarioTitleZH: "日央行鹰派与日元套息平仓",
                rationaleEN: "Models a yen surge (-2.5% DXY), global term-premium lift (+\(Int(rateBump)) bps), and cross-asset vol spillover (+\(Int(vixBump)) VIX).",
                rationaleZH: "模拟日元急升（美元 -2.5%）、全球长端期限溢价上行（+\(Int(rateBump)) bps）与跨资产波动外溢（VIX +\(Int(vixBump))）。"
            )
        case "CORE PCE":
            let rateBump: Double = tier == .tier1 ? 30.0 : 25.0
            return CatalystShockProfile(
                shocks: ShockParameters(
                    rateShockBps: rateBump,
                    oilShockPercent: 4,
                    vixShockPoints: 4,
                    dxyShockPercent: 1.5
                ),
                scenarioTitleEN: "Sticky Core PCE Surprise",
                scenarioTitleZH: "核心 PCE 通胀粘性冲击",
                rationaleEN: "Captures a +0.1% Core PCE upside beat pushing 10Y yields +\(Int(rateBump)) bps higher into thinner month-end liquidity.",
                rationaleZH: "刻画核心 PCE 超预期 0.1 个百分点引发的美债 +\(Int(rateBump)) bps 与温和波动率抬升。"
            )
        case "ECB":
            return CatalystShockProfile(
                shocks: ShockParameters(
                    rateShockBps: -20,
                    oilShockPercent: -2,
                    vixShockPoints: 2,
                    dxyShockPercent: 2.0
                ),
                scenarioTitleEN: "Dovish ECB Policy Divergence",
                scenarioTitleZH: "欧央行鸽派与欧美利差走阔",
                rationaleEN: "Simulates wider transatlantic rate spreads lifting DXY +2.0% while easing global sovereign yields (-20 bps).",
                rationaleZH: "模拟欧美利差走阔推升美元指数 +2.0%，同时缓和全球主权债利率压力（-20 bps）。"
            )
        case "NVDA":
            return CatalystShockProfile(
                shocks: ShockParameters(
                    rateShockBps: -15,
                    oilShockPercent: -4,
                    vixShockPoints: 9,
                    dxyShockPercent: 1.0
                ),
                scenarioTitleEN: "AI CapEx Volatility Shock",
                scenarioTitleZH: "AI 算力指引波动率冲击",
                rationaleEN: "Stress-tests a guidance miss driving a +9 pt VIX expansion, high-beta SOX/NDX de-risking, and safe-haven bond bid.",
                rationaleZH: "测试算力指引不及预期触发 VIX +9 点走扩、半导体/纳指去杠杆及美债避险回流。"
            )
        case "TSM":
            return CatalystShockProfile(
                shocks: ShockParameters(
                    rateShockBps: -10,
                    oilShockPercent: -2,
                    vixShockPoints: 6,
                    dxyShockPercent: 1.0
                ),
                scenarioTitleEN: "Foundry CapEx Caution Pulse",
                scenarioTitleZH: "晶圆资本开支谨慎冲击",
                rationaleEN: "Simulates cautious CoWoS/CapEx commentary lifting VIX +6 pts and weighing on global semiconductor & Asia tech beta.",
                rationaleZH: "模拟先进封装与资本开支措辞趋谨慎，引发 VIX +6 点并压制全球半导体与亚洲科技弹性。"
            )
        default:
            return CatalystShockProfile(
                shocks: ShockParameters(
                    rateShockBps: 25,
                    oilShockPercent: 4,
                    vixShockPoints: 4,
                    dxyShockPercent: 1.0
                ),
                scenarioTitleEN: "Macro Catalyst Repricing",
                scenarioTitleZH: "宏观催化预期差重定价",
                rationaleEN: "Baseline macro surprise stress test combining +25 bps rate repricing, +1.0% DXY strength, and +4 VIX expansion.",
                rationaleZH: "基准宏观预期差压力测试：模拟利率 +25 bps、美元 +1.0% 与波动率走扩（VIX +4）。"
            )
        }
    }
}

public enum ReminderToggleResult: Equatable, Sendable {
    case scheduled
    case removed
    case denied
    case tooSoonOrPast
}

public enum MacroNotificationHelper: Sendable {
    private static let identifierPrefix = "com.kzg.macropulse.event."

    public static func identifier(for eventID: String) -> String {
        identifierPrefix + eventID
    }

    public static func pendingEventIDs() async -> Set<String> {
        let requests = await UNUserNotificationCenter.current().pendingNotificationRequests()
        var ids = Set<String>()
        for req in requests where req.identifier.hasPrefix(identifierPrefix) {
            let trimmed = String(req.identifier.dropFirst(identifierPrefix.count))
            ids.insert(trimmed)
        }
        return ids
    }

    /// Requests notification permission strictly on explicit user tap, never on app launch.
    public static func toggleReminder(
        for event: MacroEvent,
        isChinese: Bool,
        currentlyScheduled: Bool,
        now: Date = Date()
    ) async -> ReminderToggleResult {
        let center = UNUserNotificationCenter.current()
        let requestID = identifier(for: event.id)

        if currentlyScheduled {
            center.removePendingNotificationRequests(withIdentifiers: [requestID])
            return .removed
        }

        let triggerDate = event.date.addingTimeInterval(-1_800)
        guard triggerDate > now.addingTimeInterval(30) else {
            return .tooSoonOrPast
        }

        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .notDetermined:
            let granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
            guard granted else { return .denied }
        case .authorized, .provisional, .ephemeral:
            break
        case .denied:
            return .denied
        @unknown default:
            return .denied
        }

        let content = UNMutableNotificationContent()
        content.title = isChinese
            ? "宏观催化倒计时 30 分钟 · \(event.code)"
            : "30m to Macro Catalyst · \(event.code)"
        content.body = "\(event.title(isChinese: isChinese)) — \(event.historicalVolTag)"
        content.sound = .default

        let calendar = Calendar.current
        let dateComponents = calendar.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: triggerDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: false)
        let request = UNNotificationRequest(identifier: requestID, content: content, trigger: trigger)

        do {
            try await center.add(request)
            return .scheduled
        } catch {
            return .denied
        }
    }
}
