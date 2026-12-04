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

    public func title(isChinese: Bool) -> String { isChinese ? titleZH : titleEN }
    public func watchNote(isChinese: Bool) -> String { isChinese ? watchNoteZH : watchNoteEN }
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
        tierFilter: EventTier? = nil
    ) -> [MacroEvent] {
        // Keep events up to 2 hours after start so active releases remain visible briefly
        let cutoff = now.addingTimeInterval(-7_200)
        let upcoming = allEvents.filter { event in
            let matchesTime = event.date >= cutoff
            let matchesTier = tierFilter == nil || event.tier == tierFilter
            return matchesTime && matchesTier
        }
        if !upcoming.isEmpty {
            return upcoming
        }
        // Fallback if device clock is set past 2027: still show filtered schedule cleanly
        return allEvents.filter { tierFilter == nil || $0.tier == tierFilter }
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
            watchNoteZH: noteZH
        )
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
