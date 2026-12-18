import Foundation

/// Classification of the 4-tenor US Treasury yield curve (`3M`, `5Y`, `10Y`, `30Y`).
public enum YieldCurveShape: String, Codable, CaseIterable, Hashable, Sendable {
    case normalSteep
    case bullSteepener
    case bearSteepener
    case flat
    case inverted

    public func label(isChinese: Bool) -> String {
        switch self {
        case .normalSteep:
            return isChinese ? "正常陡峭" : "Normal Steep"
        case .bullSteepener:
            return isChinese ? "牛陡扩张" : "Bull Steepener"
        case .bearSteepener:
            return isChinese ? "熊陡走阔" : "Bear Steepener"
        case .flat:
            return isChinese ? "曲线走平" : "Flat Curve"
        case .inverted:
            return isChinese ? "曲线倒挂" : "Inverted"
        }
    }

    public func summary(isChinese: Bool) -> String {
        switch self {
        case .normalSteep:
            return isChinese
                ? "长端收益率有序高于短端，期限溢价与宏观增长预期维持均衡。"
                : "Long-end yields sit orderly above the front end, reflecting balanced term premia and growth pricing."
        case .bullSteepener:
            return isChinese
                ? "短端收益率下行速度快于长端，通常反映市场对宽松政策路径的提前定价。"
                : "Front-end yields are falling faster than the long end as markets price an easier policy path."
        case .bearSteepener:
            return isChinese
                ? "长端收益率上行速度快于短端，折射期限溢价抬升、财政供给或通胀粘性压力。"
                : "Long-end yields are rising faster than the front end, signaling firmer term premia or sticky inflation."
        case .flat:
            return isChinese
                ? "短端与长端利差收窄至低位缓冲带，政策利率处于偏紧区间且增长斜率趋缓。"
                : "The spread between short and long tenors is compressed, indicating restrictive policy and flatter growth pricing."
        case .inverted:
            return isChinese
                ? "短端利率高于长端基准，历史上属于金融条件紧缩与周期放缓的重要预警信号。"
                : "Short-end bills yield more than the 10Y benchmark, a classic late-cycle tightening and slowdown signal."
        }
    }

    public var isWarning: Bool {
        switch self {
        case .inverted, .bearSteepener:
            return true
        case .normalSteep, .bullSteepener, .flat:
            return false
        }
    }
}

/// A single tenor node on the 4-point US Treasury yield curve.
public struct YieldCurveTenorPoint: Identifiable, Hashable, Sendable {
    public let id: String
    public let label: String
    public let years: Double
    public let asset: MacroAssetID
    public let currentYield: Double
    public let prior30DYield: Double
    public let change30DBps: Double

    public init(
        id: String,
        label: String,
        years: Double,
        asset: MacroAssetID,
        currentYield: Double,
        prior30DYield: Double,
        change30DBps: Double
    ) {
        self.id = id
        self.label = label
        self.years = years
        self.asset = asset
        self.currentYield = currentYield
        self.prior30DYield = prior30DYield
        self.change30DBps = change30DBps
    }
}

/// Complete analytical snapshot of the 4-tenor US Treasury yield curve and key spreads.
public struct YieldCurveSnapshot: Hashable, Sendable {
    public let points: [YieldCurveTenorPoint]
    public let spread10Y3MBps: Double
    public let spread30Y5YBps: Double
    public let spread10Y5YBps: Double
    public let butterflyBps: Double
    public let spread10Y3MChange30DBps: Double
    public let shape: YieldCurveShape
    public let narrativeEN: String
    public let narrativeZH: String

    public init(
        points: [YieldCurveTenorPoint],
        spread10Y3MBps: Double,
        spread30Y5YBps: Double,
        spread10Y5YBps: Double,
        butterflyBps: Double,
        spread10Y3MChange30DBps: Double,
        shape: YieldCurveShape,
        narrativeEN: String,
        narrativeZH: String
    ) {
        self.points = points
        self.spread10Y3MBps = spread10Y3MBps
        self.spread30Y5YBps = spread30Y5YBps
        self.spread10Y5YBps = spread10Y5YBps
        self.butterflyBps = butterflyBps
        self.spread10Y3MChange30DBps = spread10Y3MChange30DBps
        self.shape = shape
        self.narrativeEN = narrativeEN
        self.narrativeZH = narrativeZH
    }

    public func narrative(isChinese: Bool) -> String {
        isChinese ? narrativeZH : narrativeEN
    }
}

/// Pure, deterministic analyzer for the 4-tenor US Treasury curve (`3M`, `5Y`, `10Y`, `30Y`).
public enum YieldCurveEngine: Sendable {
    /// Analyzes the live or fallback US Treasury quotes in `snapshot`.
    /// Missing or non-finite tenor quotes in partial snapshots safely fall back to `asset.fallbackPrice`,
    /// while an explicitly empty snapshot holds the neutral `0.0` baseline.
    public static func analyze(snapshot: MarketSnapshot) -> YieldCurveSnapshot {
        let useFallbackForMissing = !snapshot.quotes.isEmpty
        let p3m = makeTenorPoint(label: "3M", years: 0.25, asset: .us3m, snapshot: snapshot, useFallbackForMissing: useFallbackForMissing)
        let p5y = makeTenorPoint(label: "5Y", years: 5.0, asset: .us5y, snapshot: snapshot, useFallbackForMissing: useFallbackForMissing)
        let p10y = makeTenorPoint(label: "10Y", years: 10.0, asset: .us10y, snapshot: snapshot, useFallbackForMissing: useFallbackForMissing)
        let p30y = makeTenorPoint(label: "30Y", years: 30.0, asset: .us30y, snapshot: snapshot, useFallbackForMissing: useFallbackForMissing)

        let y3m = p3m.currentYield
        let y5 = p5y.currentYield
        let y10 = p10y.currentYield
        let y30 = p30y.currentYield

        let spread10Y3MBps = finite((y10 - y3m) * 100.0)
        let spread30Y5YBps = finite((y30 - y5) * 100.0)
        let spread10Y5YBps = finite((y10 - y5) * 100.0)
        let butterflyBps = finite(((2.0 * y5) - y3m - y30) * 100.0)

        let priorSpread10Y3MBps = finite((p10y.prior30DYield - p3m.prior30DYield) * 100.0)
        let spread10Y3MChange30DBps = finite(spread10Y3MBps - priorSpread10Y3MBps)

        let shape = classifyShape(
            spread10Y3MBps: spread10Y3MBps,
            spread10Y3MChange30DBps: spread10Y3MChange30DBps,
            change3MBps: p3m.change30DBps,
            change10YBps: p10y.change30DBps
        )

        let hasAnyYield = [y3m, y5, y10, y30].contains { abs($0) > 1e-6 }
        let (narrativeEN, narrativeZH) = buildNarratives(
            shape: shape,
            hasAnyYield: hasAnyYield,
            spread10Y3MBps: spread10Y3MBps,
            spread30Y5YBps: spread30Y5YBps,
            butterflyBps: butterflyBps,
            spreadChange30DBps: spread10Y3MChange30DBps,
            change3MBps: p3m.change30DBps,
            change10YBps: p10y.change30DBps
        )

        return YieldCurveSnapshot(
            points: [p3m, p5y, p10y, p30y],
            spread10Y3MBps: spread10Y3MBps,
            spread30Y5YBps: spread30Y5YBps,
            spread10Y5YBps: spread10Y5YBps,
            butterflyBps: butterflyBps,
            spread10Y3MChange30DBps: spread10Y3MChange30DBps,
            shape: shape,
            narrativeEN: narrativeEN,
            narrativeZH: narrativeZH
        )
    }

    private static func makeTenorPoint(
        label: String,
        years: Double,
        asset: MacroAssetID,
        snapshot: MarketSnapshot,
        useFallbackForMissing: Bool
    ) -> YieldCurveTenorPoint {
        let quote = snapshot.quote(for: asset)
        let currentYield: Double
        if let price = quote?.price, price.isFinite {
            currentYield = price
        } else {
            currentYield = useFallbackForMissing ? finite(asset.fallbackPrice) : 0.0
        }
        let prior30DYield = quote?.history.first(where: { $0.close.isFinite })?.close ?? currentYield
        let change30DBps = finite((currentYield - prior30DYield) * 100.0)

        return YieldCurveTenorPoint(
            id: label,
            label: label,
            years: years,
            asset: asset,
            currentYield: currentYield,
            prior30DYield: prior30DYield,
            change30DBps: change30DBps
        )
    }

    /// Mirrors `RegimeEngine`'s `10Y-3M` breadth slope bands (`< -10 bps` inverted, `< 20 bps` flat),
    /// then distinguishes 30-day bull and bear steepening regimes when the slope widens by at least 10 bps.
    private static func classifyShape(
        spread10Y3MBps: Double,
        spread10Y3MChange30DBps: Double,
        change3MBps: Double,
        change10YBps: Double
    ) -> YieldCurveShape {
        if spread10Y3MBps < -10.0 {
            return .inverted
        }
        if spread10Y3MBps < 20.0 {
            return .flat
        }
        if spread10Y3MChange30DBps >= 10.0 {
            let levelShift = change10YBps + change3MBps
            if change3MBps < 0.0 && levelShift < 0.0 {
                return .bullSteepener
            }
            if change10YBps > 0.0 && levelShift > 0.0 {
                return .bearSteepener
            }
        }
        return .normalSteep
    }

    private static func buildNarratives(
        shape: YieldCurveShape,
        hasAnyYield: Bool,
        spread10Y3MBps: Double,
        spread30Y5YBps: Double,
        butterflyBps: Double,
        spreadChange30DBps: Double,
        change3MBps: Double,
        change10YBps: Double
    ) -> (en: String, zh: String) {
        guard hasAnyYield else {
            return (
                "Treasury yield quotes are currently unavailable; spreads and butterfly curvature are held at neutral zero baselines pending the next refresh.",
                "当前暂未获取到完整美债收益率报价，各项期限利差与蝶式曲率暂以零值基线显示，待下次刷新后更新。"
            )
        }

        let s103 = formatWholeBps(spread10Y3MBps)
        let s305 = formatWholeBps(spread30Y5YBps)
        let fly = formatWholeBps(butterflyBps)
        let dSpread = formatWholeBps(spreadChange30DBps)
        let d3m = formatWholeBps(change3MBps)
        let d10y = formatWholeBps(change10YBps)

        let bellyEN: String
        let bellyZH: String
        if butterflyBps > 15.0 {
            bellyEN = "The 3M/5Y/30Y butterfly (\(fly)) is humped, showing the 5Y belly pricing firmer higher-for-longer rates than the wings."
            bellyZH = "3M/5Y/30Y 蝶式利差为 \(fly)，5 年期中段收益率相对两端偏高，反映中期利率粘性定价。"
        } else if butterflyBps < -15.0 {
            bellyEN = "The 3M/5Y/30Y butterfly (\(fly)) sits concave, with the 5Y belly richer relative to the 3M and 30Y wings."
            bellyZH = "3M/5Y/30Y 蝶式利差为 \(fly)，5 年期中段相对短长两端下凹，体现中期降息缓冲预期。"
        } else {
            bellyEN = "The 3M/5Y/30Y butterfly (\(fly)) remains close to linear alongside a 30Y-5Y long-end slope of \(s305)."
            bellyZH = "3M/5Y/30Y 蝶式利差为 \(fly)，整体曲率接近平滑，30Y-5Y 长端斜率位于 \(s305)。"
        }

        switch shape {
        case .inverted:
            let en = "The 10Y-3M curve is inverted at \(s103) (\(dSpread) over 30D; 3M \(d3m), 10Y \(d10y)), signaling restrictive front-end policy relative to longer-term growth expectations. \(bellyEN)"
            let zh = "10Y-3M 曲线处于倒挂区间 \(s103)（近30日变化 \(dSpread)；3M \(d3m)，10Y \(d10y)），显示短端政策利率相对长期增长预期依然偏紧。\(bellyZH)"
            return (en, zh)
        case .flat:
            let en = "The 10Y-3M slope sits flat at \(s103) (\(dSpread) over 30D), leaving a narrow cushion against inversion as 3M (\(d3m)) and 10Y (\(d10y)) trade near parity. \(bellyEN)"
            let zh = "10Y-3M 斜率走平至 \(s103)（近30日变化 \(dSpread)），3M（\(d3m)）与 10Y（\(d10y)）利差缓冲收窄，处于倒挂观察带附近。\(bellyZH)"
            return (en, zh)
        case .bullSteepener:
            let en = "The curve is bull-steepening with 10Y-3M widening \(dSpread) to \(s103) as front-end 3M yields fell \(d3m) versus \(d10y) in the 10Y. \(bellyEN)"
            let zh = "美债曲线呈现牛陡特征，10Y-3M 近30日走阔 \(dSpread) 至 \(s103)，主要由短端 3M 下行（\(d3m)）快于 10Y（\(d10y)）驱动。\(bellyZH)"
            return (en, zh)
        case .bearSteepener:
            let en = "The curve is bear-steepening with 10Y-3M widening \(dSpread) to \(s103) as long-end 10Y yields climbed \(d10y) against \(d3m) in the 3M bill. \(bellyEN)"
            let zh = "美债曲线呈现熊陡特征，10Y-3M 近30日走阔 \(dSpread) 至 \(s103)，长端 10Y 上行（\(d10y)）快于短端 3M（\(d3m)），长端期限溢价走强。\(bellyZH)"
            return (en, zh)
        case .normalSteep:
            let en = "The 10Y-3M curve holds a normal positive slope of \(s103) (\(dSpread) over 30D; 3M \(d3m), 10Y \(d10y)), consistent with an orderly term structure. \(bellyEN)"
            let zh = "10Y-3M 曲线维持正常正斜率 \(s103)（近30日变化 \(dSpread)；3M \(d3m)，10Y \(d10y)），期限结构整体保持有序。\(bellyZH)"
            return (en, zh)
        }
    }

    private static func formatWholeBps(_ value: Double) -> String {
        guard value.isFinite else { return "--" }
        let normalized = abs(value) < 0.5 ? 0.0 : value
        return MacroFormatting.signedBps(normalized, decimals: 0)
    }

    private static func finite(_ value: Double?) -> Double {
        guard let value, value.isFinite else { return 0.0 }
        return value
    }
}
