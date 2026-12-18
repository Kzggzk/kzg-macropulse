import Foundation

/// Canonical identifier for the 8 cross-asset macro spreads and ratios matching `RegimeAssessment.breadthMetrics`.
public enum MacroRatioID: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case curve10Y3M
    case goldSilver
    case copperGold
    case rutSpx
    case hygLqd
    case tipTlt
    case usdjpyCarry
    case hygCredit

    public var id: String { rawValue }

    public var breadthMetricID: String {
        switch self {
        case .curve10Y3M: return "breadth_curve_10y_3m"
        case .goldSilver: return "breadth_gold_silver"
        case .copperGold: return "breadth_copper_gold"
        case .rutSpx: return "breadth_rut_spx"
        case .hygLqd: return "breadth_hyg_lqd"
        case .tipTlt: return "breadth_tip_tlt"
        case .usdjpyCarry: return "breadth_usdjpy_carry"
        case .hygCredit: return "breadth_hyg_credit"
        }
    }

    public var shortCode: String {
        switch self {
        case .curve10Y3M: return "10Y − 3M"
        case .goldSilver: return "AU / AG"
        case .copperGold: return "CU / AU"
        case .rutSpx: return "RUT / SPX"
        case .hygLqd: return "HYG / LQD"
        case .tipTlt: return "TIP / TLT"
        case .usdjpyCarry: return "USD/JPY"
        case .hygCredit: return "HYG"
        }
    }

    public func title(isChinese: Bool) -> String {
        switch self {
        case .curve10Y3M:
            return isChinese ? "美债期限利差" : "Yield Curve Slope"
        case .goldSilver:
            return isChinese ? "金银比避险温度" : "Gold / Silver Ratio"
        case .copperGold:
            return isChinese ? "铜金比增长脉冲" : "Copper / Gold Ratio"
        case .rutSpx:
            return isChinese ? "小盘股风险广度" : "Small-Cap Breadth"
        case .hygLqd:
            return isChinese ? "高低信用利差" : "Credit Appetite"
        case .tipTlt:
            return isChinese ? "通胀盈亏平衡" : "Real-Rate Breakeven"
        case .usdjpyCarry:
            return isChinese ? "日元套息张力" : "Yen Carry Tension"
        case .hygCredit:
            return isChinese ? "高收益信用脉搏" : "High-Yield Credit"
        }
    }

    public var legA: MacroAssetID {
        switch self {
        case .curve10Y3M: return .us10y
        case .goldSilver: return .gold
        case .copperGold: return .copper
        case .rutSpx: return .rut
        case .hygLqd: return .hyg
        case .tipTlt: return .tip
        case .usdjpyCarry: return .usdjpy
        case .hygCredit: return .hyg
        }
    }

    public var legB: MacroAssetID? {
        switch self {
        case .curve10Y3M: return .us3m
        case .goldSilver: return .silver
        case .copperGold: return .gold
        case .rutSpx: return .spx
        case .hygLqd: return .lqd
        case .tipTlt: return .tlt
        case .usdjpyCarry: return nil
        case .hygCredit: return nil
        }
    }

    public static func from(breadthID: String) -> MacroRatioID {
        if let matched = allCases.first(where: { $0.breadthMetricID == breadthID }) {
            return matched
        }
        return MacroRatioID(rawValue: breadthID) ?? .curve10Y3M
    }

    fileprivate var usesDivision: Bool {
        switch self {
        case .goldSilver, .copperGold, .rutSpx, .hygLqd, .tipTlt:
            return true
        case .curve10Y3M, .usdjpyCarry, .hygCredit:
            return false
        }
    }
}

/// A single aligned session sample for a macro spread/ratio series with 20D EMA and `±1σ` envelope.
public struct RatioDataPoint: Identifiable, Hashable, Sendable {
    public let id: Int
    public let date: Date
    public let value: Double
    public let ema20: Double
    public let upperBand: Double
    public let lowerBand: Double

    public init(
        id: Int,
        date: Date,
        value: Double,
        ema20: Double,
        upperBand: Double,
        lowerBand: Double
    ) {
        self.id = id
        self.date = date
        self.value = value
        self.ema20 = ema20
        self.upperBand = upperBand
        self.lowerBand = lowerBand
    }
}

/// Complete 30-session quantitative analysis for one cross-asset macro spread or ratio.
public struct SpreadRatioAnalysis: Identifiable, Hashable, Sendable {
    public var id: String { ratioID.rawValue }

    public let ratioID: MacroRatioID
    public let currentValue: Double
    public let formattedCurrent: String
    public let change30DFormatted: String
    public let isPositiveChange: Bool
    public let zScore30D: Double
    public let percentile30D: Int
    public let min30D: Double
    public let max30D: Double
    public let series: [RatioDataPoint]
    public let interpretationEN: String
    public let interpretationZH: String

    public init(
        ratioID: MacroRatioID,
        currentValue: Double,
        formattedCurrent: String,
        change30DFormatted: String,
        isPositiveChange: Bool,
        zScore30D: Double,
        percentile30D: Int,
        min30D: Double,
        max30D: Double,
        series: [RatioDataPoint],
        interpretationEN: String,
        interpretationZH: String
    ) {
        self.ratioID = ratioID
        self.currentValue = currentValue
        self.formattedCurrent = formattedCurrent
        self.change30DFormatted = change30DFormatted
        self.isPositiveChange = isPositiveChange
        self.zScore30D = zScore30D
        self.percentile30D = percentile30D
        self.min30D = min30D
        self.max30D = max30D
        self.series = series
        self.interpretationEN = interpretationEN
        self.interpretationZH = interpretationZH
    }

    public func interpretation(isChinese: Bool) -> String {
        isChinese ? interpretationZH : interpretationEN
    }
}

/// Pure, deterministic engine producing aligned 30-session spread/ratio series, Z-scores, percentiles,
/// 20D EMA overlays, and `±1σ` rolling volatility bands for all 8 breadth gauges.
public enum SpreadRatioEngine: Sendable {
    public static func analyze(
        _ ratioID: MacroRatioID,
        snapshot: MarketSnapshot
    ) -> SpreadRatioAnalysis {
        let quoteA = snapshot.quote(for: ratioID.legA)
        let quoteB = ratioID.legB.flatMap { snapshot.quote(for: $0) }

        let spotA = finite(quoteA?.price)
        let spotB = quoteB.map { finite($0.price) } ?? 0.0
        let currentValue = finite(computeValue(for: ratioID, a: spotA, b: spotB))

        let windowPoints = buildAlignedSeries(
            for: ratioID,
            quoteA: quoteA,
            quoteB: quoteB,
            currentValue: currentValue,
            referenceDate: snapshot.updatedAt
        )

        let series = buildBandSeries(for: ratioID, points: windowPoints)
        let zScore30D = finite(TechnicalIndicators.zScore30D(points: windowPoints, spotPrice: currentValue))

        let closes = windowPoints.map(\.close).filter(\.isFinite)
        var min30D = currentValue
        var max30D = currentValue
        for value in closes {
            if value < min30D { min30D = value }
            if value > max30D { max30D = value }
        }
        min30D = finite(min30D)
        max30D = finite(max30D)

        let span = max30D - min30D
        let percentile30D: Int
        if span.isFinite && span > 1e-9 {
            let rawPct = ((currentValue - min30D) / span) * 100.0
            if rawPct.isFinite {
                let clamped = Swift.min(Swift.max(rawPct, 0.0), 100.0)
                percentile30D = MacroFormatting.safeInt(clamped, min: 0, max: 100, fallback: 50)
            } else {
                percentile30D = 50
            }
        } else {
            percentile30D = 50
        }

        let firstValue = finite(windowPoints.first?.close ?? currentValue)
        let (change30DFormatted, changeNumeric) = formatChange30D(
            for: ratioID,
            firstValue: firstValue,
            currentValue: currentValue
        )
        let isPositiveChange = changeNumeric >= 0.0
        let formattedCurrent = formatValue(currentValue, for: ratioID)

        let (interpretationEN, interpretationZH) = buildInterpretation(
            for: ratioID,
            currentValue: currentValue,
            formattedCurrent: formattedCurrent,
            change30DFormatted: change30DFormatted,
            zScore: zScore30D,
            percentile: percentile30D,
            changeNumeric: changeNumeric
        )

        return SpreadRatioAnalysis(
            ratioID: ratioID,
            currentValue: currentValue,
            formattedCurrent: formattedCurrent,
            change30DFormatted: change30DFormatted,
            isPositiveChange: isPositiveChange,
            zScore30D: zScore30D,
            percentile30D: percentile30D,
            min30D: min30D,
            max30D: max30D,
            series: series,
            interpretationEN: interpretationEN,
            interpretationZH: interpretationZH
        )
    }

    public static func allAnalyses(snapshot: MarketSnapshot) -> [SpreadRatioAnalysis] {
        MacroRatioID.allCases.map { analyze($0, snapshot: snapshot) }
    }

    private static func computeValue(for ratioID: MacroRatioID, a: Double, b: Double) -> Double {
        let raw: Double
        switch ratioID {
        case .curve10Y3M:
            raw = (a - b) * 100.0
        case .goldSilver, .rutSpx, .hygLqd, .tipTlt:
            raw = b > 1e-6 ? (a / b) : 0.0
        case .copperGold:
            raw = b > 1e-6 ? (a / b) * 1000.0 : 0.0
        case .usdjpyCarry, .hygCredit:
            raw = a
        }
        return raw.isFinite ? raw : 0.0
    }

    private static func buildAlignedSeries(
        for ratioID: MacroRatioID,
        quoteA: AssetQuote?,
        quoteB: AssetQuote?,
        currentValue: Double,
        referenceDate: Date
    ) -> [PricePoint] {
        let histA = (quoteA?.history ?? []).filter { $0.timestamp.isFinite && $0.close.isFinite }
        var aligned: [PricePoint] = []

        if ratioID.legB != nil {
            let histB = (quoteB?.history ?? []).filter { $0.timestamp.isFinite && $0.close.isFinite }
            let pairCount = min(histA.count, histB.count)
            if pairCount > 0 {
                let tailA = Array(histA.suffix(pairCount))
                let tailB = Array(histB.suffix(pairCount))
                aligned.reserveCapacity(pairCount)
                for index in 0..<pairCount {
                    let closeA = tailA[index].close
                    let closeB = tailB[index].close
                    if ratioID.usesDivision && closeB <= 1e-6 {
                        continue
                    }
                    let value = computeValue(for: ratioID, a: closeA, b: closeB)
                    if value.isFinite {
                        aligned.append(PricePoint(timestamp: tailA[index].timestamp, close: value))
                    }
                }
            }
        } else {
            aligned = histA.map { PricePoint(timestamp: $0.timestamp, close: $0.close) }
        }

        let rawRefTimestamp = referenceDate.timeIntervalSince1970
        let safeRefTimestamp = rawRefTimestamp.isFinite ? rawRefTimestamp : 0.0
        let trimmed = Array(aligned.suffix(30))
        if trimmed.count >= 2 {
            return trimmed
        }
        if let only = trimmed.first {
            let safeTs = only.timestamp.isFinite ? only.timestamp : safeRefTimestamp
            return [
                PricePoint(timestamp: safeTs - 86_400.0, close: only.close),
                PricePoint(timestamp: safeTs, close: currentValue)
            ]
        }
        return [
            PricePoint(timestamp: safeRefTimestamp - 86_400.0, close: currentValue),
            PricePoint(timestamp: safeRefTimestamp, close: currentValue)
        ]
    }

    private static func buildBandSeries(
        for ratioID: MacroRatioID,
        points: [PricePoint]
    ) -> [RatioDataPoint] {
        let emaSeries = TechnicalIndicators.exponentialMovingAverage(points: points, period: 20)
        let seedCount = max(1, min(3, points.count))
        let seedSlice = points.prefix(seedCount)
        let seedMean = seedSlice.reduce(0.0) { $0 + $1.close } / Double(seedCount)
        let seedVariance = seedSlice.reduce(0.0) { acc, item in
            let diff = item.close - seedMean
            return acc + (diff * diff)
        } / Double(seedCount)
        let rawSeedSigma = sqrt(max(seedVariance, 0.0))
        let seedSigma = rawSeedSigma.isFinite ? rawSeedSigma : 0.0

        var result: [RatioDataPoint] = []
        result.reserveCapacity(points.count)

        for index in 0..<points.count {
            let point = points[index]
            let safeClose = finite(point.close)
            let rawEma = index < emaSeries.count ? emaSeries[index].close : safeClose
            let ema = rawEma.isFinite ? rawEma : safeClose

            let sigma: Double
            if index < 2 {
                sigma = seedSigma
            } else {
                let start = max(0, index - 19)
                let window = points[start...index]
                let count = Double(window.count)
                let mean = window.reduce(0.0) { $0 + $1.close } / count
                let variance = window.reduce(0.0) { acc, item in
                    let diff = item.close - mean
                    return acc + (diff * diff)
                } / count
                sigma = sqrt(max(variance, 0.0))
            }

            let safeSigma = sigma.isFinite ? sigma : 0.0
            let rawUpper = ema + safeSigma
            let upper = rawUpper.isFinite ? rawUpper : ema
            let rawLower = ema - safeSigma
            let finiteLower = rawLower.isFinite ? rawLower : ema
            let lower = ratioID == .curve10Y3M ? finiteLower : max(0.0, finiteLower)

            result.append(
                RatioDataPoint(
                    id: index,
                    date: point.date,
                    value: safeClose,
                    ema20: ema,
                    upperBand: upper,
                    lowerBand: lower
                )
            )
        }
        return result
    }

    private static func formatValue(_ value: Double, for ratioID: MacroRatioID) -> String {
        guard value.isFinite else { return "--" }
        switch ratioID {
        case .curve10Y3M:
            let normalized = abs(value) < 0.5 ? 0.0 : value
            return MacroFormatting.signedBps(normalized, decimals: 0)
        case .goldSilver:
            return String(format: "%.1fx", value)
        case .copperGold:
            return String(format: "%.2f", value)
        case .rutSpx, .hygLqd, .tipTlt:
            return String(format: "%.4f", value)
        case .usdjpyCarry:
            return "¥" + MacroFormatting.grouped(value, decimals: 2)
        case .hygCredit:
            return "$" + MacroFormatting.grouped(value, decimals: 2)
        }
    }

    private static func formatChange30D(
        for ratioID: MacroRatioID,
        firstValue: Double,
        currentValue: Double
    ) -> (text: String, numeric: Double) {
        if ratioID == .curve10Y3M {
            let delta = finite(currentValue - firstValue)
            let cleaned = abs(delta) < 0.05 ? 0.0 : delta
            return (MacroFormatting.signedBps(cleaned, decimals: 1), cleaned)
        }
        guard abs(firstValue) > 1e-9 else {
            return (MacroFormatting.signedPercent(0.0, decimals: 2), 0.0)
        }
        let pct = finite(((currentValue - firstValue) / abs(firstValue)) * 100.0)
        let cleaned = abs(pct) < 0.0005 ? 0.0 : pct
        return (MacroFormatting.signedPercent(cleaned, decimals: 2), cleaned)
    }

    private static func formatZScore(_ z: Double) -> String {
        guard z.isFinite else { return "0.00σ" }
        let cleaned = abs(z) < 0.005 ? 0.0 : z
        let sign = cleaned > 0.0 ? "+" : ""
        return "\(sign)\(String(format: "%.2fσ", cleaned))"
    }

    private static func buildInterpretation(
        for ratioID: MacroRatioID,
        currentValue: Double,
        formattedCurrent: String,
        change30DFormatted: String,
        zScore: Double,
        percentile: Int,
        changeNumeric: Double
    ) -> (en: String, zh: String) {
        let zText = formatZScore(zScore)

        switch ratioID {
        case .curve10Y3M:
            if currentValue < -10.0 {
                return (
                    "The 10Y-3M slope stands inverted at \(formattedCurrent) (\(change30DFormatted) 30D, \(zText), P\(percentile)). Short-end bills remain above the 10Y benchmark, reflecting tight policy conditions.",
                    "10Y-3M 利差倒挂于 \(formattedCurrent)（近30日 \(change30DFormatted)，\(zText)，30日第 \(percentile) 分位），短端利率高于10年期基准，体现偏紧的政策利率环境。"
                )
            } else if currentValue < 20.0 {
                return (
                    "The 10Y-3M slope is compressed in a flat band at \(formattedCurrent) (\(change30DFormatted) 30D, \(zText), P\(percentile)), signaling a balanced tug-of-war between front-end policy and long-end growth pricing.",
                    "10Y-3M 利差收窄至平缓区间 \(formattedCurrent)（近30日 \(change30DFormatted)，\(zText)，30日第 \(percentile) 分位），反映短端政策与长端增长预期的胶着博弈。"
                )
            } else {
                return (
                    "The 10Y-3M slope holds positively sloped at \(formattedCurrent) (\(change30DFormatted) 30D, \(zText), P\(percentile)), restoring upward term compensation across the Treasury curve.",
                    "10Y-3M 利差保持正斜率 \(formattedCurrent)（近30日 \(change30DFormatted)，\(zText)，30日第 \(percentile) 分位），美债期限结构维持正向期限溢价补偿。"
                )
            }

        case .goldSilver:
            if currentValue >= 85.0 {
                return (
                    "Gold/Silver trades elevated at \(formattedCurrent) (\(change30DFormatted) 30D, \(zText), P\(percentile)). Readings above 85x indicate monetary safe-haven gold demand outpacing industrial silver beta.",
                    "金银比处于 \(formattedCurrent) 高位（近30日 \(change30DFormatted)，\(zText)，30日第 \(percentile) 分位）。85倍上方通常意味着黄金的避险与货币属性强于白银的工业弹性。"
                )
            } else if currentValue <= 72.0 && currentValue > 0.0 {
                return (
                    "Gold/Silver is compressed at \(formattedCurrent) (\(change30DFormatted) 30D, \(zText), P\(percentile)), consistent with firmer industrial metal participation and constructive cyclical demand.",
                    "金银比收敛至 \(formattedCurrent) 偏低区间（近30日 \(change30DFormatted)，\(zText)，30日第 \(percentile) 分位），显示工业需求与高弹性白银表现相对占优。"
                )
            } else {
                return (
                    "Gold/Silver sits within a neutral historical corridor at \(formattedCurrent) (\(change30DFormatted) 30D, \(zText), P\(percentile)), balancing defensive bullion bids against industrial silver demand.",
                    "金银比运行于中性区间 \(formattedCurrent)（近30日 \(change30DFormatted)，\(zText)，30日第 \(percentile) 分位），避险买盘与工业金属动能整体均衡。"
                )
            }

        case .copperGold:
            if zScore >= 1.0 {
                return (
                    "Copper/Gold (x1,000) is firm at \(formattedCurrent) (\(change30DFormatted) 30D, \(zText), P\(percentile)), showing industrial copper outperforming bullion on resilient manufacturing and growth sentiment.",
                    "铜金比（×1000）走强至 \(formattedCurrent)（近30日 \(change30DFormatted)，\(zText)，30日第 \(percentile) 分位），工业铜跑赢黄金，印证制造业与增长预期韧性。"
                )
            } else if zScore <= -1.0 {
                return (
                    "Copper/Gold (x1,000) has softened to \(formattedCurrent) (\(change30DFormatted) 30D, \(zText), P\(percentile)), indicating defensive gold leadership over cyclical industrial demand.",
                    "铜金比（×1000）回落至 \(formattedCurrent)（近30日 \(change30DFormatted)，\(zText)，30日第 \(percentile) 分位），黄金相对铜博士占优，释放周期降温与防御偏好信号。"
                )
            } else {
                return (
                    "Copper/Gold (x1,000) tracks near its 30-session mean at \(formattedCurrent) (\(change30DFormatted) 30D, \(zText), P\(percentile)), signaling steady equilibrium between growth and safety.",
                    "铜金比（×1000）围绕近30日均值运行于 \(formattedCurrent)（近30日 \(change30DFormatted)，\(zText)，30日第 \(percentile) 分位），实体增长与避险情绪暂处均衡。"
                )
            }

        case .rutSpx:
            if zScore >= 1.0 {
                return (
                    "RUT/SPX stands at \(formattedCurrent) (\(change30DFormatted) 30D, \(zText), P\(percentile)), showing broadening US equity participation as small caps outpace large-cap benchmarks.",
                    "RUT/SPX 比值位于 \(formattedCurrent)（近30日 \(change30DFormatted)，\(zText)，30日第 \(percentile) 分位），小盘股跑赢标普500，反映美股市场参与广度扩散。"
                )
            } else if zScore <= -1.0 {
                return (
                    "RUT/SPX sits depressed at \(formattedCurrent) (\(change30DFormatted) 30D, \(zText), P\(percentile)), reflecting narrow market leadership concentrated in mega-cap balance sheets.",
                    "RUT/SPX 比值偏弱于 \(formattedCurrent)（近30日 \(change30DFormatted)，\(zText)，30日第 \(percentile) 分位），小盘股承压，资金更集中于大盘质量龙头。"
                )
            } else {
                return (
                    "RUT/SPX trades evenly near \(formattedCurrent) (\(change30DFormatted) 30D, \(zText), P\(percentile)), indicating orderly rotation between domestic small caps and the S&P 500.",
                    "RUT/SPX 比值平稳运行于 \(formattedCurrent)（近30日 \(change30DFormatted)，\(zText)，30日第 \(percentile) 分位），大小盘轮动结构保持温和有序。"
                )
            }

        case .hygLqd:
            if zScore <= -1.0 {
                return (
                    "HYG/LQD has retreated to \(formattedCurrent) (\(change30DFormatted) 30D, \(zText), P\(percentile)), indicating higher-beta corporate credit lagging investment grade as risk appetite cools.",
                    "HYG/LQD 回落至 \(formattedCurrent)（近30日 \(change30DFormatted)，\(zText)，30日第 \(percentile) 分位），高收益债弱于投资级债，提示信用风险偏好边际降温。"
                )
            } else if zScore >= 1.0 {
                return (
                    "HYG/LQD is elevated at \(formattedCurrent) (\(change30DFormatted) 30D, \(zText), P\(percentile)), reflecting constructive credit-risk appetite and contained default premia.",
                    "HYG/LQD 走强至 \(formattedCurrent)（近30日 \(change30DFormatted)，\(zText)，30日第 \(percentile) 分位），高收益信用跑赢投资级债，信用利差情绪保持稳健。"
                )
            } else {
                return (
                    "HYG/LQD holds near its recent average at \(formattedCurrent) (\(change30DFormatted) 30D, \(zText), P\(percentile)), pointing to stable corporate credit conditions.",
                    "HYG/LQD 贴近近期均值运行于 \(formattedCurrent)（近30日 \(change30DFormatted)，\(zText)，30日第 \(percentile) 分位），企业信用市场定价整体稳定。"
                )
            }

        case .tipTlt:
            if zScore >= 1.0 {
                return (
                    "TIP/TLT is stretched higher at \(formattedCurrent) (\(change30DFormatted) 30D, \(zText), P\(percentile)), meaning inflation-protected bonds are outperforming nominal long duration on firmer breakeven expectations.",
                    "TIP/TLT 上行至 \(formattedCurrent)（近30日 \(change30DFormatted)，\(zText)，30日第 \(percentile) 分位），通胀保值债跑赢名义长债，显示市场盈亏平衡通胀预期偏粘性。"
                )
            } else if zScore <= -1.0 {
                return (
                    "TIP/TLT has softened to \(formattedCurrent) (\(change30DFormatted) 30D, \(zText), P\(percentile)), indicating cooling inflation-breakeven pricing relative to nominal Treasuries.",
                    "TIP/TLT 回落至 \(formattedCurrent)（近30日 \(change30DFormatted)，\(zText)，30日第 \(percentile) 分位），名义长债相对占优，折射去通胀预期边际强化。"
                )
            } else {
                return (
                    "TIP/TLT remains anchored at \(formattedCurrent) (\(change30DFormatted) 30D, \(zText), P\(percentile)), showing steady alignment between real-yield and nominal Treasury pricing.",
                    "TIP/TLT 锚定于 \(formattedCurrent)（近30日 \(change30DFormatted)，\(zText)，30日第 \(percentile) 分位），实际利率与名义长债通胀预期维持平稳。"
                )
            }

        case .usdjpyCarry:
            if changeNumeric <= -3.5 {
                return (
                    "USD/JPY sits at \(formattedCurrent) (\(change30DFormatted) 30D, \(zText), P\(percentile)). A sharp 30D decline signals active yen-carry unwinding that can tighten cross-asset liquidity.",
                    "美元/日元报 \(formattedCurrent)（近30日 \(change30DFormatted)，\(zText)，30日第 \(percentile) 分位）。近30日显著回落提示日元套息平仓压力升温，易向跨资产流动性传导。"
                )
            } else if currentValue >= 158.0 {
                return (
                    "USD/JPY trades stretched at \(formattedCurrent) (\(change30DFormatted) 30D, \(zText), P\(percentile)), reflecting wide US-Japan rate differentials alongside heightened intervention sensitivity.",
                    "美元/日元高位紧绷于 \(formattedCurrent)（近30日 \(change30DFormatted)，\(zText)，30日第 \(percentile) 分位），反映美日利差高位运行及政策干预敏感度抬升。"
                )
            } else {
                return (
                    "USD/JPY holds at \(formattedCurrent) (\(change30DFormatted) 30D, \(zText), P\(percentile)), keeping global yen-carry funding conditions contained within recent norms.",
                    "美元/日元位于 \(formattedCurrent)（近30日 \(change30DFormatted)，\(zText)，30日第 \(percentile) 分位），全球日元套息融资张力总体处于可控区间。"
                )
            }

        case .hygCredit:
            if changeNumeric <= -2.5 || zScore <= -1.25 {
                return (
                    "HYG trades softer at \(formattedCurrent) (\(change30DFormatted) 30D, \(zText), P\(percentile)), indicating widening high-yield credit spreads and tighter corporate financing tone.",
                    "高收益债 HYG 走弱至 \(formattedCurrent)（近30日 \(change30DFormatted)，\(zText)，30日第 \(percentile) 分位），反映高收益信用利差走阔与企业融资情绪趋紧。"
                )
            } else if zScore >= 1.0 {
                return (
                    "HYG holds firm near \(formattedCurrent) (\(change30DFormatted) 30D, \(zText), P\(percentile)), signaling resilient demand for corporate credit carry and benign funding stress.",
                    "高收益债 HYG 稳健运行于 \(formattedCurrent)（近30日 \(change30DFormatted)，\(zText)，30日第 \(percentile) 分位），企业信用票息需求坚挺，融资压力可控。"
                )
            } else {
                return (
                    "HYG tracks steadily at \(formattedCurrent) (\(change30DFormatted) 30D, \(zText), P\(percentile)), consistent with orderly high-yield credit liquidity.",
                    "高收益债 HYG 平稳运行于 \(formattedCurrent)（近30日 \(change30DFormatted)，\(zText)，30日第 \(percentile) 分位），高收益信用流动性保持有序。"
                )
            }
        }
    }

    private static func finite(_ value: Double?) -> Double {
        guard let value, value.isFinite else { return 0.0 }
        return value
    }
}
