import Foundation

public enum AppLanguage: String, CaseIterable, Identifiable, Codable, Hashable, Sendable {
    case system
    case zhHans = "zh-Hans"
    case en

    public var id: String { rawValue }

    public var isChinese: Bool {
        switch self {
        case .zhHans:
            return true
        case .en:
            return false
        case .system:
            return Locale.preferredLanguages.first?.lowercased().hasPrefix("zh") == true
        }
    }

    public func label(in currentChinese: Bool) -> String {
        switch self {
        case .system:
            return currentChinese ? "跟随系统" : "System"
        case .zhHans:
            return "中文"
        case .en:
            return "English"
        }
    }
}

public struct L10n: Hashable, Sendable {
    public let isChinese: Bool

    public init(isChinese: Bool) {
        self.isChinese = isChinese
    }

    public init(language: AppLanguage) {
        self.isChinese = language.isChinese
    }

    public func text(_ en: String, zh: String) -> String {
        isChinese ? zh : en
    }

    // MARK: - Domain Model Localization Helpers

    public func assetName(_ asset: MacroAssetID) -> String {
        isChinese ? asset.chineseName : asset.englishName
    }

    public func assetCompactName(_ asset: MacroAssetID) -> String {
        isChinese ? asset.compactNameZH : asset.compactNameEN
    }

    public func categoryTitle(_ category: AssetCategory) -> String {
        isChinese ? category.titleZH : category.titleEN
    }

    public func driverSummary(_ asset: MacroAssetID) -> String {
        isChinese ? asset.driverSummaryZH : asset.driverSummaryEN
    }

    public func regimeTitle(_ regime: MacroRegime) -> String {
        isChinese ? regime.titleZH : regime.titleEN
    }

    public func regimeShortTag(_ regime: MacroRegime) -> String {
        isChinese ? regime.shortTagZH : regime.shortTagEN
    }

    public func regimeDescription(_ regime: MacroRegime) -> String {
        isChinese ? regime.descriptionZH : regime.descriptionEN
    }

    public func divergenceTitle(_ signal: DivergenceSignal) -> String {
        isChinese ? signal.titleZH : signal.titleEN
    }

    public func divergenceDetail(_ signal: DivergenceSignal) -> String {
        isChinese ? signal.detailZH : signal.detailEN
    }

    public func sourceLabel(_ source: QuoteSource) -> String {
        switch source {
        case .yahooFinance:
            return "Yahoo v8"
        case .coinbase:
            return "Coinbase"
        case .kraken:
            return "Kraken"
        case .cached:
            return text("CACHED", zh: "本地缓存")
        case .embeddedBaseline:
            return text("BASELINE", zh: "基准快照")
        }
    }

    public func freshnessLabel(_ freshness: DataFreshness) -> String {
        switch freshness {
        case .live:
            return text("LIVE", zh: "实时")
        case .partialLive:
            return text("PARTIAL LIVE", zh: "部分实时")
        case .cached:
            return text("CACHED", zh: "缓存")
        case .baseline:
            return text("SNAPSHOT", zh: "快照")
        }
    }

    // MARK: - Tabs

    public var tabRadar: String { text("Radar", zh: "雷达") }
    public var tabStress: String { text("Stress Lab", zh: "压力测试") }
    public var tabCalendar: String { text("Calendar", zh: "日历") }
    public var tabBrief: String { text("Brief", zh: "简报") }

    // MARK: - Radar Terminal

    public var appBrandName: String { text("MacroPulse", zh: "宏观脉搏") }
    public var appBrandSubtitle: String { text("CROSS-ASSET REGIME TERMINAL", zh: "跨资产宏观状态终端") }
    public var regimeCompassTitle: String { text("MACRO REGIME COMPASS", zh: "四象限宏观状态罗盘") }
    public var confidenceLabel: String { text("CONFIDENCE", zh: "置信度") }
    public var liquidityLabel: String { text("LIQUIDITY", zh: "流动性") }
    public var growthLabel: String { text("GROWTH", zh: "增长动能") }
    public var stressLabel: String { text("STRESS", zh: "压力指数") }
    public var axisGrowthRight: String { text("GROWTH +", zh: "增长扩张 +") }
    public var axisGrowthLeft: String { text("CONTRACTION -", zh: "增长放缓 -") }
    public var axisLiquidityTop: String { text("LIQUIDITY +", zh: "流动性宽松 +") }
    public var axisLiquidityBottom: String { text("TIGHTENING -", zh: "流动性收紧 -") }
    public var divergenceSectionTitle: String { text("CROSS-ASSET DIVERGENCE ALERTS", zh: "跨资产背离预警") }
    public var livePulseGridTitle: String { text("36-BENCHMARK GLOBAL PULSE", zh: "全球 36 大核心资产脉搏") }
    public var pullToRefreshHint: String { text("Pull to sync live quotes", zh: "下拉同步实时行情") }
    public var refreshAccessibility: String { text("Refresh live market data", zh: "刷新实时行情数据") }
    public var updatedPrefix: String { text("Synced", zh: "更新于") }
    public var liveFeedsCountSuffix: String { text("live", zh: "实时源") }
    public var quadrantExpansionTag: String { text("Q1 EXPANSION", zh: "Q1 扩张") }
    public var quadrantStagflationTag: String { text("Q2 STAGFLATION", zh: "Q2 滞胀") }
    public var quadrantPanicTag: String { text("Q3 DELEVERAGING", zh: "Q3 出清") }
    public var quadrantReflationTag: String { text("Q4 REFLATION", zh: "Q4 再通胀") }
    public var thirtyDayLabel: String { text("30D", zh: "30日") }
    public var oneDayLabel: String { text("1D", zh: "单日") }

    // MARK: - Asset Detail Sheet

    public var closeButton: String { text("Done", zh: "完成") }
    public var dragChartHint: String { text("Drag across chart to inspect history", zh: "左右拖动曲线查看历史点位") }
    public var thirtyDayRangeTitle: String { text("30-DAY TRADING RANGE", zh: "30日波动区间") }
    public var low30DLabel: String { text("30D LOW", zh: "30日低点") }
    public var high30DLabel: String { text("30D HIGH", zh: "30日高点") }
    public var currentPositionLabel: String { text("POSITION", zh: "当前分位") }
    public var previousCloseLabel: String { text("PREV CLOSE", zh: "昨收") }
    public var change1DLabel: String { text("1D CHANGE", zh: "单日变动") }
    public var change30DLabel: String { text("30D MOMENTUM", zh: "30日动量") }
    public var feedSourceLabel: String { text("DATA FEED", zh: "行情来源") }
    public var macroDriverTitle: String { text("MACRO TRANSMISSION DRIVER", zh: "宏观传导机制") }
    public var correlatedPeersTitle: String { text("CORRELATED CROSS-ASSET PEERS", zh: "高度关联跨资产标的") }
    public var inspectingDateLabel: String { text("INSPECTING", zh: "历史回看") }
    public var insufficientHistoryText: String { text("Awaiting multi-session history for full 30D curve.", zh: "等待多交易日历史数据以绘制完整 30 日曲线。") }
    public var tapForDetailHint: String { text("Double tap for 30-day interactive chart and macro driver.", zh: "轻点查看 30 日交互走势图与宏观传导解读。") }

    // MARK: - Stress Lab

    public var stressLabTitle: String { text("Stress Lab", zh: "宏观压力实验室") }
    public var stressLabSubtitle: String { text("CROSS-ASSET SHOCK & SENSITIVITY SIMULATOR", zh: "跨资产冲击与相关性敏感度模拟") }
    public var resetButton: String { text("Reset", zh: "重置") }
    public var scenarioPresetsTitle: String { text("ONE-TAP MACRO SCENARIOS", zh: "一键宏观冲击情景") }
    public var shockControlsTitle: String { text("EXOGENOUS SHOCK CONTROLS", zh: "外生冲击推杆调节") }
    public var rateShockLabel: String { text("US 10Y Rate Shock", zh: "美债10年利率冲击") }
    public var oilShockLabel: String { text("WTI Crude Oil Shock", zh: "WTI 原油价格冲击") }
    public var vixShockLabel: String { text("VIX Volatility Shock", zh: "VIX 波动率冲击") }
    public var regimeTransitionTitle: String { text("PROJECTED REGIME SHIFT", zh: "模拟宏观象限迁移") }
    public var currentLabel: String { text("CURRENT", zh: "当前状态") }
    public var simulatedLabel: String { text("SIMULATED", zh: "冲击后状态") }
    public var impulseChartTitle: String { text("PROJECTED 36-ASSET IMPULSE (%)", zh: "36 大资产预期冲击幅度 (%)") }
    public var neutralImpulseHint: String { text("Move any fader or tap a scenario preset to simulate cross-asset beta transmission.", zh: "拖动上方推杆或点击情景预设，实时观测跨资产 Beta 传导冲击。") }
    public var correlationMatrixTitle: String { text("8×8 CROSS-ASSET CORRELATION MATRIX", zh: "8×8 跨资产相关性热力矩阵") }
    public var correlationTapHint: String { text("Tap cell to inspect", zh: "点击单元格查联动") }
    public var stressDisclaimerTitle: String { text("EDUCATIONAL SIMULATION MODEL", zh: "教学与研究模拟模型说明") }
    public var stressDisclaimerBody: String {
        text(
            "Shock sensitivities and correlations are empirically calibrated historical beta estimates for macro education and scenario analysis only. They are not price forecasts, trading signals, or investment advice.",
            zh: "本实验室中的冲击敏感度与相关性矩阵基于历史经验 Beta 系数校准，仅用于宏观教学与情景推演研究，不构成任何价格预测、交易信号或投资建议。"
        )
    }

    // MARK: - Macro Calendar

    public var calendarTitle: String { text("Catalyst Calendar", zh: "宏观催化日历") }
    public var calendarSubtitle: String { text("TIER-1 CENTRAL BANKS, INFLATION & SEMI EARNINGS", zh: "重磅央行议息、通胀数据与半导体财报") }
    public var nextCatalystLabel: String { text("NEXT MAJOR CATALYST", zh: "下一重磅宏观催化") }
    public var filterAll: String { text("All", zh: "全部") }
    public var filterTier1: String { text("Tier 1", zh: "一级重磅") }
    public var filterTier2: String { text("Tier 2", zh: "二级关注") }
    public var historicalVolLabel: String { text("HIST VOL", zh: "历史波动") }
    public var reminderSetLabel: String { text("Alert On", zh: "已设提醒") }
    public var reminderOffLabel: String { text("Remind", zh: "设提醒") }
    public var reminderScheduledBanner: String { text("Local alert set 30 min prior to release.", zh: "已设置公布前 30 分钟本地提醒。") }
    public var reminderRemovedBanner: String { text("Event alert removed.", zh: "已取消该事件提醒。") }
    public var reminderDeniedBanner: String { text("Notifications are disabled in iOS Settings.", zh: "系统通知权限未开启，可在系统设置中允许提醒。") }
    public var reminderPastBanner: String { text("This event window is too close or has already passed.", zh: "该事件已开始或距今不足 30 分钟，无法设定提前提醒。") }
    public var noUpcomingEventsText: String { text("No matching upcoming events in this filter.", zh: "当前筛选条件下暂无即将发生的宏观事件。") }

    // MARK: - Brief Poster & Settings

    public var briefTitle: String { text("Morning Brief", zh: "每日宏观简报") }
    public var briefSubtitle: String { text("SWISS MONOGRAPH 1080×1350 EDITION EXPORT", zh: "1080×1350 黑曜香槟机构晨报卡片") }
    public var previewPosterButton: String { text("Full Preview", zh: "全屏预览") }
    public var sharePosterButton: String { text("Share PNG", zh: "导出分享 PNG") }
    public var renderingPosterLabel: String { text("Preparing 3× PNG...", zh: "正在渲染 3× 高清图...") }
    public var posterMasthead: String { text("GLOBAL MACRO BRIEF", zh: "全球宏观晨报") }
    public var posterDisclaimer: String { text("Informational macro analytics only · Not financial advice", zh: "仅供宏观数据研究参考 · 非投资建议") }
    public var posterCoreBenchmarks: String { text("CORE CROSS-ASSET BENCHMARKS", zh: "核心跨资产基准行情") }
    public var posterKeySignals: String { text("ACTIVE DIVERGENCE SIGNALS", zh: "核心跨市场背离信号") }
    public var posterNextEvent: String { text("NEXT TIER-1 CATALYST", zh: "下一重磅宏观催化") }

    // MARK: - Settings

    public var settingsSectionTitle: String { text("TERMINAL PREFERENCES & METHODOLOGY", zh: "终端偏好与方法论说明") }
    public var languageSettingTitle: String { text("Interface Language", zh: "界面语言") }
    public var languageSettingSubtitle: String { text("Instant bilingual switch across all modules", zh: "全终端即时中英切换，无需重启应用") }
    public var telemetryStatusTitle: String { text("Live Feed Telemetry", zh: "实时行情源状态") }
    public var syncNowButton: String { text("Sync Now", zh: "立即同步") }
    public var benchmarksLabel: String { text("benchmarks", zh: "项基准") }
    public var methodologyTitle: String { text("Quantitative Methodology", zh: "量化评估方法论") }
    public var methodologyBody: String {
        text(
            "MacroPulse synthesizes 36 global benchmarks across 8 asset classes (Rates: US3M, US5Y, US10Y, US30Y, TLT, TIP; Credit: HYG, LQD; FX: DXY, USDJPY, EURUSD, USDCNY; Vol: VIX; Commodities: Gold, Silver, WTI, NatGas, Copper; Equities: SPX, NDX, SOX, RUT, HSTECH, NIKKEI, DAX, EEM, XLF; Crypto: BTC, ETH, SOL; Mega-Cap: NVDA, AAPL, MSFT, TSLA, TSM, AMZN) into three orthogonal scores: Global Liquidity (0–100), Growth Momentum (-100 to +100), and Cross-Asset Stress (0–100), enriched with 8 institutional breadth gauges.",
            zh: "宏观脉搏综合 8 大资产类别共 36 项全球基准资产（利率：US3M/US5Y/US10Y/US30Y/TLT/TIP；信用债：HYG/LQD；外汇：DXY/USDJPY/EURUSD/USDCNY；波动率：VIX；商品：黄金/白银/WTI/天然气/铜博士；权益：标普/纳指/费城半导体/罗素2000/恒生科技/日经225/德国DAX/新兴市场/美股金融；加密：BTC/ETH/SOL；龙头风向：NVDA/AAPL/MSFT/TSLA/TSM/AMZN），计算全球流动性（0-100）、增长动能（-100至+100）与跨资产压力（0-100），并融合 8 项机构级广度指标。"
        )
    }
    public var dataSourcesTitle: String { text("Market Data Sources", zh: "公开数据源架构") }
    public var dataSourcesBody: String {
        text(
            "Live quotes are retrieved directly from public Yahoo Finance v8 chart endpoints, with US-accessible Coinbase and Kraken spot fallbacks for BTC, ETH, and SOL. Last-good snapshots persist locally for instant offline startup and all 6 Home & Lock Screen Widgets.",
            zh: "实时行情直接从公开 Yahoo Finance v8 接口获取，比特币、以太坊与 SOL 均额外配置美区直连的 Coinbase 与 Kraken 现货备用源。最近有效快照自动本地持久化，保障离线零白屏启动及全 6 种桌面与锁屏小组件同步。"
        )
    }
    public var privacyTitle: String { text("Zero-Tracking Privacy", zh: "零追踪隐私承诺") }
    public var privacyBody: String {
        text(
            "MacroPulse requires no account, collects zero personal data, runs zero third-party analytics SDKs, and stores preferences and cached market snapshots strictly on your device.",
            zh: "宏观脉搏无需注册登录，不收集任何个人身份信息，不集成任何第三方统计或广告 SDK，所有偏好设置与行情缓存均仅保存在您的本地设备中。"
        )
    }
    public var disclaimerTitle: String { text("Non-Investment-Advice Disclosure", zh: "非投资建议免责声明") }
    public var disclaimerBody: String {
        text(
            "All market metrics, macro regime classifications, stress simulations, and event schedules are provided strictly for informational and educational purposes. MacroPulse does not provide brokerage services, personalized financial advice, or trade execution.",
            zh: "本应用展示的所有行情指标、宏观象限划分、压力测试模拟与事件日历均仅供信息参考与宏观研究教育用途。宏观脉搏不提供证券经纪、个性化投资顾问或交易执行服务。"
        )
    }
    public var versionLabel: String { text("Version", zh: "当前版本") }
    public var widgetsTipTitle: String { text("Home & Lock Screen Widgets", zh: "桌面与锁屏小组件") }
    public var widgetsTipBody: String {
        text(
            "Long-press your Home Screen or Lock Screen to add Small, Medium, Large, Circular, Rectangular, or Inline MacroPulse widgets with live regime compasses and curve telemetry.",
            zh: "长按主屏幕或锁屏界面即可添加小号、中号、大号桌面组件及圆形、矩形、顶部单行锁屏组件，实时掌握宏观象限与利率曲线脉搏。"
        )
    }

    // MARK: - Wave 2A (R49-R81) Horology Instrument Additions

    public var trajectoryTrailBadge: String { text("30D TRAIL", zh: "30日轨迹") }
    public var radarModeGrid: String { text("Grid", zh: "网格") }
    public var radarModeHeatmap: String { text("Heatmap", zh: "热力图") }
    public var pinnedSectionTag: String { text("PINNED", zh: "置顶自选") }
    public var pinAssetAction: String { text("Pin", zh: "置顶") }
    public var pinnedAssetAction: String { text("Pinned", zh: "已置顶") }
    public var unpinAssetAction: String { text("Unpin", zh: "取消置顶") }
    public var heatmapHint: String { text("Intensity scales with move · Tap any tile to inspect", zh: "色阶映射涨跌幅强度 · 轻点任意方块查看详情") }

    public var ema20Label: String { text("20D EMA", zh: "20日均线") }
    public var fromStartLabel: String { text("FROM START", zh: "区间涨跌") }
    public var timeframeLiveTag: String { text("LIVE SERIES", zh: "实时序列") }
    public var timeframeOfflineTag: String { text("MODEL CURVE", zh: "离线基准曲线") }
    public var loadingSeriesLabel: String { text("Syncing series...", zh: "同步历史序列...") }

    public var dxyShockLabel: String { text("US Dollar Index (DXY) Shock", zh: "美元指数 (DXY) 冲击") }
    public var savedScenariosTitle: String { text("SAVED CUSTOM SCENARIOS", zh: "自定义情景存档") }
    public var saveScenarioButton: String { text("Save Setup", zh: "保存情景") }
    public var scenarioNamePlaceholder: String { text("Name this shock setup (e.g. Tariff Spike)", zh: "命名当前冲击组合（如：强美元紧缩）") }
    public var confirmSaveButton: String { text("Save", zh: "保存") }
    public var cancelButton: String { text("Cancel", zh: "取消") }
    public var savedCountLimitNote: String { text("Up to 5 custom setups stored locally", zh: "本地最多保存 5 组自定义情景") }
    public var customScenarioDefaultPrefix: String { text("Custom Setup", zh: "自定义情景") }
    public var liveShiftNeutralLabel: String { text("BASELINE · MOVE SLIDERS TO SIMULATE", zh: "基准状态 · 拖动滑块实时推演") }

    public var mixSimulatorTitle: String { text("EDUCATIONAL MIX SENSITIVITY", zh: "教学多资产配比敏感度模拟") }
    public var mixSimulatorSubtitle: String { text("Auto-normalized to 100% · Educational research only", zh: "自动归一化至 100% · 仅供宏观教学研究") }
    public var mixEquitiesLabel: String { text("Equities / Tech", zh: "权益 / 科技") }
    public var mixCommoditiesLabel: String { text("Gold / Commodities", zh: "黄金 / 大宗商品") }
    public var mixTreasuriesLabel: String { text("Treasuries / Cash", zh: "美债 / 现金") }
    public var mixDigitalLabel: String { text("Digital Assets", zh: "数字资产") }
    public var mixEstimatedImpactLabel: String { text("SIMULATED MIX SHIFT", zh: "模拟组合变动") }
    public var mixResetButton: String { text("Default 40/20/30/10", zh: "恢复默认配比") }
    public var mixDisclaimerCaption: String {
        text(
            "Illustrative beta-weighted sensitivity using macro benchmark proxies only. Not personalized allocation or investment advice.",
            zh: "基于宏观基准 Beta 代理测算的示意性敏感度，不构成任何个性化资产配置或投资建议。"
        )
    }

    public var volImpactMeterLabel: String { text("VOLATILITY IMPACT", zh: "历史波动烈度") }
    public var whatToWatchExpand: String { text("What to Watch", zh: "焦点清单") }
    public var whatToWatchCollapse: String { text("Hide Checklist", zh: "收起清单") }
    public var prepBriefHeader: String { text("INSTITUTIONAL PREP CHECKLIST", zh: "机构交易前瞻清单") }

    public var posterThemeTitle: String { text("EDITION THEME", zh: "简报装帧主题") }
    public var widgetShowcaseTitle: String { text("LIVE WIDGET PREVIEW", zh: "桌面与锁屏小组件实时预览") }
    public var widgetShowcaseSubtitle: String { text("Preview how MacroPulse appears on your Home & Lock Screen", zh: "提前预览当前行情在主屏幕与锁屏上的实时形态") }
    public var widgetSizeSmall: String { text("Small", zh: "小号桌面") }
    public var widgetSizeMedium: String { text("Medium", zh: "中号桌面") }
    public var widgetSizeLock: String { text("Lock Screen", zh: "锁屏组件") }

    // MARK: - Wave 2B/2C Bilingual Accessibility Hints

    public var a11yCompassHint: String { text("Plots current macro growth versus global liquidity with a 30-day historical trajectory.", zh: "展示当前宏观增长动能与全球流动性坐标及近30日演化轨迹。") }
    public var a11ySliderHint: String { text("Swipe up or down to adjust shock magnitude.", zh: "上下轻扫可调节宏观冲击幅度。") }
    public var a11yCorrelationCellHint: String { text("Double tap to highlight row and column crosshair and inspect macro linkage.", zh: "轻点两下高亮行列十字定位并查看跨资产宏观传导解析。") }
    public var a11yPosterThemeHint: String { text("Double tap to switch Morning Brief export edition theme.", zh: "轻点两下切换晨报导出卡片的视觉装帧主题。") }
    public var a11yToggleChecklistHint: String { text("Double tap to expand or collapse 3-bullet institutional prep brief.", zh: "轻点两下展开或收起三条机构交易前瞻焦点清单。") }

    // MARK: - v1.01 RPI Cycle 1 (Attribution, Catalyst-to-Stress, Mix Risk & Evolution Log)

    public var factorBreakdownExpand: String { text("Factor Attribution & Flip Triggers", zh: "体制驱动拆解与切换阈值") }
    public var factorBreakdownCollapse: String { text("Hide Factor Attribution", zh: "收起驱动拆解") }
    public var attributionHeaderTitle: String { text("QUANTITATIVE FACTOR ATTRIBUTION", zh: "量化因子归因拆解") }
    public var attributionTapHint: String { text("Tap any KPI or factor row to inspect asset details", zh: "点击指标列或因子行可查看对应资产详情") }
    public var flipTriggersTitle: String { text("REGIME-FLIP TRIGGERS", zh: "象限切换临界阈值") }
    public var simulateFlipButton: String { text("Simulate", zh: "推演") }
    public var pointsUnit: String { text("pts", zh: "分") }
    public var baselineScoreTag: String { text("BASE", zh: "基准") }

    public func dimensionLabel(_ dim: RegimeScoreDimension) -> String {
        switch dim {
        case .liquidity:
            return text("Liquidity", zh: "流动性")
        case .growth:
            return text("Growth", zh: "增长动能")
        case .stress:
            return text("Stress", zh: "压力指数")
        }
    }

    public var simulateCatalystButton: String { text("Simulate", zh: "推演冲击") }
    public var simulateHeroCatalystButton: String { text("Stress-Test", zh: "一键压力推演") }
    public var categoryAllFilter: String { text("All Sectors", zh: "全类别") }

    public var activeCatalystSourceLabel: String { text("CATALYST SIMULATION", zh: "催化事件推演") }
    public var mixRiskDriverTag: String { text("RISK PROFILE", zh: "风险归因") }
    public var mixSavedLocallyTag: String { text("SAVED", zh: "已持久化") }

    public var changelogCardTitle: String { text("Evolution Log", zh: "版本更新日志") }
    public var changelogCardSubtitle: String { text("Continuous improvements & model upgrades", zh: "持续进化记录与引擎升级明细") }
    public var changelogSheetTitle: String { text("MacroPulse Evolution", zh: "宏观脉搏进化日志") }
    public var changelogSectionSubtitle: String { text("CONTINUOUS RELEASE LEDGER", zh: "持续进化版本记录") }
    public var changelogLatestBadge: String { text("LATEST", zh: "最新") }

    public var a11yAttributionToggleHint: String { text("Double tap to expand factor attribution breakdown and regime-flip triggers.", zh: "轻点两下展开量化因子归因拆解与象限切换阈值。") }
    public var a11ySimulateCatalystHint: String { text("Double tap to load this catalyst shock profile into Stress Lab.", zh: "轻点两下将该催化事件的冲击参数载入压力实验室。") }

    // MARK: - v1.02 RPI Rounds 1–9 (Dual Light/Dark, 16 Benchmarks, 30D Scrubber, KZG Desk, Crises & 6-Size Widgets)

    public var themeCycleAccessibility: String { text("Switch appearance theme between Dark Obsidian, Light Ivory, and System", zh: "在深邃黑曜、博物馆浅纸与跟随系统之间切换界面主题") }
    public var themeSettingTitle: String { text("Appearance Theme", zh: "界面视觉主题") }
    public var themeSettingSubtitle: String { text("Swiss Museum Ivory light mode & Carbon Obsidian dark mode", zh: "瑞士博物馆浅纸亮色与碳晶黑曜深色双主题") }
    public var kzgSignatureSettingTitle: String { text("KZG Macro Desk Signature", zh: "KZG 口罩哥宏观视点印记") }
    public var kzgSignatureSettingSubtitle: String { text("Show KZG editorial desk lens on Radar and Monograph Seal on Brief", zh: "在雷达页展示宏观 desk 研判视点，并在晨报卡片钤印 KZG 徽章") }
    public var kzgLensHeader: String { text("KZG MACRO DESK LENS", zh: "口罩哥宏观视点") }
    public var kzgMonographFooter: String { text("KZG MACRO DESK · MACROPULSE", zh: "口罩哥宏观实验室 · 宏观脉搏") }

    public var trajectoryScrubberHint: String { text("Tap any checkpoint to replay historical regime scores", zh: "轻点任意时间节点回溯历史宏观象限与三项评分") }
    public var trajectoryResetToday: String { text("Live Today", zh: "返回今日实时") }
    public var macroBreadthTitle: String { text("CROSS-MARKET BREADTH & CURVE DEPTH", zh: "跨市场广度与利率曲线深度") }
    public var assetCategoryAll: String { text("All (36)", zh: "全部 36 项") }
    public var volatilityBandLabel: String { text("±1σ Band", zh: "±1σ 通道") }
    public var regimePlaybookTitle: String { text("4-QUADRANT REGIME PLAYBOOK", zh: "四象限宏观情景表现手册") }
    public var stressTestAssetDriverButton: String { text("Stress-Test Primary Macro Driver", zh: "一键压力测试主导宏观驱动") }
    public var spotVsEmaLabel: String { text("SPOT VS 20D EMA", zh: "现价偏离 20日均线") }
    public var rangePercentileLabel: String { text("RANGE PERCENTILE", zh: "区间所处分位") }

    public var historicalCrisesTitle: String { text("HISTORICAL CRISIS REPLAY", zh: "历史极端危机情景回放") }
    public var recentReleasesTitle: String { text("RECENT RELEASES (72H)", zh: "近72小时已公布催化") }
    public var recentReleasesEmpty: String { text("No major macro releases elapsed in the last 72 hours.", zh: "过去 72 小时内暂无已公布的重磅宏观数据。") }
    public var recentReleasesBadge: String { text("RELEASED", zh: "已公布") }

    public var widgetSizeLarge: String { text("Large", zh: "大号桌面") }
    public var widgetSizeLockCircular: String { text("Circular", zh: "锁屏圆形") }
    public var widgetSizeLockRect: String { text("Lock Rect", zh: "锁屏矩形") }
    public var widgetSizeLockInline: String { text("Inline", zh: "锁屏单行") }
    public var posterKzgStampToggle: String { text("KZG Seal", zh: "KZG 印记") }

    public var a11yThemeSwitchHint: String { text("Double tap to select this visual theme.", zh: "轻点两下切换至该视觉主题。") }
    public var a11yKzgSignatureHint: String { text("Toggle KZG Macro Desk commentary and Monograph Seal watermark.", zh: "开关口罩哥宏观视点点评与晨报专属徽章印记。") }
    public var a11yRecentReleasesHint: String { text("Double tap to expand or collapse recently released macro catalysts from the past 72 hours.", zh: "轻点两下展开或收起近 72 小时已公布的宏观催化列表。") }

    // MARK: - v1.03

    public var briefPagePulseTitle: String { text("Page 1 · Pulse", zh: "第1页 · 宏观总览") }
    public var briefPageScorecardTitle: String { text("Page 2 · Scorecard", zh: "第2页 · 归因与预警") }
    public var briefPageYieldMoversTitle: String { text("Yield & Movers", zh: "曲线与异动") }
    public var briefScorecardHeader: String { text("REGIME ATTRIBUTION & RISK SCORECARD", zh: "象限归因与风控记分卡") }
    public var briefFlipTriggersHeader: String { text("CLOSEST REGIME-FLIP TRIGGERS", zh: "临界象限反转条件") }
    public var briefAlertsSummaryHeader: String { text("MACRO THRESHOLD WATCH", zh: "宏观阈值实时盯盘") }
    public var briefNoActiveAlertsText: String { text("All threshold watch rules within normal bands", zh: "当前全部宏观监控阈值均处于常态区间") }

    public var stressModeSingle: String { text("Single Shock", zh: "单情景推演") }
    public var stressModeCompare: String { text("Compare A vs B", zh: "双情景对比 A/B") }
    public var compareHeaderTitle: String { text("DUAL-SCENARIO DIVERGENCE MATRIX", zh: "双情景跨资产分化对比") }
    public var compareScenarioALabel: String { text("SCENARIO A", zh: "情景 A") }
    public var compareScenarioBLabel: String { text("SCENARIO B", zh: "情景 B") }
    public var comparePinLiveToA: String { text("Use Live Faders as A", zh: "当前推杆设为 A") }
    public var comparePortfolioSpread: String { text("PORTFOLIO SPREAD (B − A)", zh: "组合差值 (B − A)") }
    public var compareAsymmetricHedge: String { text("ASYMMETRIC HEDGE", zh: "非对称对冲标的") }
    public var compareDivergenceChartTitle: String { text("36-ASSET DUAL-SCENARIO DIVERGENCE", zh: "36 大资产双情景冲击分化") }
    public var compareDivergenceSubtitle: String { text("Sorted by largest absolute spread |B − A|", zh: "按绝对差值 |B − A| 由大到小排序") }

    public var alertsTitle: String { text("Macro Watch Alerts", zh: "宏观阈值预警") }
    public var alertsSubtitle: String { text("INSTITUTIONAL THRESHOLD & REGIME SENTINEL", zh: "机构级核心指标阈值与象限盯盘") }
    public var alertsActiveBannerPrefix: String { text("WATCH TRIGGERED", zh: "阈值触发") }
    public var alertsTriggeredBadge: String { text("TRIGGERED", zh: "已触发") }
    public var alertsArmedBadge: String { text("ARMED", zh: "监控中") }
    public var alertsPausedBadge: String { text("PAUSED", zh: "已暂停") }
    public var alertsAddRuleButton: String { text("Add Watch Rule", zh: "新增监控规则") }
    public var alertsSaveRuleButton: String { text("Save Rule", zh: "保存规则") }
    public var alertsResetDefaults: String { text("Reset Institutional Defaults", zh: "恢复机构默认阈值") }
    public var alertsMetricLabel: String { text("METRIC", zh: "监控指标") }
    public var alertsConditionLabel: String { text("CONDITION", zh: "触发条件") }
    public var alertsThresholdLabel: String { text("THRESHOLD", zh: "目标阈值") }
    public var alertsCurrentValueLabel: String { text("LIVE READING", zh: "当前读数") }
    public var alertsEmptyTitle: String { text("No watch rules configured. Add a threshold rule or restore institutional defaults.", zh: "尚未配置任何宏观监控规则，可新增规则或恢复机构默认阈值。") }
    public var alertsManageButton: String { text("Manage", zh: "管理") }
    public var alertsOptionalTitleLabel: String { text("LABEL (OPTIONAL)", zh: "自定义备注（可选）") }
    public var alertsOptionalTitlePlaceholder: String { text("e.g. 10Y Restrictive Ceiling", zh: "例如：10年美债紧缩警戒线") }
    public var alertsInspectAssetLabel: String { text("Inspect", zh: "查看") }
    public var a11yAlertsButtonLabel: String { text("Macro threshold watch alerts", zh: "宏观阈值预警监控") }

    // MARK: - v1.04

    public var quadrantEncyclopediaTitle: String { text("QUADRANT ENCYCLOPEDIA", zh: "四象限宏观百科") }
    public var quadrantFavoredAssets: String { text("HISTORICALLY FAVORED", zh: "历史占优资产") }
    public var quadrantVulnerableAssets: String { text("HISTORICALLY VULNERABLE", zh: "历史承压资产") }
    public var quadrantWatchTriggers: String { text("KEY WATCH TRIGGERS", zh: "核心观察触发条件") }
    public var quadrantHistoricalShare: String { text("HISTORICAL SHARE", zh: "历史出现占比") }
    public var quadrantMechanismTitle: String { text("MACRO TRANSMISSION MECHANISM", zh: "宏观传导机理") }
    public var quadrantTapAssetHint: String { text("Tap any asset pill to inspect live telemetry", zh: "轻点任意标的直达实时深度详情") }

    public var detailStatExtremesTitle: String { text("STATISTICAL EXTREMES & VOLATILITY", zh: "统计极值与波动结构") }
    public var detailRsiLabel: String { text("RSI (14)", zh: "RSI (14)") }
    public var detailZScoreLabel: String { text("30D Z-SCORE", zh: "30日 Z-分位") }
    public var detailAnnVolLabel: String { text("ANN. VOL", zh: "年化波动率") }
    public var detailRsiOverbought: String { text("Overbought", zh: "超买区") }
    public var detailRsiOversold: String { text("Oversold", zh: "超卖区") }
    public var detailRsiNeutral: String { text("Balanced", zh: "中性区") }
    public var detailPeerWebTitle: String { text("PEER CORRELATION WEB", zh: "跨资产联动图谱") }
    public var detailPeerWebHint: String { text("Tap any peer to explore recursively", zh: "轻点任意标的深入关联探索") }
    public var detailMacroSensitivityTitle: String { text("MACRO FACTOR SENSITIVITY", zh: "核心宏观因子敏感度") }
    public var detailMacroSensitivityHint: String { text("Tap any factor row to load shock into Stress Lab", zh: "轻点任意因子行即刻载入压力实验室") }
    public var detailBackToPrevAsset: String { text("Back to", zh: "返回") }

    public var stressProVariablesToggle: String { text("Pro Variables (+2: Credit & Yen Carry)", zh: "进阶变量 (+2: 信用利差与日元套息)") }
    public var stressCreditSpreadLabel: String { text("HY Credit Spread Shock", zh: "高收益信用利差冲击") }
    public var stressFxCarryLabel: String { text("USD/JPY Carry Unwind Shock", zh: "日元套息平仓冲击") }
    public var analogRadarTitle: String { text("HISTORICAL ANALOG RADAR", zh: "历史情景雷达匹配") }
    public var analogMatchBadge: String { text("MATCH", zh: "匹配度") }
    public var analogApplyButton: String { text("Load Analog", zh: "载入历史情景") }
    public var transmissionChainTitle: String { text("3-HOP CAUSAL TRANSMISSION", zh: "三阶宏观传导链路") }
    public var transmissionTapNodeHint: String { text("Tap any node to inspect mechanism & linked assets", zh: "轻点任意节点展开传导机理与关联标的") }
    public var tiltSolutionsTitle: String { text("EDUCATIONAL MIX TILT SOLUTIONS", zh: "教学组合倾斜参考方案") }
    public var tiltApplyMixButton: String { text("Apply Mix", zh: "应用配比") }
    public var calendarRecentWindow7D: String { text("RECENT RELEASES (7D)", zh: "近 7 日已公布催化") }

    public var ipadQuickInspectorTitle: String { text("QUICK BENCHMARK INSPECTOR", zh: "双栏快速检视台") }
    public var ipadOpenFullDetail: String { text("Open Full Detail", zh: "展开完整详情") }
    public var alertsDerivedGaugesSection: String { text("DERIVED MACRO GAUGES", zh: "衍生宏观指标") }

    // MARK: - v1.05

    public var riskBudgetTitle: String { text("DRAWDOWN RISK BUDGET", zh: "回撤风险预算门禁") }
    public var riskBudgetWithinBadge: String { text("WITHIN BUDGET", zh: "预算内安全") }
    public var riskBudgetBreachedBadge: String { text("BUDGET BREACH", zh: "超出回撤预算") }
    public var riskBudgetAutoFitButton: String { text("Auto-Fit Mix to Budget", zh: "一键调仓至预算内") }
    public var riskBudgetLimitLabel: String { text("MAX TOLERATED DRAWDOWN", zh: "最大可承受回撤") }
    public var briefExportPdfButton: String { text("Export 3-Page PDF", zh: "导出三页 PDF 研报") }
    public var briefPdfSubject: String { text("MacroPulse Executive Monograph", zh: "宏观脉搏三页机构研报") }
    public var currencySettingTitle: String { text("Valuation Currency Overlay", zh: "商品与加密计价币种") }
    public var currencySettingSubtitle: String {
        text(
            "Live USD / CNY (¥/g Gold) / JPY / EUR conversion via live FX feeds",
            zh: "基于实时汇率一键换算美元、人民币（含黄金 ¥/克）、日元与欧元"
        )
    }

    public var watchlistDeskHeader: String { text("INSTITUTIONAL DESK", zh: "机构投研桌面") }
    public var watchlistPinnedEmptyHint: String {
        text(
            "Tap the star on any benchmark to pin it to your focus desk.",
            zh: "轻点任意资产卡片右上角星标即可加入置顶自选桌面。"
        )
    }
    public var regimeLedgerButtonLabel: String { text("Tape", zh: "实盘账本") }
    public var regimeLedgerSheetTitle: String { text("Regime History Tape", zh: "宏观实盘账本") }
    public var regimeLedgerSubtitle: String {
        text(
            "LOCAL SESSION-BY-SESSION REGIME ARCHIVE",
            zh: "本地按日自动归档的宏观状态与核心基准账本"
        )
    }
    public var regimeLedgerSessionDeltaTitle: String { text("SESSION-OVER-SESSION DELTA", zh: "较上一交易日状态变化") }
    public var regimeLedgerEntriesTitle: String { text("RECORDED SESSION LEDGER", zh: "历史实盘状态记录") }
    public var currencyOverlayLabel: String { text("VALUATION CURRENCY", zh: "多币种计价换算") }
    public var currencyGoldGramTag: String { text("RMB / GRAM", zh: "人民币克价") }

    public var regimeLedgerShiftBadge: String { text("REGIME SHIFT", zh: "象限切换") }
    public var regimeLedgerSteadyBadge: String { text("REGIME STEADY", zh: "象限延续") }
    public var regimeLedgerInitialSessionHint: String {
        text(
            "First session logged. Refresh on future trading days to track ΔL / ΔG / ΔS shifts.",
            zh: "已归档首个实盘快照。后续交易日刷新行情即可自动追踪流动性/增长/压力变化。"
        )
    }
    public var regimeLedgerEntriesCountSuffix: String { text("sessions", zh: "个交易日") }
    public var a11yRegimeLedgerHint: String {
        text(
            "Double tap to inspect the chronological Regime History Tape and session-over-session deltas.",
            zh: "轻点两下查看按日归档的宏观实盘账本及跨日评分变化。"
        )
    }
}






