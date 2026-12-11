import Foundation

public struct ChangelogBullet: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let tagEN: String
    public let tagZH: String
    public let titleEN: String
    public let titleZH: String
    public let detailEN: String
    public let detailZH: String

    public init(
        id: String,
        tagEN: String,
        tagZH: String,
        titleEN: String,
        titleZH: String,
        detailEN: String,
        detailZH: String
    ) {
        self.id = id
        self.tagEN = tagEN
        self.tagZH = tagZH
        self.titleEN = titleEN
        self.titleZH = titleZH
        self.detailEN = detailEN
        self.detailZH = detailZH
    }

    public func tag(isChinese: Bool) -> String {
        isChinese ? tagZH : tagEN
    }

    public func title(isChinese: Bool) -> String {
        isChinese ? titleZH : titleEN
    }

    public func detail(isChinese: Bool) -> String {
        isChinese ? detailZH : detailEN
    }
}

public struct ChangelogRelease: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let version: String
    public let releaseDate: String
    public let summaryEN: String
    public let summaryZH: String
    public let highlights: [ChangelogBullet]

    public init(
        id: String,
        version: String,
        releaseDate: String,
        summaryEN: String,
        summaryZH: String,
        highlights: [ChangelogBullet]
    ) {
        self.id = id
        self.version = version
        self.releaseDate = releaseDate
        self.summaryEN = summaryEN
        self.summaryZH = summaryZH
        self.highlights = highlights
    }

    public func summary(isChinese: Bool) -> String {
        isChinese ? summaryZH : summaryEN
    }
}

public enum MacroPulseChangelog: Sendable {
    public static let currentVersion: String = "1.01"

    public static let releases: [ChangelogRelease] = [
        ChangelogRelease(
            id: "release_1_01",
            version: "1.01",
            releaseDate: "2026-12-11",
            summaryEN: "Deep Regime Attribution, 1-Tap Catalyst Simulation, Persisted Portfolio Mix & In-App Evolution Log.",
            summaryZH: "上线宏观象限因子拆解、日历一键直通压力测试、情景组合持久化与端内演进日志。",
            highlights: [
                ChangelogBullet(
                    id: "v101_radar_attribution",
                    tagEN: "RADAR",
                    tagZH: "雷达",
                    titleEN: "Radar Factor Attribution & Flip Thresholds",
                    titleZH: "象限因子拆解与反转阈值提示",
                    detailEN: "Decomposes Liquidity, Growth, and Stress scores to exact benchmark point contributions and surfaces the closest regime-flip thresholds with 1-tap Stress Lab launch.",
                    detailZH: "将流动性、增长与压力分值精确拆解至各核心资产点数贡献，并动态展示最近象限反转条件与一键压力模拟入口。"
                ),
                ChangelogBullet(
                    id: "v101_catalyst_stress",
                    tagEN: "CALENDAR",
                    tagZH: "日历",
                    titleEN: "1-Tap Catalyst-to-Stress Simulation & Category Filter",
                    titleZH: "宏观催化一键直通压力测试与分类筛选",
                    detailEN: "Every FOMC, CPI, NFP, BOJ, ECB, PCE, NVDA, and TSMC event now carries a calibrated 4-factor shock profile plus multi-category filtering across Central Banks, Inflation, Labor, and Semis.",
                    detailZH: "为 FOMC、CPI、非农、日/欧央行、PCE 及芯片财报内置四因子冲击模板，并支持按央行、通胀、就业与芯片分类精准筛选。"
                ),
                ChangelogBullet(
                    id: "v101_mix_persistence",
                    tagEN: "STRESS LAB",
                    tagZH: "压力测试",
                    titleEN: "Persisted Mix + Risk Driver / Best Hedge Strip",
                    titleZH: "模拟组合持久化与主拖累/最佳缓冲透视",
                    detailEN: "Your educational 4-bucket allocation now persists across launches and highlights the primary drawdown driver, best defensive hedge, and drawdown severity tier in real time.",
                    detailZH: "四类资产教学配比现已跨重启自动持久化，并实时标注当前冲击下的核心拖累项、最佳对冲缓冲及回撤风险等级。"
                ),
                ChangelogBullet(
                    id: "v101_evolution_log",
                    tagEN: "EVOLUTION",
                    tagZH: "演进日志",
                    titleEN: "In-App Evolution Log",
                    titleZH: "应用内版本演进日志",
                    detailEN: "Inspect every shipped MacroPulse model, workflow, and precision-instrument upgrade directly inside Settings without leaving the terminal.",
                    detailZH: "在设置页随时回溯 MacroPulse 每次量化模型、交互与精密仪器升级记录，信息透明可追踪。"
                )
            ]
        ),
        ChangelogRelease(
            id: "release_1_00",
            version: "1.00",
            releaseDate: "2026-12-09",
            summaryEN: "Initial App Store release of the MacroPulse cross-asset macro regime & stress-testing terminal.",
            summaryZH: "MacroPulse 跨资产宏观象限与压力测试终端 App Store 首发上线。",
            highlights: [
                ChangelogBullet(
                    id: "v100_regime_compass",
                    tagEN: "RADAR",
                    tagZH: "雷达",
                    titleEN: "4-Quadrant Macro Regime Compass & 30D Trail",
                    titleZH: "四象限宏观罗盘与 30 日轨迹追踪",
                    detailEN: "Tracks 10 live global benchmarks across Rates, FX, Volatility, Commodities, Equities, and Crypto with a 6-stop 30-day regime trajectory and cross-asset divergence alerts.",
                    detailZH: "实时追踪利率、汇率、波动率、商品、权益与加密 10 大全球基准，完整呈现 30 日象限迁移轨迹与跨市场背离预警。"
                ),
                ChangelogBullet(
                    id: "v100_stress_lab",
                    tagEN: "STRESS LAB",
                    tagZH: "压力测试",
                    titleEN: "4-Factor Stress Lab & 8×8 Correlation Matrix",
                    titleZH: "四因子压力测试舱与 8×8 相关性矩阵",
                    detailEN: "Precision faders for US 10Y, WTI Oil, VIX, and DXY shocks paired with 5 institutional presets, custom saved scenarios, and a positive semi-definite 8×8 empirical correlation explorer.",
                    detailZH: "精密推子调节美债、原油、VIX 与美元冲击，内置 5 套机构剧本、自定义存档及全 28 组跨资产传导机理说明。"
                ),
                ChangelogBullet(
                    id: "v100_calendar_brief",
                    tagEN: "BRIEF",
                    tagZH: "晨报",
                    titleEN: "Catalyst Calendar, Morning Brief Studio & Widgets",
                    titleZH: "宏观催化日历、晨报海报工坊与桌面小组件",
                    detailEN: "Includes 26 global macro catalysts with 30-minute local reminders, 3 luxury 1080×1350 Morning Brief poster editions, and live Home & Lock Screen WidgetKit instruments.",
                    detailZH: "涵盖 26 场全球重磅宏观日程与提前 30 分钟本地提醒、3 款 1080×1350 奢感晨报海报主题以及主屏/锁屏实时小组件。"
                )
            ]
        )
    ]
}
