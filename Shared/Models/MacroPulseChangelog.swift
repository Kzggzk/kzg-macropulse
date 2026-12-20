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
    public static let currentVersion: String = "1.07"

    public static let releases: [ChangelogRelease] = [
        ChangelogRelease(
            id: "release_1_07",
            version: "1.07",
            releaseDate: "2026-12-20",
            summaryEN: "Stability & Reliability Update: Resolves real-device crash, hang, and memory issues reported after v1.06 across launch, tactile feedback, 36-asset Radar & iPad charts, 3-page PDF export, Widgets, modal transitions, and localized inputs while preserving the complete 36-benchmark terminal.",
            summaryZH: "全面稳定性与可靠性更新：针对 v1.06 上线后真机反馈的闪退、卡死与高内存问题进行全链路修复，涵盖冷启动与触感反馈、36 项雷达与 iPad 图表、三页 PDF 导出、小组件内存预算、弹窗转场与多地区数字输入，同时完整保留 36 大宏观基准终端功能。",
            highlights: [
                ChangelogBullet(
                    id: "v107_haptics_concurrency",
                    tagEN: "STABILITY",
                    tagZH: "启动稳定",
                    titleEN: "Reliable Launch, Tactile Feedback & Unified Modal Navigation",
                    titleZH: "稳健冷启动、触感反馈与统一弹窗路由",
                    detailEN: "Replaces custom audio-haptic session startup with lightweight native tactile feedback that pauses automatically when inactive or in Low Power Mode, removes launch-time disk writes, and routes every sheet through a single modal coordinator to eliminate double-tap and cross-sheet transition crashes.",
                    detailZH: "以轻量原生触感反馈替代复杂触感引擎，在切后台及低电量模式下自动静默，移除启动期同步落盘，并将全应用所有弹窗收口至单一路由调度，彻底消除快速点击与跨弹窗切换引发的闪退。"
                ),
                ChangelogBullet(
                    id: "v107_canvas_radar_cache",
                    tagEN: "PERFORMANCE",
                    tagZH: "流畅渲染",
                    titleEN: "Lightweight 36-Asset Radar & iPad Charts with Smart Caching",
                    titleZH: "36 项雷达与 iPad 轻量图表及高频测算缓存",
                    detailEN: "Renders all 36 Radar mini-charts and the iPad quick inspector sparkline with lightweight vector drawing, caches yield curve, top movers, trading sessions, rolling 30D correlations, and stress telemetry, and improves iPad tab-bar layout compatibility.",
                    detailZH: "将雷达页 36 项资产及 iPad 快捷预览迷你走势升级为极简矢量绘制，缓存美债曲线、异动榜、交易时段、30 日滚动相关性与压力推演计算，并优化 iPad 顶部标签栏与大屏适配。"
                ),
                ChangelogBullet(
                    id: "v107_lazy_pdf_memory",
                    tagEN: "MEMORY",
                    tagZH: "导出与小组件",
                    titleEN: "Responsive 3-Page PDF Export & Low-Memory Widgets",
                    titleZH: "零卡死三页 PDF 导出与低内存小组件",
                    detailEN: "Generates the 3-page executive PDF monograph asynchronously on demand with page-by-page memory cleanup to eliminate export freezes and memory spikes, and focuses Widget refreshes on core indicators with a 15-minute cache window to stay comfortably within system memory limits.",
                    detailZH: "将三页高管级 PDF 专著改为点击导出时异步按页生成并逐页释放内存，消除导出卡死与峰值内存溢出；小组件刷新聚焦核心指标并延长缓存窗口至 15 分钟，持续满足系统低内存限制。"
                ),
                ChangelogBullet(
                    id: "v107_data_modal_hardening",
                    tagEN: "HARDENING",
                    tagZH: "数据与交互加固",
                    titleEN: "Offline Resilience, Input Safety & Regional Compatibility",
                    titleZH: "弱网容错、数值防护与多地区兼容",
                    detailEN: "Sanitizes cached and live market histories against missing or duplicate values, fails fast when offline instead of stalling, supports comma-decimal alert thresholds, fixes non-Gregorian calendar reminders, and restores full unlock tracking for Stress Architect and Monograph Author medals.",
                    detailZH: "对本地缓存与实时行情实施缺失值与重复时间戳清洗，弱网或离线时快速降级不再久等，支持欧式逗号小数预警阈值，修复非公历设备日历提醒偏差，并打通压力架构师与专著作者勋章解锁。"
                )
            ]
        ),
        ChangelogRelease(
            id: "release_1_06",
            version: "1.06",
            releaseDate: "2026-12-15",
            summaryEN: "36-Asset Sovereign Macro Terminal Upgrade: 36 Live Global Benchmarks with AI Mega-Cap Bellwethers across 8 Asset Classes, Live 4-Tenor US Treasury Yield Curve & 8-Ratio Explorer, 60-Second Morning Ritual & Macro Arcade (Daily Calls, 12-Crisis Time Machine & 8 Medals), Head-to-Head Asset Duel (PK) & Universal Search, Live Global Trading Floor Clock with Custom Desks & Notes, and Live Rolling 30D Correlation Matrix with 3-Page PDF Monograph Export.",
            summaryZH: "36 大基准旗舰宏观终端升级：扩展至覆盖 8 大资产类别的 36 项全球实时基准（新增 AI 龙头风向标的）、实时 4 期限美债收益率曲线与 8 大宏观比值探索器、60 秒晨间仪式与宏观竞技场（每日方向预判、12 次历史危机时光机与 8 枚勋章）、资产 1v1 对决（PK）与全局搜索、全球交易大厅实时时钟及自定义席位/笔记，以及实时 30 日滚动相关性矩阵与三页高管级 PDF 宏观简报导出。",
            highlights: [
                ChangelogBullet(
                    id: "v106_36_benchmarks",
                    tagEN: "36 ASSETS",
                    tagZH: "36 大基准",
                    titleEN: "36 Global Benchmarks & AI Mega-Cap Bellwethers",
                    titleZH: "36 项全球实时基准与 AI 龙头风向标的",
                    detailEN: "Introduces the Mega-Cap 8th asset class (NVIDIA, Apple, Microsoft, Tesla, TSMC ADR, Amazon) alongside US 5Y/30Y Treasuries, Germany DAX 40, EM & US Financials ETFs, and Solana (with US-safe Coinbase/Kraken fallback), plus AI & Mega-Cap and Europe & EM curated desks and 20-asset multi-currency conversion.",
                    detailZH: "新增第 8 大类「龙头风向」（英伟达、苹果、微软、特斯拉、台积电、亚马逊），并同步纳入 5Y/30Y 美债、德国 DAX40、新兴市场与美国金融 ETF 及 Solana（配备 Coinbase/Kraken 双重备用源），上线 AI 龙头与欧亚新兴席位及 20 项美元资产多币种换算。"
                ),
                ChangelogBullet(
                    id: "v106_yield_curve_ratios",
                    tagEN: "CURVE & RATIOS",
                    tagZH: "曲线与比值",
                    titleEN: "Live 4-Tenor US Treasury Yield Curve & 8-Ratio Explorer",
                    titleZH: "实时 4 期限美债收益率曲线与 8 大宏观比值探索器",
                    detailEN: "Plots the live 3M–5Y–10Y–30Y Treasury curve against its 30-day prior with slope, butterfly convexity, and shape classification, paired with an interactive 8-ratio explorer (10Y–3M, Gold/Silver, Copper/Gold, RUT/SPX, HYG/LQD, TIP/TLT, USD/JPY, HYG) featuring EMA(20), bands, and Z-score percentiles.",
                    detailZH: "同图呈现 3M–5Y–10Y–30Y 实时美债曲线与 30 日前轨迹，量化斜率、蝶式凸度与形态判定；同步推出 8 大宏观比值深度探索器（含 EMA20、波动带、30 日 Z-Score 与历史分位）。"
                ),
                ChangelogBullet(
                    id: "v106_ritual_arcade",
                    tagEN: "RITUAL & ARCADE",
                    tagZH: "晨课与挑战",
                    titleEN: "Morning Ritual (60s) & Macro Arcade",
                    titleZH: "60 秒晨间仪式与宏观竞技场",
                    detailEN: "Start every session with a guided 60-second Morning Ritual covering regime posture, key movers, and next catalysts, then sharpen macro intuition in the Arcade via Daily Calls, the 12-Crisis Time Machine, and 8 unlockable discipline medals.",
                    detailZH: "通过 60 秒引导式晨间仪式快速掌握当日体制象限、核心异动与待公布催化，并在宏观竞技场中挑战每日方向预判、12 场历史危机时光机复盘与 8 枚可解锁纪律勋章。"
                ),
                ChangelogBullet(
                    id: "v106_duel_search",
                    tagEN: "DUEL & SEARCH",
                    tagZH: "对决与搜索",
                    titleEN: "Head-to-Head Asset Duel (PK) & Universal Search",
                    titleZH: "资产 1v1 对决（PK）与全局即时搜索",
                    detailEN: "Pit any two of the 36 benchmarks side by side with Base-100 normalized curves, relative-strength spread, A/B ratio, and rolling correlation—and jump instantaneously across assets, ratios, quadrants, and quick tools via Universal Search.",
                    detailZH: "任选 36 项基准中任意两项进行同屏对比，直览归一化收益曲线、相对强弱差、A/B 比值与滚动相关性；全新全局搜索支持跨资产、比值、象限与快捷工具毫秒直达。"
                ),
                ChangelogBullet(
                    id: "v106_floor_clock_desks",
                    tagEN: "DESK & CLOCK",
                    tagZH: "时钟与笔记",
                    titleEN: "Live Global Trading Floor Clock & Custom Desks / Notes",
                    titleZH: "全球交易大厅实时时钟与自定义席位 / 笔记",
                    detailEN: "Track Tokyo, Hong Kong/Shanghai, London, and New York live session states at a glance, assemble custom watchlist desks with persisted ordering, and attach private dated conviction notes directly to any benchmark across 39 alertable metrics.",
                    detailZH: "一屏追踪东京、港沪、伦敦与纽约四大交易时段实时开闭市状态，支持自由创建并持久保存自定义观察席位，为任意基准撰写私密复盘笔记，并将宏观预警指标扩展至 39 项。"
                ),
                ChangelogBullet(
                    id: "v106_corr_pdf",
                    tagEN: "CORR & PDF",
                    tagZH: "相关性与简报",
                    titleEN: "Live Rolling 30D Correlation & 3-Page PDF Monograph",
                    titleZH: "实时 30 日滚动相关性矩阵与三页 PDF 专著简报",
                    detailEN: "Computes live realized 30-day rolling Pearson correlations alongside empirical structural priors to reveal cross-asset correlation-break shifts, and upgrades Executive PDF export to a publication-grade 3-page monograph including curve and correlation telemetry.",
                    detailZH: "实时计算已实现 30 日滚动皮尔逊相关性并与经验结构先验对照，敏锐捕捉跨资产相关性断裂信号；高管级 PDF 导出升级为三页出版级专著，新增收益率曲线与相关性全景页。"
                )
            ]
        ),
        ChangelogRelease(
            id: "release_1_05",
            version: "1.05",
            releaseDate: "2026-12-15",
            summaryEN: "Global Valuation, Desk Curation & Risk-Budget Engine Upgrade: Live Multi-Currency Overlay (USD / CNY ¥/克 / JPY / EUR), 6 Curated Institutional Watchlist Desks, 90-Day Realized Regime History Ledger with Session Deltas, Drawdown Risk Budget & 1-Tap Auto-Fit Solver, and 2-Page Executive PDF Monograph Export.",
            summaryZH: "多币种估值、机构观察席位与风险预算引擎升级：实时多币种计价叠加（USD / CNY 黄金白银克价 ¥/克 / JPY / EUR）、6 大机构级观察席位、90 日已实现体制历史账本与跨日变动摘要、最大回撤风险预算及一键适配求解器、以及双页高管级 PDF 宏观简报导出。",
            highlights: [
                ChangelogBullet(
                    id: "v105_multi_currency",
                    tagEN: "FX OVERLAY",
                    tagZH: "多币种计价",
                    titleEN: "Multi-Currency Valuation Overlay (USD / CNY ¥/克 / JPY / EUR)",
                    titleZH: "实时多币种计价叠加（含黄金白银人民币克价 ¥/克）",
                    detailEN: "Converts all 11 USD-denominated commodities, crypto, and bond ETFs instantaneously using live FX feeds—complete with automatic CNY per-gram pricing (¥/克) for COMEX Gold and Silver.",
                    detailZH: "基于实时汇率即时换算全部 11 项美元计价大宗商品、加密资产与债券 ETF，并为 COMEX 黄金与白银自动计算人民币每克折算价（¥/克）。"
                ),
                ChangelogBullet(
                    id: "v105_watchlist_desks",
                    tagEN: "DESKS",
                    tagZH: "机构席位",
                    titleEN: "Institutional Watchlist Desks (6 Curated Lenses)",
                    titleZH: "6 大机构级宏观观察席位一键切换",
                    detailEN: "Focus the Radar instantaneously across All 24, Pinned, Asia & China, US Tech & AI Liquidity, Inflation & Real Assets, and Credit & Recession Cycle desks with persisted desk state.",
                    detailZH: "支持在全部 24 项、已置顶、亚太宏观、美股流动性、通胀商品、信用与衰退 6 大精选视角间毫秒级切换，自动记忆您的首选观察席位。"
                ),
                ChangelogBullet(
                    id: "v105_regime_ledger",
                    tagEN: "LEDGER",
                    tagZH: "体制账本",
                    titleEN: "Realized Regime History Ledger & Session Deltas",
                    titleZH: "90 日已实现宏观体制账本与跨日变动追踪",
                    detailEN: "Records daily UTC regime snapshots (scores, confidence, and anchor quotes) up to 90 sessions, seeded with prior-week trajectory checkpoints to surface instant session-over-session deltas.",
                    detailZH: "按 UTC 交易日自动记录长达 90 期的宏观体制评分、置信度与核心锚点行情，首开即衔接近周轨迹基线并计算跨日分数与象限变动。"
                ),
                ChangelogBullet(
                    id: "v105_risk_budget_autofit",
                    tagEN: "RISK SOLVER",
                    tagZH: "预算求解",
                    titleEN: "Drawdown Risk Budget & 1-Tap Auto-Fit Solver",
                    titleZH: "最大回撤风险预算与一键防御适配求解器",
                    detailEN: "Set a custom max-drawdown tolerance inside Stress Lab to monitor live budget utilization and run the iterative Auto-Fit solver that rotates risk beta into optimal defensive hedges.",
                    detailZH: "在压力测试舱自定义最大回撤容忍上限，实时监测预算占用与超限缺口，并支持一键迭代求解将高 Beta 仓位旋转至最优防御对冲组合。"
                ),
                ChangelogBullet(
                    id: "v105_executive_pdf",
                    tagEN: "PDF EXPORT",
                    tagZH: "高管简报",
                    titleEN: "2-Page Executive PDF Monograph Export",
                    titleZH: "双页机构级宏观 PDF 深度简报导出",
                    detailEN: "Exports a clean, publication-grade 2-page bilingual PDF monograph combining the live Regime Compass, breadth gauges, realized ledger tape, stress telemetry, and macro calendar.",
                    detailZH: "一键导出双页中英双语高管级 PDF 宏观简报，完整汇集四象限罗盘、广度仪、体制历史账本、压力测试结果与近期宏观催化日程。"
                )
            ]
        ),
        ChangelogRelease(
            id: "release_1_04",
            version: "1.04",
            releaseDate: "2026-12-12",
            summaryEN: "24-Asset Global Macro Desk & Recursive Discovery Upgrade: 24 Live Benchmarks across 7 Asset Classes, 8 Institutional Breadth Gauges, Interactive Quadrant Encyclopedia & Peer Correlation Web, 6-Factor Stress Lab with Historical Analog Radar & Causal Transmission Chain, and Verified 2026–2027 Macro Calendar.",
            summaryZH: "24 大全球宏观基准与深度探索升级：覆盖 7 大资产类别的 24 项实时基准、8 大机构广度仪、交互式四象限百科与关联资产传导网、6 因子压力测试舱（历史相似危机雷达 + 三阶因果链 + 组合倾斜方案）以及官方核验 2026–2027 宏观日历。",
            highlights: [
                ChangelogBullet(
                    id: "v104_24_benchmarks",
                    tagEN: "24 ASSETS",
                    tagZH: "24 大基准",
                    titleEN: "24 Live Global Benchmarks across 7 Asset Classes",
                    titleZH: "全球 24 大实时基准与 8 维机构广度仪",
                    detailEN: "Introduces the Credit asset class alongside TIP, LQD, EUR/USD, USD/CNY, Silver, Natural Gas, Russell 2000, and Nikkei 225—powering 8 live breadth gauges including Gold/Silver, RUT/SPX, HYG/LQD, and TIP/TLT breakevens.",
                    detailZH: "新增信用债类别并上线 TIPS 通胀债、LQD 投资级债、欧元/美元、美元/人民币、白银、天然气、罗素 2000 与日经 225，同步扩展至金银比、小盘股广度、信用利差与通胀盈亏平衡 8 大实时广度指标。"
                ),
                ChangelogBullet(
                    id: "v104_black_hole_explorer",
                    tagEN: "DEEP GRAPH",
                    tagZH: "深度探索",
                    titleEN: "Quadrant Encyclopedia & Interactive Peer Correlation Web",
                    titleZH: "四象限宏观百科与递归关联资产探索网",
                    detailEN: "Tap Q1–Q4 on the Compass for historical shares, transmission mechanisms, and favored assets; drill into any benchmark's RSI(14), 30D Z-Score, Annualized Vol, 4-factor sensitivity, and top 4 correlated peers with breadcrumb navigation.",
                    detailZH: "轻点罗盘 Q1–Q4 即可查阅历史占比、传导机理与优势资产；详情页新增 RSI(14)、30 日 Z-Score、年化波动率、四因子敏感度及 Top 4 关联资产递归跳转导航。"
                ),
                ChangelogBullet(
                    id: "v104_analog_transmission",
                    tagEN: "STRESS LAB",
                    tagZH: "因果推演",
                    titleEN: "6-Factor Stress Lab, Historical Analog Radar & Causal Chain",
                    titleZH: "6 因子压力舱、历史相似雷达与三阶因果链",
                    detailEN: "Unlocks Credit Spread (bps) and Yen Carry (%) Pro faders paired with cosine-matched historical crisis analogs (2008–2024), an interactive 3-hop causal transmission tree, and 3 one-tap portfolio tilt solutions.",
                    detailZH: "新增信用利差与日元套息两项专业推子，内置 2008–2024 历史危机余弦匹配雷达、可点击展开的三阶因果传导树与三套一键应用的教育组合倾斜方案。"
                ),
                ChangelogBullet(
                    id: "v104_verified_calendar",
                    tagEN: "CALENDAR",
                    tagZH: "核验日历",
                    titleEN: "Fact-Checked 2026–2027 Official Macro Catalyst Calendar",
                    titleZH: "官方核验 2026–2027 全球宏观催化日程",
                    detailEN: "Reconciles exact Federal Reserve, BLS, BEA, BoE, ECB, and BoJ dates—including the revised 2027 FOMC schedule and a 7-day Recent Releases archive preserving the Dec 9 FOMC & Dec 10 CPI prints.",
                    detailZH: "全面校准美联储、BLS、BEA、英央行、欧央行与日央行官方发布时间表，涵盖 2027 年修订版 FOMC 日程与 7 日近期公布档案，完整收录 12 月 9 日 FOMC 与 12 月 10 日 CPI。"
                ),
                ChangelogBullet(
                    id: "v104_ipad_horology",
                    tagEN: "IPAD & CRAFT",
                    tagZH: "双端精工",
                    titleEN: "iPad Pro Split Command Desk & Horological Motion",
                    titleZH: "iPad Pro 双栏指挥台与精密制表动效",
                    detailEN: "Upgrades iPad Pro into a dual-pane institutional workspace with an inline Quick Inspector, smooth numeric roll transitions, 27-metric Macro Alert Watch, and Reduce Motion-aware compass breathing halos.",
                    detailZH: "iPad Pro 升级为双栏机构工作台并配备行内速览面板，融合数字滚动过渡、27 项宏观阈值监测与遵循辅助功能减弱动态效果的罗盘呼吸光环。"
                )
            ]
        ),
        ChangelogRelease(
            id: "release_1_03",
            version: "1.03",
            releaseDate: "2026-12-12",
            summaryEN: "Institutional Command Upgrade: Side-by-Side Scenario Comparison (A vs B), Macro Threshold Watch & Live Alerts, Interactive Widget Deep-Links, iPad Pro Dual-Pane Command Deck, and Dual-Page Executive Brief Scorecard.",
            summaryZH: "机构级指挥台演进：上线 A/B 情景双栏对比、自定义宏观阈值预警中心、桌面小组件一键直达深链、iPad Pro 双栏终端布局以及双页高管级晨报评分卡。",
            highlights: [
                ChangelogBullet(
                    id: "v103_scenario_comparison",
                    tagEN: "COMPARE A/B",
                    tagZH: "情景对比",
                    titleEN: "Side-by-Side Scenario Comparison (A vs B)",
                    titleZH: "压力测试 A vs B 双情景并列对比",
                    detailEN: "Pit any two historical crises, institutional presets, custom saved scenarios, or live faders head-to-head across all 16 benchmarks with spread divergence ranking and cross-scenario hedge attribution.",
                    detailZH: "支持将任意历史危机、机构剧本、自定义存档或当前推子两两对决，同步对比全 16 大资产冲击差值、象限分值迁移与跨情景最优防御缓冲。"
                ),
                ChangelogBullet(
                    id: "v103_threshold_alerts",
                    tagEN: "ALERT WATCH",
                    tagZH: "阈值预警",
                    titleEN: "Macro Threshold Watch & Live Alerts",
                    titleZH: "宏观阈值监测与实时异动预警",
                    detailEN: "Monitor custom threshold rules across all 16 instruments, the 10Y–3M yield curve slope, and Macro Stress Score with instant live status evaluation and App Group widget synchronization.",
                    detailZH: "覆盖全部 16 大资产、10Y-3M 收益率曲线利差与跨资产压力分值的可定制阈值规则，支持实时触发研判与 App Group 小组件跨端同步。"
                ),
                ChangelogBullet(
                    id: "v103_widget_deeplinks",
                    tagEN: "DEEP LINKS",
                    tagZH: "组件直达",
                    titleEN: "Interactive Widget Deep-Links",
                    titleZH: "桌面与锁屏小组件交互深链直达",
                    detailEN: "Tap directly from Home or Lock Screen widgets straight into the Radar Quadrant, Stress Lab, Alert Watchlist, or a specific benchmark chart with zero extra navigation steps.",
                    detailZH: "点击主屏或锁屏小组件任意模块即可一键直达宏观雷达、压力测试舱、预警列表或指定资产详情图表，实现毫秒级决策闭环。"
                ),
                ChangelogBullet(
                    id: "v103_ipad_command_deck",
                    tagEN: "IPAD PRO",
                    tagZH: "IPAD 终端",
                    titleEN: "iPad Pro Dual-Pane Command Deck",
                    titleZH: "iPad Pro 双栏宽屏指挥台布局",
                    detailEN: "Unlocks an adaptive wide-canvas two-column institutional layout on iPad so the Regime Compass, 16-asset tape, Stress Lab comparator, and detail analytics remain simultaneously visible.",
                    detailZH: "专为 iPad 宽屏打造自适应双栏机构级终端工作台，让宏观象限罗盘、16 资产矩阵、双情景对比与深度图表同屏并行呈现。"
                ),
                ChangelogBullet(
                    id: "v103_dual_page_brief",
                    tagEN: "BRIEF STUDIO",
                    tagZH: "双页晨报",
                    titleEN: "Dual-Page Executive Brief Scorecard",
                    titleZH: "双页高管级晨报评分卡工坊",
                    detailEN: "Extends Morning Brief Studio with a second Executive Scorecard poster page pairing full-regime breadth, active threshold alerts, and cross-asset attribution for crisp 1080×1350 sharing.",
                    detailZH: "晨报工坊新增第二页高管级评分卡海报，集中呈现宏观广度指标、触发预警与跨资产因子拆解，支持 1080×1350 高清双页联出分享。"
                )
            ]
        ),
        ChangelogRelease(
            id: "release_1_02",
            version: "1.02",
            releaseDate: "2026-12-11",
            summaryEN: "9-Round RPI Mega Upgrade: 16 Global Benchmarks & Curve/Credit/Carry Signals, Museum Ivory Light + Carbon Obsidian Dual Theme, 6-Size Lock & Home Widgets, KZG Monograph Craft, and Interactive 30D Replay.",
            summaryZH: "9轮 RPI 旗舰演进：扩展至全球 16 大核心基准与曲线/信用/套息信号、博物馆浅纸 + 深邃黑曜双主题、6 规格锁屏/主屏小组件、KZG 专著编辑美学、30 日罗盘回放与 ±1σ 波动通道。",
            highlights: [
                ChangelogBullet(
                    id: "v102_16_benchmarks",
                    tagEN: "16 BENCHMARKS",
                    tagZH: "十六基准",
                    titleEN: "16 Global Benchmarks & Curve / Credit / Carry Signals",
                    titleZH: "全球 16 大基准与曲线 / 信用 / 套息广度信号",
                    detailEN: "Adds US 3M T-Bill (^IRX), HYG High-Yield Credit, Dr. Copper (HG=F), USD/JPY Carry (JPY=X), Ethereum (ETH-USD with Coinbase/Kraken fallback), and 20Y+ Treasury ETF (TLT), powering live 10Y–3M slope, Copper/Gold ratio, and cross-market divergence alerts.",
                    detailZH: "新增 3月美债（^IRX）、高收益信用债（HYG）、铜博士（HG=F）、美元/日元套息（JPY=X）、以太坊（ETH-USD 双重备用源）与 20年+长债（TLT），驱动实时 10Y-3M 利差、铜金比与跨市场背离监测。"
                ),
                ChangelogBullet(
                    id: "v102_dual_theme",
                    tagEN: "DUAL THEME",
                    tagZH: "双奢主题",
                    titleEN: "Swiss Museum Ivory Light + Carbon Obsidian Dark Theme",
                    titleZH: "博物馆浅纸亮色 + 深邃黑曜暗色双主题",
                    detailEN: "Switch seamlessly between System, Carbon Obsidian Dark, and Swiss Museum Ivory Light with burnished bronze-gold typography and crisp daylight legibility across every chart, compass, and sheet.",
                    detailZH: "支持跟随系统、深邃黑曜与博物馆浅纸无缝切换，以古铜金排版与高对比度纸感卡片呈现全天候精密终端视觉。"
                ),
                ChangelogBullet(
                    id: "v102_six_widgets",
                    tagEN: "WIDGETS",
                    tagZH: "小组件",
                    titleEN: "Full 6-Size Lock & Home Screen Widget Suite",
                    titleZH: "全 6 规格锁屏与主屏实时小组件矩阵",
                    detailEN: "Upgrades Lock Screen Circular, Rectangular, and Inline instruments alongside Small, Medium, and a new Large Institutional Command Deck displaying live regime scores, 10Y–3M curve, and top divergences.",
                    detailZH: "全面升级锁屏圆形、矩形、行内以及主屏小/中/全新大号机构指挥台小组件，一屏直览象限分值、曲线斜率与核心背离。"
                ),
                ChangelogBullet(
                    id: "v102_compass_volatility",
                    tagEN: "ANALYTICS",
                    tagZH: "交互量化",
                    titleEN: "30D Compass Replay, ±1σ Bands & Historical Crises",
                    titleZH: "30 日罗盘回放、±1σ 波动通道与历史危机重演",
                    detailEN: "Scrub through 6 historical 30D regime checkpoints directly on the Compass, overlay ±1σ rolling volatility envelopes on asset charts, and replay 2020 COVID, 2022 Tightening, and 2024 Yen Carry crises in Stress Lab.",
                    detailZH: "支持在宏观罗盘上逐点回放 30 日象限迁移轨迹、详情图表叠加 ±1σ 滚动波动带，并在压力测试舱一键重演 2020/2022/2024 三大历史危机。"
                ),
                ChangelogBullet(
                    id: "v102_kzg_monograph",
                    tagEN: "KZG DESK",
                    tagZH: "KZG 视点",
                    titleEN: "KZG Monograph Craft & 4-Quadrant Asset Playbooks",
                    titleZH: "KZG 专著编辑美学与全资产四象限行为手册",
                    detailEN: "Introduces the data-grounded KZG Macro Desk daily lens, 16×4 quadrant behavior playbooks with 1-tap driver stress testing, and the optional engraved KZG Monograph Seal on Morning Brief posters.",
                    detailZH: "新增数据驱动的口罩哥宏观视点摘要、16 大资产四象限历史行为手册与一键主驱动冲击推演，以及可自由开关的晨报 KZG 专著印记。"
                )
            ]
        ),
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
