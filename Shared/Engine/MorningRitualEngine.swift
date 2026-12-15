import Foundation

public struct RitualSlide: Identifiable, Hashable, Sendable {
    public let id: String
    public let index: Int
    public let eyebrowEN: String
    public let eyebrowZH: String
    public let headlineEN: String
    public let headlineZH: String
    public let metricValue: String
    public let metricCaptionEN: String
    public let metricCaptionZH: String
    public let bodyEN: String
    public let bodyZH: String
    public let accentTag: String
    public let highlights: [String]

    public init(
        id: String,
        index: Int,
        eyebrowEN: String,
        eyebrowZH: String,
        headlineEN: String,
        headlineZH: String,
        metricValue: String,
        metricCaptionEN: String,
        metricCaptionZH: String,
        bodyEN: String,
        bodyZH: String,
        accentTag: String,
        highlights: [String]
    ) {
        self.id = id
        self.index = index
        self.eyebrowEN = eyebrowEN
        self.eyebrowZH = eyebrowZH
        self.headlineEN = headlineEN
        self.headlineZH = headlineZH
        self.metricValue = metricValue
        self.metricCaptionEN = metricCaptionEN
        self.metricCaptionZH = metricCaptionZH
        self.bodyEN = bodyEN
        self.bodyZH = bodyZH
        self.accentTag = accentTag
        self.highlights = highlights
    }

    public func eyebrow(isChinese: Bool) -> String {
        isChinese ? eyebrowZH : eyebrowEN
    }

    public func headline(isChinese: Bool) -> String {
        isChinese ? headlineZH : headlineEN
    }

    public func metricCaption(isChinese: Bool) -> String {
        isChinese ? metricCaptionZH : metricCaptionEN
    }

    public func body(isChinese: Bool) -> String {
        isChinese ? bodyZH : bodyEN
    }
}

/// Pure, Foundation-only builder for the 5-card 60-second Morning Ritual macro briefing deck.
/// Strictly educational and informational market telemetry synthesis.
public enum MorningRitualEngine: Sendable {
    public static let slideCount = 5

    public static func buildDeck(
        snapshot: MarketSnapshot,
        assessment: RegimeAssessment,
        nextEventTitleEN: String?,
        nextEventTitleZH: String?,
        nextEventCountdown: String?,
        streak: Int,
        isChinese: Bool
    ) -> [RitualSlide] {
        let slide0 = buildRegimeSlide(assessment: assessment, isChinese: isChinese)
        let slide1 = buildRatesSlide(snapshot: snapshot, isChinese: isChinese)
        let slide2 = buildMoversSlide(snapshot: snapshot, isChinese: isChinese)
        let slide3 = buildSignalSlide(snapshot: snapshot, assessment: assessment, isChinese: isChinese)
        let slide4 = buildCatalystSlide(
            assessment: assessment,
            nextEventTitleEN: nextEventTitleEN,
            nextEventTitleZH: nextEventTitleZH,
            nextEventCountdown: nextEventCountdown,
            streak: streak,
            isChinese: isChinese
        )
        return [slide0, slide1, slide2, slide3, slide4]
    }

    // MARK: - Slide Builders

    private static func buildRegimeSlide(
        assessment: RegimeAssessment,
        isChinese: Bool
    ) -> RitualSlide {
        let confidenceInt = clampedInt(assessment.confidence, min: 0, max: 100)
        let liqInt = clampedInt(assessment.liquidityScore, min: 0, max: 100)
        let groInt = clampedInt(assessment.growthScore, min: -100, max: 100)
        let strInt = clampedInt(assessment.stressScore, min: 0, max: 100)
        let groText = groInt > 0 ? "+\(groInt)" : "\(groInt)"

        let lensEN = assessment.kzgLensEN.trimmingCharacters(in: .whitespacesAndNewlines)
        let lensZH = assessment.kzgLensZH.trimmingCharacters(in: .whitespacesAndNewlines)
        let bodyEN = polishRegimeLensEN(lensEN.isEmpty ? assessment.regime.descriptionEN : lensEN)
        let bodyZH = polishRegimeLensZH(lensZH.isEmpty ? assessment.regime.descriptionZH : lensZH)

        let accent: String
        switch assessment.regime {
        case .expansion:
            accent = "emerald"
        case .reflation:
            accent = "champagne"
        case .stagflation:
            accent = "cyan"
        case .panicFlush:
            accent = "crimson"
        }

        let highlights: [String]
        if isChinese {
            highlights = [
                "流动性 \(liqInt)/100",
                "增长动能 \(groText)",
                "压力指数 \(strInt)/100"
            ]
        } else {
            highlights = [
                "LIQ \(liqInt)/100",
                "GRO \(groText)",
                "STRESS \(strInt)/100"
            ]
        }

        return RitualSlide(
            id: "ritual_slide_regime",
            index: 0,
            eyebrowEN: "01 · REGIME PULSE",
            eyebrowZH: "01 · 象限脉搏",
            headlineEN: assessment.regime.titleEN,
            headlineZH: assessment.regime.titleZH,
            metricValue: "\(confidenceInt)%",
            metricCaptionEN: "\(assessment.regime.code) · CONFIDENCE",
            metricCaptionZH: "\(assessment.regime.shortTagZH) · 模型置信度",
            bodyEN: bodyEN,
            bodyZH: bodyZH,
            accentTag: accent,
            highlights: highlights
        )
    }

    private static func buildRatesSlide(
        snapshot: MarketSnapshot,
        isChinese: Bool
    ) -> RitualSlide {
        let us10yQuote = snapshot.quote(for: .us10y)
        let us3mQuote = snapshot.quote(for: .us3m)
        let dxyQuote = snapshot.quote(for: .dxy)
        let vixQuote = snapshot.quote(for: .vix)

        let us10y = finiteOrFallback(us10yQuote?.price, fallback: MacroAssetID.us10y.fallbackPrice)
        let us3m = finiteOrFallback(us3mQuote?.price, fallback: MacroAssetID.us3m.fallbackPrice)
        let dxy = finiteOrFallback(dxyQuote?.price, fallback: MacroAssetID.dxy.fallbackPrice)
        let vix = finiteOrFallback(vixQuote?.price, fallback: MacroAssetID.vix.fallbackPrice)

        let us10yDelta = us10yQuote.map { MacroFormatting.primaryDelta(for: $0) } ?? "0.0 bps"
        let dxyDelta = dxyQuote.map { MacroFormatting.signedPercent($0.change1DPercent, decimals: 2) } ?? "0.00%"
        let spreadBps = (us10y - us3m) * 100.0
        let normalizedSpreadBps = abs(spreadBps) < 0.5 ? 0.0 : spreadBps
        let spreadText = normalizeWhitespaceAndBpsEN(MacroFormatting.signedBps(normalizedSpreadBps, decimals: 0))
        let us10yText = MacroFormatting.price(us10y, asset: .us10y)
        let dxyText = MacroFormatting.price(dxy, asset: .dxy)
        let vixText = MacroFormatting.price(vix, asset: .vix)

        let headlineEN: String
        let headlineZH: String
        if spreadBps < 0.0 {
            headlineEN = "Inverted Curve & Tight Anchor"
            headlineZH = "收益率曲线倒挂与利率锚"
        } else if spreadBps <= 25.0 {
            headlineEN = "Flat Curve & Dollar Watch"
            headlineZH = "曲线走平与美元流动性"
        } else if us10y >= 4.75 {
            headlineEN = "Elevated Long Yields"
            headlineZH = "长端利率维持高位"
        } else {
            headlineEN = "Orderly Curve & Calm Funding"
            headlineZH = "曲线正向与温和融资"
        }

        let bodyEN = "US 10Y sits at \(us10yText) (\(us10yDelta)), leaving the 10Y-3M slope at \(spreadText). DXY holds near \(dxyText) (\(dxyDelta)) with VIX at \(vixText) framing cross-asset discount rates."
        let bodyZH = "10 年美债收益率报 \(us10yText)（\(us10yDelta)），10Y-3M 利差为 \(spreadText)。美元指数位于 \(dxyText)（\(dxyDelta)），VIX 报 \(vixText)，共同锚定全球贴现率与风险预算。"

        let accent: String
        if spreadBps < 0.0 || vix >= 25.0 {
            accent = "crimson"
        } else if us10y >= 4.75 || vix >= 20.0 {
            accent = "champagne"
        } else {
            accent = "emerald"
        }

        let highlights: [String]
        if isChinese {
            highlights = [
                "10Y-3M \(spreadText)",
                "美元 \(dxyText)",
                "VIX \(vixText)"
            ]
        } else {
            highlights = [
                "10Y-3M \(spreadText)",
                "DXY \(dxyText)",
                "VIX \(vixText)"
            ]
        }

        return RitualSlide(
            id: "ritual_slide_rates_usd",
            index: 1,
            eyebrowEN: "02 · RATES & LIQUIDITY",
            eyebrowZH: "02 · 利率与美元锚",
            headlineEN: headlineEN,
            headlineZH: headlineZH,
            metricValue: us10yText,
            metricCaptionEN: "US 10Y YIELD · \(us10yDelta)",
            metricCaptionZH: "10 年美债 · \(us10yDelta)",
            bodyEN: bodyEN,
            bodyZH: bodyZH,
            accentTag: accent,
            highlights: highlights
        )
    }

    private static func buildMoversSlide(
        snapshot: MarketSnapshot,
        isChinese: Bool
    ) -> RitualSlide {
        let validQuotes = snapshot.quotes.filter { $0.change1DPercent.isFinite && $0.price.isFinite }
        let nonYieldQuotes = validQuotes.filter { $0.asset.unit != .percent }
        let candidates = nonYieldQuotes.isEmpty ? validQuotes : nonYieldQuotes

        let advancing = candidates.filter { $0.change1DPercent > 0.0001 }.count
        let declining = candidates.filter { $0.change1DPercent < -0.0001 }.count
        let total = candidates.count

        let leader = candidates.max { lhs, rhs in
            if lhs.change1DPercent != rhs.change1DPercent {
                return lhs.change1DPercent < rhs.change1DPercent
            }
            return lhs.asset.shortTicker > rhs.asset.shortTicker
        }
        let laggard = candidates.min { lhs, rhs in
            if lhs.change1DPercent != rhs.change1DPercent {
                return lhs.change1DPercent < rhs.change1DPercent
            }
            return lhs.asset.shortTicker < rhs.asset.shortTicker
        }

        guard let leader, let laggard else {
            return RitualSlide(
                id: "ritual_slide_movers",
                index: 2,
                eyebrowEN: "03 · SESSION MOVERS",
                eyebrowZH: "03 · 跨资产异动",
                headlineEN: "Awaiting Session Tape",
                headlineZH: "等待盘面行情同步",
                metricValue: "0.00%",
                metricCaptionEN: "CROSS-ASSET BREADTH",
                metricCaptionZH: "跨资产涨跌广度",
                bodyEN: "No benchmark deltas are loaded yet. Pull to refresh from the Radar view to sync the latest global session prints across all tracked asset classes.",
                bodyZH: "当前暂无可统计的日内涨跌样本。可在总览页下拉刷新，同步全球各资产类别的最新盘面报价。",
                accentTag: "cyan",
                highlights: isChinese ? ["等待同步"] : ["Awaiting sync"]
            )
        }

        let leaderPct = MacroFormatting.signedPercent(leader.change1DPercent, decimals: 2)
        let laggardPct = MacroFormatting.signedPercent(laggard.change1DPercent, decimals: 2)
        let leaderTicker = leader.asset.shortTicker
        let laggardTicker = laggard.asset.shortTicker

        let absLeader = abs(leader.change1DPercent)
        let absLaggard = abs(laggard.change1DPercent)
        let accent: String
        if absLeader < 0.05 && absLaggard < 0.05 {
            accent = "cyan"
        } else if leader.change1DPercent >= absLaggard {
            accent = "emerald"
        } else {
            accent = "crimson"
        }

        let breadthTextEN = "\(advancing) Up · \(declining) Down"
        let breadthTextZH = "\(advancing) 涨 · \(declining) 跌"

        let headlineEN: String
        let headlineZH: String
        if leader.asset == laggard.asset {
            headlineEN = "\(leaderTicker) Sets the Pace"
            headlineZH = "\(leaderTicker) 领衔当前样本"
        } else if leader.change1DPercent < 0.0 {
            headlineEN = "\(leaderTicker) Holds Best · \(laggardTicker) Lags"
            headlineZH = "\(leaderTicker) 抗跌 · \(laggardTicker) 承压"
        } else {
            headlineEN = "\(leaderTicker) Leads · \(laggardTicker) Lags"
            headlineZH = "\(leaderTicker) 领涨 · \(laggardTicker) 承压"
        }

        let bodyEN: String
        let bodyZH: String
        if leader.asset == laggard.asset {
            let unitEN = total == 1 ? "benchmark" : "benchmarks"
            bodyEN = "Across \(total) price \(unitEN), \(leader.asset.compactNameEN) moved \(leaderPct). Session breadth stands at \(advancing) advancing versus \(declining) declining."
            bodyZH = "当前样本包含 \(total) 项价格基准，\(leader.asset.compactNameZH) 日内变动 \(leaderPct)。盘面广度为 \(advancing) 项上涨、\(declining) 项回落。"
        } else {
            bodyEN = "Across \(total) price benchmarks, \(leader.asset.compactNameEN) moved \(leaderPct) while \(laggard.asset.compactNameEN) moved \(laggardPct). Session breadth stands at \(advancing) advancing versus \(declining) declining."
            bodyZH = "在 \(total) 项价格基准中，\(leader.asset.compactNameZH) 日内变动 \(leaderPct)，\(laggard.asset.compactNameZH) 变动 \(laggardPct)。当前盘面广度为 \(advancing) 项上涨、\(declining) 项回落。"
        }

        let highlights: [String]
        if isChinese {
            highlights = [
                "\(leaderTicker) \(leaderPct)",
                "\(laggardTicker) \(laggardPct)",
                breadthTextZH
            ]
        } else {
            highlights = [
                "\(leaderTicker) \(leaderPct)",
                "\(laggardTicker) \(laggardPct)",
                breadthTextEN
            ]
        }

        return RitualSlide(
            id: "ritual_slide_movers",
            index: 2,
            eyebrowEN: "03 · SESSION MOVERS",
            eyebrowZH: "03 · 跨资产异动",
            headlineEN: headlineEN,
            headlineZH: headlineZH,
            metricValue: leaderPct,
            metricCaptionEN: "\(leaderTicker) · TOP 1D MOVE",
            metricCaptionZH: "\(leaderTicker) · 日内最强变动",
            bodyEN: bodyEN,
            bodyZH: bodyZH,
            accentTag: accent,
            highlights: highlights
        )
    }

    private static func buildSignalSlide(
        snapshot: MarketSnapshot,
        assessment: RegimeAssessment,
        isChinese: Bool
    ) -> RitualSlide {
        if let topSignal = assessment.divergences.max(by: { $0.severity < $1.severity }) {
            let severityEN: String
            let severityZH: String
            let accent: String
            switch topSignal.severity {
            case .elevated:
                severityEN = "ELEVATED"
                severityZH = "高压警戒"
                accent = "crimson"
            case .watch:
                severityEN = "WATCH"
                severityZH = "重点观察"
                accent = "champagne"
            case .constructive:
                severityEN = "CONSTRUCTIVE"
                severityZH = "积极共振"
                accent = "emerald"
            }

            let primaryTag = assetDeltaChip(asset: topSignal.primaryAsset, snapshot: snapshot)
            let secondaryTag = assetDeltaChip(asset: topSignal.secondaryAsset, snapshot: snapshot)

            return RitualSlide(
                id: "ritual_slide_signal",
                index: 3,
                eyebrowEN: "04 · KEY SIGNAL",
                eyebrowZH: "04 · 核心背离信号",
                headlineEN: topSignal.titleEN,
                headlineZH: topSignal.titleZH,
                metricValue: topSignal.metricTag.isEmpty ? severityEN : topSignal.metricTag,
                metricCaptionEN: "\(topSignal.primaryAsset.shortTicker) VS \(topSignal.secondaryAsset.shortTicker) · \(severityEN)",
                metricCaptionZH: "\(topSignal.primaryAsset.shortTicker) 对 \(topSignal.secondaryAsset.shortTicker) · \(severityZH)",
                bodyEN: normalizeWhitespaceAndBpsEN(topSignal.detailEN),
                bodyZH: normalizeWhitespaceAndBpsZH(topSignal.detailZH),
                accentTag: accent,
                highlights: [topSignal.code, primaryTag, secondaryTag]
            )
        }

        if let gauge = assessment.breadthMetrics.first(where: { $0.isElevatedStress })
            ?? assessment.breadthMetrics.first {
            let accent = gauge.isElevatedStress ? "crimson" : (gauge.isConstructive ? "emerald" : "cyan")
            let linkedChip = assetDeltaChip(asset: gauge.linkedAsset, snapshot: snapshot)
            return RitualSlide(
                id: "ritual_slide_signal",
                index: 3,
                eyebrowEN: "04 · KEY GAUGE",
                eyebrowZH: "04 · 核心广度指标",
                headlineEN: gauge.titleEN,
                headlineZH: gauge.titleZH,
                metricValue: gauge.valueText,
                metricCaptionEN: "\(gauge.code) · \(gauge.statusEN.uppercased())",
                metricCaptionZH: "\(gauge.code) · \(gauge.statusZH)",
                bodyEN: "No acute cross-asset divergence is active. Monitoring \(gauge.titleEN) (\(gauge.valueText)) keeps focus on structural confirmation around \(gauge.linkedAsset.compactNameEN).",
                bodyZH: "当前暂无显著跨资产背离。持续追踪 \(gauge.titleZH)（\(gauge.valueText)）有助于观察 \(gauge.linkedAsset.compactNameZH) 周边结构的确认信号。",
                accentTag: accent,
                highlights: [
                    gauge.code,
                    isChinese ? gauge.statusZH : gauge.statusEN,
                    linkedChip
                ]
            )
        }

        let vix = finiteOrFallback(snapshot.quote(for: .vix)?.price, fallback: MacroAssetID.vix.fallbackPrice)
        let vixText = MacroFormatting.price(vix, asset: .vix)
        return RitualSlide(
            id: "ritual_slide_signal",
            index: 3,
            eyebrowEN: "04 · KEY SIGNAL",
            eyebrowZH: "04 · 核心背离信号",
            headlineEN: "Cross-Asset Alignment",
            headlineZH: "跨资产信号一致",
            metricValue: vixText,
            metricCaptionEN: "VIX · IMPLIED VOLATILITY",
            metricCaptionZH: "VIX · 隐含波动率",
            bodyEN: "Major rates, credit, currency, and equity benchmarks are moving in broad alignment with the active regime. Watch implied volatility and credit spreads for the next inflection.",
            bodyZH: "主要利率、信用、外汇与权益基准与当前宏观象限大体同频。可继续关注隐含波动率与信用利差是否出现新的拐点。",
            accentTag: "cyan",
            highlights: isChinese ? ["VIX \(vixText)", "结构一致"] : ["VIX \(vixText)", "Aligned Tape"]
        )
    }

    private static func buildCatalystSlide(
        assessment: RegimeAssessment,
        nextEventTitleEN: String?,
        nextEventTitleZH: String?,
        nextEventCountdown: String?,
        streak: Int,
        isChinese: Bool
    ) -> RitualSlide {
        let safeStreak = max(0, streak)
        let trimmedEN = (nextEventTitleEN ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedZH = (nextEventTitleZH ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedCountdown = (nextEventCountdown ?? "").trimmingCharacters(in: .whitespacesAndNewlines)

        let titleEN = trimmedEN.isEmpty ? "Quiet Macro Window" : trimmedEN
        let titleZH = trimmedZH.isEmpty ? "静默观察窗口" : trimmedZH
        let hasEvent = !trimmedEN.isEmpty || !trimmedZH.isEmpty
        let metricValue: String
        if !trimmedCountdown.isEmpty {
            metricValue = trimmedCountdown
        } else if safeStreak > 0 {
            metricValue = "\(safeStreak)D"
        } else {
            metricValue = "READY"
        }

        let captionEN: String
        let captionZH: String
        if safeStreak > 0 {
            captionEN = "NEXT CATALYST · \(safeStreak)-DAY STREAK"
            captionZH = "下一催化 · 已连续 \(safeStreak) 天"
        } else {
            captionEN = "NEXT CATALYST · START YOUR CADENCE"
            captionZH = "下一催化 · 开启晨读节律"
        }

        let bodyEN: String
        let bodyZH: String
        if hasEvent {
            bodyEN = "Next on the verified macro docket: \(titleEN). Inside \(assessment.regime.titleEN), log today's briefing check-in for +25 XP and optionally record an educational directional thesis in Macro Arcade."
            bodyZH = "下一项重点宏观日程为 \(titleZH)。在当前「\(assessment.regime.titleZH)」象限下，完成今日晨间打卡可获 +25 XP，并可前往宏观竞技场记录一条学习型方向预判。"
        } else {
            bodyEN = "No scheduled tier-one macro release is queued right now. Inside \(assessment.regime.titleEN), complete today's check-in for +25 XP to keep your study streak active and review Macro Arcade."
            bodyZH = "当前暂无即将公布的一线宏观日程。在「\(assessment.regime.titleZH)」象限下，完成今日打卡可获 +25 XP 以延续学习节律，也可前往宏观竞技场复习历史周期。"
        }

        let highlights: [String]
        if isChinese {
            highlights = [
                assessment.regime.shortTagZH,
                "连续 \(safeStreak) 天",
                "打卡 +\(MacroArcadeEngine.ritualCheckInXP) XP"
            ]
        } else {
            highlights = [
                assessment.regime.shortTagEN,
                "\(safeStreak)D Streak",
                "+\(MacroArcadeEngine.ritualCheckInXP) XP"
            ]
        }

        return RitualSlide(
            id: "ritual_slide_catalyst",
            index: 4,
            eyebrowEN: "05 · CATALYST & RITUAL",
            eyebrowZH: "05 · 下一催化与打卡",
            headlineEN: titleEN,
            headlineZH: titleZH,
            metricValue: metricValue,
            metricCaptionEN: captionEN,
            metricCaptionZH: captionZH,
            bodyEN: bodyEN,
            bodyZH: bodyZH,
            accentTag: "champagne",
            highlights: highlights
        )
    }

    // MARK: - Private Helpers

    private static func finiteOrFallback(_ value: Double?, fallback: Double) -> Double {
        guard let value, value.isFinite else { return fallback }
        return value
    }

    private static func clampedInt(_ value: Double, min lower: Int, max upper: Int) -> Int {
        guard value.isFinite else { return lower }
        let rounded = Int(value.rounded())
        return Swift.min(Swift.max(rounded, lower), upper)
    }

    private static func assetDeltaChip(asset: MacroAssetID, snapshot: MarketSnapshot) -> String {
        guard let quote = snapshot.quote(for: asset) else {
            return asset.shortTicker
        }
        return "\(asset.shortTicker) \(MacroFormatting.primaryDelta(for: quote))"
    }

    private static func polishRegimeLensEN(_ raw: String) -> String {
        var text = normalizeWhitespaceAndBpsEN(raw)
        if hasDuplicateVIX(in: text) {
            let vixDriver = "VIX\\s+hedging\\s+at\\s+[0-9]+(?:\\.[0-9]+)?"
            text = replacingRegex(in: text, pattern: ";\\s*led\\s+by\\s+" + vixDriver + ",\\s*", with: "; ")
            if let first = text.range(of: "VIX"),
               text.range(of: "VIX", range: first.upperBound..<text.endIndex) != nil {
                text = text.replacingOccurrences(
                    of: vixDriver,
                    with: "hedging demand",
                    options: .regularExpression,
                    range: first.upperBound..<text.endIndex
                )
            }
        }
        return normalizeWhitespaceAndBpsEN(text)
    }

    private static func polishRegimeLensZH(_ raw: String) -> String {
        var text = normalizeWhitespaceAndBpsZH(raw)
        if hasDuplicateVIX(in: text) {
            let vixDriver = "VIX\\s*波动率\\s*[0-9]+(?:\\.[0-9]+)?"
            text = replacingRegex(in: text, pattern: "，\\s*在\\s*" + vixDriver + "\\s*主导下", with: "，整体")
            text = replacingRegex(in: text, pattern: "，\\s*" + vixDriver + "\\s*收紧", with: "，持续收紧")
            text = replacingRegex(in: text, pattern: "，\\s*" + vixDriver + "\\s*凸显", with: "，凸显")
            text = replacingRegex(in: text, pattern: "，\\s*" + vixDriver + "\\s*牵引", with: "，持续牵引")
            if let first = text.range(of: "VIX"),
               text.range(of: "VIX", range: first.upperBound..<text.endIndex) != nil {
                text = text.replacingOccurrences(
                    of: vixDriver,
                    with: "隐含波动率",
                    options: .regularExpression,
                    range: first.upperBound..<text.endIndex
                )
            }
        }
        text = padCjkBoundaries(text)
        return normalizeWhitespaceAndBpsZH(text)
    }

    private static func hasDuplicateVIX(in text: String) -> Bool {
        guard let first = text.range(of: "VIX") else { return false }
        return text.range(of: "VIX", range: first.upperBound..<text.endIndex) != nil
    }

    private static func normalizeWhitespaceAndBpsEN(_ raw: String) -> String {
        var text = raw
        text = replacingRegex(in: text, pattern: "(^|[^0-9])[+-](0(?:\\.0+)?\\s+bps)", with: "$1$2")
        text = replacingRegex(in: text, pattern: "[ \\t]+([,.;:])", with: "$1")
        text = replacingRegex(in: text, pattern: "[ \\t]{2,}", with: " ")
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func normalizeWhitespaceAndBpsZH(_ raw: String) -> String {
        var text = raw
        text = replacingRegex(in: text, pattern: "(^|[^0-9])[+-](0(?:\\.0+)?\\s+bps)", with: "$1$2")
        text = replacingRegex(in: text, pattern: "([，。、；：])\\s+", with: "$1")
        text = replacingRegex(in: text, pattern: "[ \\t]+([，。、；：])", with: "$1")
        text = replacingRegex(in: text, pattern: "[ \\t]{2,}", with: " ")
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func padCjkBoundaries(_ raw: String) -> String {
        var text = raw
        text = replacingRegex(in: text, pattern: "([0-9%A-Za-z])(\\p{Han})", with: "$1 $2")
        text = replacingRegex(in: text, pattern: "(\\p{Han})([0-9A-Za-z¥$])", with: "$1 $2")
        return text
    }

    private static func replacingRegex(in text: String, pattern: String, with replacement: String) -> String {
        text.replacingOccurrences(of: pattern, with: replacement, options: .regularExpression)
    }
}
