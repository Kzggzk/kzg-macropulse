import SwiftUI
import WidgetKit

// Strict Widget-isolated v1.02 Dual Luxury theme:
// Dark: Carbon Obsidian (#09090B) + Satin Champagne Gold (#DFB66A)
// Light: Swiss Museum Ivory (#F6F2EA) + Deep Burnished Bronze-Gold (#9A7228)
private enum WidgetTheme {
    // Dark Carbon Obsidian reference constants (exact RGB calibration)
    static let bgDeep = Color(red: 0x09 / 255.0, green: 0x09 / 255.0, blue: 0x0B / 255.0)
    static let bgElevated = Color(red: 0x11 / 255.0, green: 0x12 / 255.0, blue: 0x16 / 255.0)
    static let bgPanel = Color(red: 0x18 / 255.0, green: 0x1A / 255.0, blue: 0x20 / 255.0)

    static let champagne = Color(red: 0xDF / 255.0, green: 0xB6 / 255.0, blue: 0x6A / 255.0)
    static let gold = champagne
    static let amber = champagne
    static let emerald = Color(red: 0x2E / 255.0, green: 0xC4 / 255.0, blue: 0x86 / 255.0)
    static let crimson = Color(red: 0xE5 / 255.0, green: 0x53 / 255.0, blue: 0x53 / 255.0)
    static let cyan = Color(red: 0x5A / 255.0, green: 0xB4 / 255.0, blue: 0xD6 / 255.0)

    static let textPrimary = Color(red: 0xF5 / 255.0, green: 0xF5 / 255.0, blue: 0xF7 / 255.0)
    static let textSecondary = Color(red: 0xA1 / 255.0, green: 0xA1 / 255.0, blue: 0xAA / 255.0)
    static let textMuted = Color(red: 0x63 / 255.0, green: 0x63 / 255.0, blue: 0x6E / 255.0)
    static let hairline = Color.white.opacity(0.08)
    static let hairlineStrong = Color.white.opacity(0.14)

    // Light Swiss Museum Ivory calibrated constants
    static let ivoryBgDeep = Color(red: 0xF6 / 255.0, green: 0xF2 / 255.0, blue: 0xEA / 255.0)
    static let ivoryBgElevated = Color(red: 0xFF / 255.0, green: 0xFF / 255.0, blue: 0xFF / 255.0)
    static let ivoryBgPanel = Color(red: 0xEF / 255.0, green: 0xEA / 255.0, blue: 0xE0 / 255.0)

    static let ivoryChampagne = Color(red: 0x9A / 255.0, green: 0x72 / 255.0, blue: 0x28 / 255.0)
    static let ivoryEmerald = Color(red: 0x16 / 255.0, green: 0x83 / 255.0, blue: 0x56 / 255.0)
    static let ivoryCrimson = Color(red: 0xC8 / 255.0, green: 0x33 / 255.0, blue: 0x33 / 255.0)
    static let ivoryCyan = Color(red: 0x1D / 255.0, green: 0x75 / 255.0, blue: 0x99 / 255.0)

    static let ivoryInkPrimary = Color(red: 0x14 / 255.0, green: 0x15 / 255.0, blue: 0x1A / 255.0)
    static let ivoryInkSecondary = Color(red: 0x50 / 255.0, green: 0x53 / 255.0, blue: 0x5E / 255.0)
    static let ivoryInkMuted = Color(red: 0x85 / 255.0, green: 0x88 / 255.0, blue: 0x94 / 255.0)

    static func palette(isLight: Bool) -> WidgetPalette {
        if isLight {
            return WidgetPalette(
                isLight: true,
                bgDeep: ivoryBgDeep,
                bgElevated: ivoryBgElevated,
                bgPanel: ivoryBgPanel,
                champagne: ivoryChampagne,
                emerald: ivoryEmerald,
                crimson: ivoryCrimson,
                cyan: ivoryCyan,
                textPrimary: ivoryInkPrimary,
                textSecondary: ivoryInkSecondary,
                textMuted: ivoryInkMuted,
                hairline: ivoryInkPrimary.opacity(0.08),
                hairlineStrong: ivoryInkPrimary.opacity(0.15),
                dialCrosshair: ivoryInkPrimary.opacity(0.14),
                dialDash: ivoryInkPrimary.opacity(0.09),
                topSheen: Color.white.opacity(0.45),
                beaconCore: Color.white.opacity(0.95)
            )
        }
        return WidgetPalette(
            isLight: false,
            bgDeep: bgDeep,
            bgElevated: bgElevated,
            bgPanel: bgPanel,
            champagne: champagne,
            emerald: emerald,
            crimson: crimson,
            cyan: cyan,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
            textMuted: textMuted,
            hairline: hairline,
            hairlineStrong: hairlineStrong,
            dialCrosshair: Color.white.opacity(0.13),
            dialDash: Color.white.opacity(0.07),
            topSheen: Color.white.opacity(0.03),
            beaconCore: Color.white.opacity(0.92)
        )
    }
}

private struct WidgetPalette: Sendable {
    let isLight: Bool
    let bgDeep: Color
    let bgElevated: Color
    let bgPanel: Color
    let champagne: Color
    let emerald: Color
    let crimson: Color
    let cyan: Color
    let textPrimary: Color
    let textSecondary: Color
    let textMuted: Color
    let hairline: Color
    let hairlineStrong: Color
    let dialCrosshair: Color
    let dialDash: Color
    let topSheen: Color
    let beaconCore: Color

    func regimeColor(_ regime: MacroRegime) -> Color {
        switch regime {
        case .expansion: return emerald
        case .reflation: return champagne
        case .stagflation: return cyan
        case .panicFlush: return crimson
        }
    }

    func deltaColor(_ value: Double) -> Color {
        guard value.isFinite else { return textSecondary }
        if abs(value) < 0.0005 { return textSecondary }
        return value > 0 ? emerald : crimson
    }

    func severityColor(_ severity: DivergenceSeverity) -> Color {
        switch severity {
        case .elevated: return crimson
        case .watch: return champagne
        case .constructive: return emerald
        }
    }
}

private struct WidgetKZGMaskShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        var p = Path()
        p.move(to: CGPoint(x: w * 0.18, y: h * 0.36))
        p.addLine(to: CGPoint(x: w * 0.50, y: h * 0.24))
        p.addLine(to: CGPoint(x: w * 0.82, y: h * 0.36))
        p.addLine(to: CGPoint(x: w * 0.78, y: h * 0.66))
        p.addLine(to: CGPoint(x: w * 0.50, y: h * 0.82))
        p.addLine(to: CGPoint(x: w * 0.22, y: h * 0.66))
        p.closeSubpath()

        p.move(to: CGPoint(x: w * 0.50, y: h * 0.28))
        p.addLine(to: CGPoint(x: w * 0.50, y: h * 0.78))
        p.move(to: CGPoint(x: w * 0.30, y: h * 0.52))
        p.addLine(to: CGPoint(x: w * 0.70, y: h * 0.52))
        return p
    }
}

private enum WidgetLanguageResolver {
    static func isChinese() -> Bool {
        if let stored = SnapshotStore.loadLanguageRaw() {
            if stored == "zh-Hans" { return true }
            if stored == "en" { return false }
        }
        return Locale.preferredLanguages.first?.lowercased().hasPrefix("zh") == true
    }
}

private enum WidgetDeepLink {
    static func url(_ raw: String) -> URL? {
        URL(string: raw)
    }

    static var radar: URL? { url("macropulse://radar") }
    static var stress: URL? { url("macropulse://stress") }
    static var stressCompare: URL? { url("macropulse://stress/compare") }
    static var alerts: URL? { url("macropulse://alerts") }
    static var calendar: URL? { url("macropulse://calendar") }
    static var brief: URL? { url("macropulse://brief") }
    static let ledger: URL? = url("macropulse://ledger")
    static var curve: URL? { url("macropulse://curve") }
    static var arcade: URL? { url("macropulse://arcade") }
    static var ritual: URL? { url("macropulse://ritual") }
    static var search: URL? { url("macropulse://search") }

    static func asset(_ asset: MacroAssetID) -> URL? {
        url("macropulse://asset/\(asset.shortTicker)")
    }
}

private final class WidgetCompletionBox<Value>: @unchecked Sendable {
    let handler: (Value) -> Void

    init(_ handler: @escaping (Value) -> Void) {
        self.handler = handler
    }
}

public struct MacroPulseWidgetEntry: TimelineEntry, Sendable {
    public let date: Date
    public let snapshot: MarketSnapshot
    public let assessment: RegimeAssessment
    public let isChinese: Bool
    public let themeModeRaw: String?
    public let kzgSignatureEnabled: Bool
    public let triggeredAlertCount: Int
    public let topAlertText: String?
    public let yieldCurve10Y3MBps: Int
    public let yieldCurveIsWarning: Bool
    public let topMover: RankedMover?
    public let streakDays: Int

    public init(
        date: Date,
        snapshot: MarketSnapshot,
        assessment: RegimeAssessment,
        isChinese: Bool,
        themeModeRaw: String? = nil,
        kzgSignatureEnabled: Bool = true,
        triggeredAlertCount: Int = 0,
        topAlertText: String? = nil,
        yieldCurve10Y3MBps: Int = 0,
        yieldCurveIsWarning: Bool = false,
        topMover: RankedMover? = nil,
        streakDays: Int = 0
    ) {
        self.date = date
        self.snapshot = snapshot
        self.assessment = assessment
        self.isChinese = isChinese
        self.themeModeRaw = themeModeRaw
        self.kzgSignatureEnabled = kzgSignatureEnabled
        self.triggeredAlertCount = triggeredAlertCount
        self.topAlertText = topAlertText
        self.yieldCurve10Y3MBps = yieldCurve10Y3MBps
        self.yieldCurveIsWarning = yieldCurveIsWarning
        self.topMover = topMover
        self.streakDays = streakDays
    }
}

public struct MacroPulseTimelineProvider: TimelineProvider {
    public init() {}

    private static func strongestNonYieldMover(in snapshot: MarketSnapshot) -> RankedMover? {
        var bestQuote: AssetQuote? = nil
        var bestAbsMove: Double = -1.0

        for quote in snapshot.quotes {
            guard quote.asset.unit != .percent, quote.change1DPercent.isFinite else { continue }
            let absMove = abs(quote.change1DPercent)
            guard absMove.isFinite else { continue }
            if let currentBest = bestQuote {
                if absMove > bestAbsMove ||
                    (absMove == bestAbsMove && quote.asset.shortTicker < currentBest.asset.shortTicker) {
                    bestQuote = quote
                    bestAbsMove = absMove
                }
            } else {
                bestQuote = quote
                bestAbsMove = absMove
            }
        }

        guard let quote = bestQuote else { return nil }
        let change = quote.change1DPercent
        return RankedMover(
            id: quote.asset.rawValue,
            asset: quote.asset,
            quote: quote,
            metricValue: change,
            formattedMetric: MacroFormatting.signedPercent(change, decimals: 2),
            isPositive: change >= 0.0,
            zScore: 0.0
        )
    }

    private static func makeEntry(
        date: Date,
        snapshot: MarketSnapshot,
        assessment: RegimeAssessment,
        isChinese: Bool,
        themeModeRaw: String?,
        kzgSignatureEnabled: Bool
    ) -> MacroPulseWidgetEntry {
        let triggered = MacroAlertEngine.triggeredAlerts(
            rules: MacroAlertStore.load(),
            snapshot: snapshot,
            assessment: assessment
        )
        let topAlertText: String? = triggered.first.map { alert in
            "\(alert.rule.metric.shortCode) \(alert.formattedCurrent) \(alert.rule.direction.symbol) \(alert.formattedThreshold)"
        }
        let curve = YieldCurveEngine.analyze(snapshot: snapshot)
        let yieldCurve10Y3MBps = MacroFormatting.safeInt(curve.spread10Y3MBps)
        let yieldCurveIsWarning = curve.shape.isWarning
        let topMover = strongestNonYieldMover(in: snapshot)
        let streakDays = max(0, MacroArcadeStore.load().currentStreak)
        return MacroPulseWidgetEntry(
            date: date,
            snapshot: snapshot,
            assessment: assessment,
            isChinese: isChinese,
            themeModeRaw: themeModeRaw,
            kzgSignatureEnabled: kzgSignatureEnabled,
            triggeredAlertCount: triggered.count,
            topAlertText: topAlertText,
            yieldCurve10Y3MBps: yieldCurve10Y3MBps,
            yieldCurveIsWarning: yieldCurveIsWarning,
            topMover: topMover,
            streakDays: streakDays
        )
    }

    public func placeholder(in context: Context) -> MacroPulseWidgetEntry {
        let now = Date()
        let snapshot = SnapshotStore.baselineSnapshot(now: now)
        let assessment = RegimeEngine.evaluate(snapshot: snapshot, now: now)
        return Self.makeEntry(
            date: now,
            snapshot: snapshot,
            assessment: assessment,
            isChinese: WidgetLanguageResolver.isChinese(),
            themeModeRaw: SnapshotStore.loadThemeModeRaw(),
            kzgSignatureEnabled: SnapshotStore.loadKzgSignatureEnabled()
        )
    }

    public func getSnapshot(in context: Context, completion: @escaping (MacroPulseWidgetEntry) -> Void) {
        let now = Date()
        let snapshot = SnapshotStore.loadInitialSnapshot(now: now)
        let assessment = RegimeEngine.evaluate(snapshot: snapshot, now: now)
        let entry = Self.makeEntry(
            date: now,
            snapshot: snapshot,
            assessment: assessment,
            isChinese: WidgetLanguageResolver.isChinese(),
            themeModeRaw: SnapshotStore.loadThemeModeRaw(),
            kzgSignatureEnabled: SnapshotStore.loadKzgSignatureEnabled()
        )
        completion(entry)
    }

    /// Compact 11-asset core set displayed across all 6 widget families (core 8 regime drivers + US3M yield curve + HYG credit + SPX).
    /// Reduces WidgetKit network payloads, JSON decoding, and TLS memory by ~70% inside iOS's 30 MB extension Jetsam budget.
    private static let widgetCoreAssets: [MacroAssetID] = [
        .us10y, .us3m, .hyg, .dxy, .vix, .gold, .wti, .ndx, .sox, .btc, .spx
    ]

    private static func mergedWidgetSnapshot(core: MarketSnapshot, fallback: MarketSnapshot, now: Date) -> MarketSnapshot {
        let coreMap = core.quoteMap
        let fallbackMap = fallback.quoteMap
        let mergedQuotes: [AssetQuote] = MacroAssetID.allCases.map { asset in
            coreMap[asset] ?? fallbackMap[asset] ?? SnapshotStore.baselineQuote(for: asset, now: now)
        }
        let liveCount = mergedQuotes.reduce(0) { $0 + ($1.source.isLive ? 1 : 0) }
        return MarketSnapshot(
            quotes: mergedQuotes,
            updatedAt: core.updatedAt,
            freshness: liveCount > 0 ? core.freshness : fallback.freshness,
            liveCount: liveCount,
            totalCount: mergedQuotes.count
        )
    }

    public func getTimeline(in context: Context, completion: @escaping (Timeline<MacroPulseWidgetEntry>) -> Void) {
        let box = WidgetCompletionBox(completion)
        let isChinese = WidgetLanguageResolver.isChinese()
        let themeModeRaw = SnapshotStore.loadThemeModeRaw()
        let kzgEnabled = SnapshotStore.loadKzgSignatureEnabled()
        let fallback = SnapshotStore.loadInitialSnapshot()

        if context.isPreview {
            let now = Date()
            let entry = Self.makeEntry(
                date: now,
                snapshot: fallback,
                assessment: RegimeEngine.evaluate(snapshot: fallback, now: now),
                isChinese: isChinese,
                themeModeRaw: themeModeRaw,
                kzgSignatureEnabled: kzgEnabled
            )
            let nextUpdate = now.addingTimeInterval(1_800)
            box.handler(Timeline(entries: [entry], policy: .after(nextUpdate)))
            return
        }

        if let cached = SnapshotStore.loadCached(),
           abs(cached.updatedAt.timeIntervalSinceNow) < 900 {
            let now = Date()
            let activeSnapshot = cached.quotes.count >= MacroAssetID.allCases.count
                ? cached
                : Self.mergedWidgetSnapshot(core: cached, fallback: fallback, now: now)
            let entry = Self.makeEntry(
                date: now,
                snapshot: activeSnapshot,
                assessment: RegimeEngine.evaluate(snapshot: activeSnapshot, now: now),
                isChinese: isChinese,
                themeModeRaw: themeModeRaw,
                kzgSignatureEnabled: kzgEnabled
            )
            let nextRefresh = now.addingTimeInterval(1_800)
            box.handler(Timeline(entries: [entry], policy: .after(nextRefresh)))
            return
        }

        Task {
            let service = MacroDataService()
            let coreFresh = await service.fetchLiveSnapshot(
                assets: Self.widgetCoreAssets,
                fallbackSnapshot: fallback,
                maxConcurrent: 2
            )
            let now = Date()
            let merged = Self.mergedWidgetSnapshot(core: coreFresh, fallback: fallback, now: now)
            let entry = Self.makeEntry(
                date: now,
                snapshot: merged,
                assessment: RegimeEngine.evaluate(snapshot: merged, now: now),
                isChinese: isChinese,
                themeModeRaw: themeModeRaw,
                kzgSignatureEnabled: kzgEnabled
            )
            let nextRefresh = now.addingTimeInterval(1_800)
            box.handler(Timeline(entries: [entry], policy: .after(nextRefresh)))
        }
    }
}

public struct MacroPulseWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    let entry: MacroPulseWidgetEntry

    public init(entry: MacroPulseWidgetEntry) {
        self.entry = entry
    }

    private var isLight: Bool {
        if let stored = entry.themeModeRaw {
            if stored == "light" { return true }
            if stored == "dark" { return false }
        }
        return colorScheme == .light
    }

    private var palette: WidgetPalette {
        WidgetTheme.palette(isLight: isLight)
    }

    private var regimeColor: Color {
        palette.regimeColor(entry.assessment.regime)
    }

    private func quote(_ asset: MacroAssetID) -> AssetQuote {
        entry.snapshot.quote(for: asset) ?? SnapshotStore.baselineQuote(for: asset)
    }

    private var curveSpreadColor: Color {
        if entry.yieldCurve10Y3MBps < 0 { return palette.crimson }
        if entry.yieldCurveIsWarning || entry.yieldCurve10Y3MBps < 25 { return palette.champagne }
        return palette.emerald
    }

    private func quadrantCode(_ regime: MacroRegime) -> String {
        switch regime {
        case .expansion: return "Q1"
        case .stagflation: return "Q2"
        case .panicFlush: return "Q3"
        case .reflation: return "Q4"
        }
    }

    private func inlineRegimeWord(_ regime: MacroRegime, isChinese: Bool) -> String {
        switch regime {
        case .expansion: return isChinese ? "扩张" : "EXP"
        case .stagflation: return isChinese ? "滞胀" : "STAG"
        case .panicFlush: return isChinese ? "紧缩" : "STRESS"
        case .reflation: return isChinese ? "再通胀" : "REFL"
        }
    }

    private func signedInt(_ value: Double) -> String {
        let rounded = MacroFormatting.safeInt(value)
        return rounded > 0 ? "+\(rounded)" : "\(rounded)"
    }

    private func compactCurveSpreadText(_ bps: Int) -> String {
        let sign = bps > 0 ? "+" : ""
        return "\(sign)\(bps)bp"
    }

    private func compactPercentText(_ value: Double) -> String {
        guard value.isFinite else { return "--" }
        let normalized = abs(value) < 0.05 ? 0.0 : value
        return MacroFormatting.signedPercent(normalized, decimals: 1)
    }

    @ViewBuilder
    private func deepLink<Content: View>(
        to destination: URL?,
        @ViewBuilder content: () -> Content
    ) -> some View {
        if let destination {
            Link(destination: destination) {
                content()
            }
            .buttonStyle(.plain)
        } else {
            content()
        }
    }

    public var body: some View {
        Group {
            switch family {
            case .accessoryCircular:
                accessoryCircularView
            case .accessoryRectangular:
                accessoryRectangularView
            case .accessoryInline:
                accessoryInlineView
            case .systemSmall:
                smallWidgetView
            case .systemMedium:
                mediumWidgetView
            case .systemLarge:
                largeWidgetView
            default:
                smallWidgetView
            }
        }
    }

    // MARK: - 1. Lock Screen Accessory Circular (Sculptural Chronograph Stress Gauge Ring)

    private var accessoryCircularView: some View {
        let rawStress = entry.assessment.stressScore.isFinite ? entry.assessment.stressScore : 0.0
        let stress = min(max(rawStress, 0.0), 100.0)
        let progress = CGFloat(stress / 100.0)
        let qCode = quadrantCode(entry.assessment.regime)

        return ZStack {
            AccessoryWidgetBackground()

            Circle()
                .trim(from: 0.12, to: 0.88)
                .stroke(Color.primary.opacity(0.24), style: StrokeStyle(lineWidth: 3.4, lineCap: .round))
                .rotationEffect(.degrees(90))
                .padding(3.5)

            Circle()
                .trim(from: 0.12, to: 0.12 + 0.76 * progress)
                .stroke(Color.primary, style: StrokeStyle(lineWidth: 3.6, lineCap: .round))
                .rotationEffect(.degrees(90))
                .padding(3.5)
                .widgetAccentable()

            VStack(spacing: -0.5) {
                Text(qCode)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .widgetAccentable()

                Text("\(MacroFormatting.safeInt(stress, min: 0, max: 100))")
                    .font(.system(size: 15.5, weight: .bold, design: .monospaced))
                    .monospacedDigit()

                Text(entry.isChinese ? "压力" : "STR")
                    .font(.system(size: 6.8, weight: .semibold, design: .monospaced))
                    .opacity(0.76)
            }
            .padding(.top, 1)
        }
        .containerBackground(for: .widget) {
            Color.clear
        }
        .widgetURL(WidgetDeepLink.radar)
    }

    // MARK: - 2. Lock Screen Accessory Rectangular (3-Row Institutional Telemetry Strip)

    private var accessoryRectangularView: some View {
        let tnx = quote(.us10y)
        let vix = quote(.vix)
        let qCode = quadrantCode(entry.assessment.regime)
        let regimeTitle = entry.isChinese ? entry.assessment.regime.shortTagZH : entry.assessment.regime.shortTagEN
        let confPct = MacroFormatting.safeInt(entry.assessment.confidence, min: 0, max: 100)
        let liq = MacroFormatting.safeInt(entry.assessment.liquidityScore, min: 0, max: 100)
        let grw = signedInt(entry.assessment.growthScore)
        let str = MacroFormatting.safeInt(entry.assessment.stressScore, min: 0, max: 100)
        let curveTag = compactCurveSpreadText(entry.yieldCurve10Y3MBps)

        return VStack(alignment: .leading, spacing: 2.5) {
            HStack(spacing: 3) {
                Text("\(qCode) \(regimeTitle)")
                    .font(.system(size: 10.5, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .widgetAccentable()

                if entry.kzgSignatureEnabled {
                    Text("· KZG")
                        .font(.system(size: 8.2, weight: .semibold, design: .monospaced))
                        .opacity(0.82)
                }

                Spacer(minLength: 2)

                Text("\(confPct)%")
                    .font(.system(size: 9.2, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .opacity(0.88)
            }

            HStack(spacing: 5) {
                Text(entry.isChinese ? "流 \(liq)" : "LIQ \(liq)")
                Text("·").opacity(0.5)
                Text(entry.isChinese ? "增 \(grw)" : "GRW \(grw)")
                Text("·").opacity(0.5)
                Text(entry.isChinese ? "压 \(str)" : "STR \(str)")
            }
            .font(.system(size: 9.8, weight: .semibold, design: .monospaced))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.75)

            let safeVix = vix.price.isFinite ? vix.price : MacroAssetID.vix.fallbackPrice
            Text("10Y \(MacroFormatting.price(tnx.price, asset: .us10y)) · VIX \(String(format: "%.1f", safeVix)) · \(curveTag)")
                .font(.system(size: 9.2, weight: .medium, design: .monospaced))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.70)
                .opacity(0.92)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .containerBackground(for: .widget) {
            Color.clear
        }
        .widgetURL(WidgetDeepLink.radar)
    }

    // MARK: - 3. Lock Screen Accessory Inline (Ticker Above Clock)

    private var accessoryInlineView: some View {
        let tnx = quote(.us10y)
        let vix = quote(.vix)
        let safeVix = vix.price.isFinite ? vix.price : MacroAssetID.vix.fallbackPrice
        let qCode = quadrantCode(entry.assessment.regime)
        let shortWord = inlineRegimeWord(entry.assessment.regime, isChinese: entry.isChinese)

        return Text("\(qCode) \(shortWord) · 10Y \(MacroFormatting.price(tnx.price, asset: .us10y)) · VIX \(String(format: "%.1f", safeVix))")
            .font(.system(size: 12, weight: .semibold, design: .monospaced))
            .monospacedDigit()
            .containerBackground(for: .widget) {
                Color.clear
            }
            .widgetURL(WidgetDeepLink.radar)
    }

    // MARK: - 4. Home Screen Small (Engraved Compass + 10Y / VIX / SPX + KZG Mark)

    private var smallWidgetView: some View {
        let tnx = quote(.us10y)
        let vix = quote(.vix)
        let spx = quote(.spx)
        let qCode = quadrantCode(entry.assessment.regime)

        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Circle()
                    .fill(regimeColor)
                    .frame(width: 5.5, height: 5.5)

                Text("MACROPULSE")
                    .font(.system(size: 8.0, weight: .bold, design: .monospaced))
                    .tracking(0.7)
                    .foregroundStyle(palette.champagne)
                    .lineLimit(1)

                Spacer(minLength: 2)

                if entry.triggeredAlertCount > 0 {
                    HStack(spacing: 2.5) {
                        Circle()
                            .fill(palette.crimson)
                            .frame(width: 4.5, height: 4.5)
                        Text("\(entry.triggeredAlertCount)")
                            .font(.system(size: 7.4, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(palette.crimson)
                    }
                    .padding(.horizontal, 4.5)
                    .padding(.vertical, 1.5)
                    .background(
                        Capsule(style: .continuous)
                            .fill(palette.crimson.opacity(palette.isLight ? 0.12 : 0.16))
                            .overlay(
                                Capsule(style: .continuous)
                                    .strokeBorder(palette.crimson.opacity(0.35), lineWidth: 0.5)
                            )
                    )
                } else if entry.kzgSignatureEnabled {
                    kzgMicroHallmark
                } else {
                    Text(entry.snapshot.freshness.isLiveAny ? (entry.isChinese ? "实时" : "LIVE") : (entry.isChinese ? "快照" : "SYNC"))
                        .font(.system(size: 7.2, weight: .semibold, design: .monospaced))
                        .foregroundStyle(entry.snapshot.freshness.isLiveAny ? palette.emerald : palette.textMuted)
                }
            }

            HStack(alignment: .center, spacing: 6) {
                VStack(alignment: .leading, spacing: 2.5) {
                    HStack(spacing: 4) {
                        Text(qCode)
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(regimeColor)
                            .padding(.horizontal, 4.5)
                            .padding(.vertical, 1.5)
                            .background(regimeColor.opacity(palette.isLight ? 0.13 : 0.16), in: Capsule(style: .continuous))

                        Text(entry.isChinese ? entry.assessment.regime.shortTagZH : entry.assessment.regime.shortTagEN)
                            .font(.system(size: 11.8, weight: .semibold))
                            .foregroundStyle(palette.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                    }

                    Text(
                        entry.isChinese
                            ? "流 \(MacroFormatting.safeInt(entry.assessment.liquidityScore, min: 0, max: 100)) · 压 \(MacroFormatting.safeInt(entry.assessment.stressScore, min: 0, max: 100))"
                            : "LIQ \(MacroFormatting.safeInt(entry.assessment.liquidityScore, min: 0, max: 100)) · STR \(MacroFormatting.safeInt(entry.assessment.stressScore, min: 0, max: 100))"
                    )
                    .font(.system(size: 8.4, weight: .medium, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(palette.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                }

                Spacer(minLength: 2)

                miniCompass
                    .frame(width: 30, height: 30)
            }

            Rectangle()
                .fill(palette.hairline)
                .frame(height: 0.5)

            VStack(spacing: 4.5) {
                compactRow(label: "10Y", quote: tnx)
                compactRow(label: "VIX", quote: vix)
                compactRow(label: "SPX", quote: spx)
            }
        }
        .padding(12)
        .containerBackground(for: .widget) {
            widgetBackground(radialCenter: .topTrailing, endRadius: 125)
        }
        .widgetURL(entry.triggeredAlertCount > 0 ? WidgetDeepLink.alerts : WidgetDeepLink.radar)
    }

    // MARK: - 5. Home Screen Medium (Dual-Pane Institutional Deck + Micro-Pills)

    private var mediumWidgetView: some View {
        let benchmarks: [MacroAssetID] = [.us10y, .dxy, .vix, .spx]
        let qCode = quadrantCode(entry.assessment.regime)
        let liq = MacroFormatting.safeInt(entry.assessment.liquidityScore, min: 0, max: 100)
        let grw = signedInt(entry.assessment.growthScore)
        let str = MacroFormatting.safeInt(entry.assessment.stressScore, min: 0, max: 100)

        return HStack(spacing: 11) {
            VStack(alignment: .leading, spacing: 5.5) {
                HStack(spacing: 5) {
                    Text("MACROPULSE")
                        .font(.system(size: 8.4, weight: .bold, design: .monospaced))
                        .tracking(0.8)
                        .foregroundStyle(palette.champagne)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 2)
                    if entry.kzgSignatureEnabled {
                        kzgMicroHallmark
                    }
                }

                HStack {
                    Spacer(minLength: 0)
                    miniCompass
                        .frame(width: 56, height: 56)
                    Spacer(minLength: 0)
                }

                deepLink(to: WidgetDeepLink.ledger) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 4) {
                            Text(qCode)
                                .font(.system(size: 8.4, weight: .bold, design: .monospaced))
                                .foregroundStyle(regimeColor)
                                .padding(.horizontal, 4)
                                .padding(.vertical, 1)
                                .background(regimeColor.opacity(palette.isLight ? 0.13 : 0.16), in: Capsule(style: .continuous))
                            Text(entry.isChinese ? entry.assessment.regime.shortTagZH : entry.assessment.regime.shortTagEN)
                                .font(.system(size: 11.4, weight: .semibold))
                                .foregroundStyle(palette.textPrimary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }

                        Text(
                            entry.isChinese
                                ? "流\(liq) · 增\(grw) · 压\(str)"
                                : "LIQ \(liq) · GRW \(grw) · STR \(str)"
                        )
                        .font(.system(size: 8.2, weight: .medium, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(palette.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Rectangle()
                .fill(palette.hairline)
                .frame(width: 0.5)

            VStack(alignment: .leading, spacing: 4.5) {
                HStack(spacing: 4) {
                    Text(entry.isChinese ? "核心脉搏" : "CORE PULSE")
                        .font(.system(size: 7.8, weight: .semibold, design: .monospaced))
                        .tracking(0.4)
                        .foregroundStyle(palette.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)

                    Spacer(minLength: 2)

                    yieldCurveMicroPill
                }

                ForEach(benchmarks) { asset in
                    deepLink(to: WidgetDeepLink.asset(asset)) {
                        compactRow(label: asset.shortTicker, quote: quote(asset))
                    }
                }

                if entry.topMover != nil || entry.streakDays > 0 {
                    HStack(spacing: 4) {
                        if let mover = entry.topMover {
                            topMoverMicroPill(mover)
                        }

                        Spacer(minLength: 2)

                        if entry.streakDays > 0 {
                            streakMicroPill
                        }
                    }
                    .padding(.top, 0.5)
                }

                HStack(spacing: 4) {
                    Circle()
                        .fill(entry.snapshot.freshness.isLiveAny ? palette.emerald : palette.textMuted)
                        .frame(width: 4.5, height: 4.5)
                    Text(
                        entry.snapshot.freshness.isLiveAny
                            ? (entry.isChinese ? "实时同步" : "LIVE FEED")
                            : (entry.isChinese ? "离线快照" : "SNAPSHOT")
                    )
                    .font(.system(size: 7.2, weight: .semibold, design: .monospaced))
                    .foregroundStyle(palette.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                    Spacer(minLength: 2)
                    Text("\(MacroFormatting.safeInt(entry.assessment.confidence, min: 0, max: 100))% CONF")
                        .font(.system(size: 7.2, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(palette.champagne)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                }
                .padding(.top, 0.5)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 12.5)
        .padding(.vertical, 11.5)
        .containerBackground(for: .widget) {
            widgetBackground(radialCenter: .topLeading, endRadius: 210)
        }
        .widgetURL(WidgetDeepLink.radar)
    }

    // MARK: - 6. Home Screen Large (Full Institutional Command Deck Widget)

    private var largeWidgetView: some View {
        VStack(alignment: .leading, spacing: 5.5) {
            largeHeaderSection

            Rectangle()
                .fill(palette.hairline)
                .frame(height: 0.5)

            largeTriadSection
            largeBreadthSection
            largeMatrixSection
            largeFooterSection
            largeQuickActionsRow
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 11)
        .containerBackground(for: .widget) {
            widgetBackground(radialCenter: .topTrailing, endRadius: 260)
        }
        .widgetURL(WidgetDeepLink.radar)
    }

    private var largeHeaderSection: some View {
        let qCode = quadrantCode(entry.assessment.regime)
        let confPct = MacroFormatting.safeInt(entry.assessment.confidence, min: 0, max: 100)

        return VStack(alignment: .leading, spacing: 4.5) {
            deepLink(to: WidgetDeepLink.radar) {
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2.5) {
                        HStack(spacing: 6) {
                            Text("MACROPULSE")
                                .font(.system(size: 9.0, weight: .bold, design: .monospaced))
                                .tracking(1.0)
                                .foregroundStyle(palette.champagne)
                                .lineLimit(1)

                            if entry.kzgSignatureEnabled {
                                kzgMicroHallmark
                            }

                            Spacer(minLength: 2)

                            HStack(spacing: 3) {
                                Circle()
                                    .fill(entry.snapshot.freshness.isLiveAny ? palette.emerald : palette.textMuted)
                                    .frame(width: 5, height: 5)
                                Text(
                                    entry.snapshot.freshness.isLiveAny
                                        ? (entry.isChinese ? "\(entry.snapshot.totalCount) · 实时" : "\(entry.snapshot.totalCount) · LIVE")
                                        : (entry.isChinese ? "\(entry.snapshot.totalCount) · 快照" : "\(entry.snapshot.totalCount) · SYNC")
                                )
                                .font(.system(size: 7.4, weight: .semibold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(entry.snapshot.freshness.isLiveAny ? palette.emerald : palette.textMuted)
                                .lineLimit(1)
                                .fixedSize()
                            }
                        }

                        Text(entry.isChinese ? entry.assessment.regime.titleZH : entry.assessment.regime.titleEN)
                            .font(.system(size: 16, weight: .semibold, design: .serif))
                            .foregroundStyle(palette.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)

                        HStack(spacing: 5) {
                            Text("\(qCode) · \(confPct)%")
                                .font(.system(size: 8.0, weight: .bold, design: .monospaced))
                                .monospacedDigit()
                                .foregroundStyle(regimeColor)
                                .padding(.horizontal, 5.5)
                                .padding(.vertical, 1.6)
                                .background(regimeColor.opacity(palette.isLight ? 0.13 : 0.16), in: Capsule(style: .continuous))
                                .lineLimit(1)

                            Text(entry.isChinese ? "30日轨迹" : "30D TRAIL")
                                .font(.system(size: 7.6, weight: .semibold, design: .monospaced))
                                .foregroundStyle(palette.champagne)
                                .padding(.horizontal, 5.5)
                                .padding(.vertical, 1.6)
                                .background(palette.champagne.opacity(palette.isLight ? 0.11 : 0.14), in: Capsule(style: .continuous))
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    miniCompass
                        .frame(width: 48, height: 48)
                }
            }

            HStack(spacing: 5) {
                yieldCurveMicroPill

                if let mover = entry.topMover {
                    topMoverMicroPill(mover)
                }

                if entry.streakDays > 0 {
                    streakMicroPill
                }

                Spacer(minLength: 0)
            }
        }
    }

    private var largeTriadSection: some View {
        let safeLiq = entry.assessment.liquidityScore.isFinite ? entry.assessment.liquidityScore : 0.0
        let safeGrw = entry.assessment.growthScore.isFinite ? entry.assessment.growthScore : 0.0
        let safeStr = entry.assessment.stressScore.isFinite ? entry.assessment.stressScore : 0.0

        return HStack(spacing: 0) {
            deepLink(to: WidgetDeepLink.ledger) {
                largeTriadColumn(
                    label: entry.isChinese ? "流动性" : "LIQUIDITY",
                    valueText: "\(MacroFormatting.safeInt(safeLiq, min: 0, max: 100))",
                    progress: min(max(safeLiq / 100.0, 0.0), 1.0),
                    tint: safeLiq >= 50 ? palette.emerald : palette.crimson
                )
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Rectangle()
                .fill(palette.hairline)
                .frame(width: 0.5, height: 30)

            deepLink(to: WidgetDeepLink.ledger) {
                largeTriadColumn(
                    label: entry.isChinese ? "增长动能" : "GROWTH",
                    valueText: signedInt(safeGrw),
                    progress: min(max((safeGrw + 100.0) / 200.0, 0.0), 1.0),
                    tint: safeGrw >= 0 ? palette.emerald : palette.champagne
                )
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Rectangle()
                .fill(palette.hairline)
                .frame(width: 0.5, height: 30)

            deepLink(to: WidgetDeepLink.stressCompare) {
                largeTriadColumn(
                    label: entry.isChinese ? "压力指数" : "STRESS",
                    valueText: "\(MacroFormatting.safeInt(safeStr, min: 0, max: 100))",
                    progress: min(max(safeStr / 100.0, 0.0), 1.0),
                    tint: safeStr >= 60 ? palette.crimson : (safeStr >= 38 ? palette.champagne : palette.emerald)
                )
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var largeBreadthSection: some View {
        let hygQuote = quote(.hyg)
        let spreadBps = entry.yieldCurve10Y3MBps
        let spreadColor = curveSpreadColor
        let hygColor = palette.deltaColor(hygQuote.change1D)

        let curveBreadthValue = entry.assessment.breadthMetrics.first(where: { $0.linkedAsset == .us3m })?.valueText
            ?? compactCurveSpreadText(spreadBps)
        let curveBreadthStatus = entry.assessment.breadthMetrics.first(where: { $0.linkedAsset == .us3m })?.status(isChinese: entry.isChinese)
            ?? (spreadBps < 0 ? (entry.isChinese ? "倒挂" : "Inverted") : (entry.isChinese ? "陡峭" : "Steep"))
        let hygBreadthStatus = entry.assessment.breadthMetrics.first(where: { $0.linkedAsset == .hyg })?.status(isChinese: entry.isChinese)
            ?? MacroFormatting.primaryDelta(for: hygQuote)

        return HStack(spacing: 8) {
            deepLink(to: WidgetDeepLink.curve) {
                HStack(spacing: 4) {
                    Text("10Y-3M")
                        .font(.system(size: 8.0, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.textMuted)
                        .lineLimit(1)
                    Text(curveBreadthValue)
                        .font(.system(size: 9.0, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(spreadColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Text(curveBreadthStatus)
                        .font(.system(size: 7.8, weight: .medium))
                        .foregroundStyle(palette.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Rectangle()
                .fill(palette.hairline)
                .frame(width: 0.5, height: 13)

            deepLink(to: WidgetDeepLink.stressCompare) {
                HStack(spacing: 4) {
                    Text("HYG")
                        .font(.system(size: 8.0, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.textMuted)
                        .lineLimit(1)
                    Text(MacroFormatting.price(hygQuote.price, asset: .hyg, compact: true))
                        .font(.system(size: 9.0, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(palette.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Text(hygBreadthStatus)
                        .font(.system(size: 7.8, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(hygColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 4.5)
        .background(
            RoundedRectangle(cornerRadius: 8.5, style: .continuous)
                .fill(palette.bgElevated)
                .overlay(
                    RoundedRectangle(cornerRadius: 8.5, style: .continuous)
                        .strokeBorder(palette.hairline, lineWidth: 0.5)
                )
        )
    }

    private var largeMatrixSection: some View {
        let matrixAssets: [MacroAssetID] = [.us10y, .dxy, .vix, .gold, .ndx, .btc]

        return LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: 6.5),
                GridItem(.flexible(), spacing: 6.5)
            ],
            spacing: 5
        ) {
            ForEach(matrixAssets) { asset in
                deepLink(to: WidgetDeepLink.asset(asset)) {
                    largeBenchmarkCell(quote: quote(asset))
                }
            }
        }
    }

    @ViewBuilder
    private var largeFooterSection: some View {
        if entry.triggeredAlertCount > 0 {
            let alertBadge = entry.isChinese
                ? "\(entry.triggeredAlertCount) 项预警"
                : "\(entry.triggeredAlertCount) \(entry.triggeredAlertCount == 1 ? "ALERT" : "ALERTS")"
            let alertDetail = entry.topAlertText
                ?? (entry.isChinese ? "宏观监控阈值已触发" : "Macro threshold watch triggered")

            deepLink(to: WidgetDeepLink.alerts) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(palette.crimson)
                        .frame(width: 5.5, height: 5.5)

                    Text(alertBadge)
                        .font(.system(size: 7.8, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(palette.crimson)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(palette.crimson.opacity(palette.isLight ? 0.12 : 0.18), in: Capsule(style: .continuous))
                        .lineLimit(1)
                        .fixedSize()

                    Text(alertDetail)
                        .font(.system(size: 9.0, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(palette.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)

                    Spacer(minLength: 2)

                    Image(systemName: "chevron.right")
                        .font(.system(size: 7.5, weight: .bold))
                        .foregroundStyle(palette.crimson.opacity(0.85))
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 4.0)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(palette.crimson.opacity(palette.isLight ? 0.08 : 0.12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(palette.crimson.opacity(0.32), lineWidth: 0.5)
                        )
                )
            }
        } else if let topDiv = entry.assessment.divergences.first {
            let sevColor = palette.severityColor(topDiv.severity)
            deepLink(to: WidgetDeepLink.calendar) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(sevColor)
                        .frame(width: 5.5, height: 5.5)

                    Text(topDiv.metricTag)
                        .font(.system(size: 8.0, weight: .bold, design: .monospaced))
                        .foregroundStyle(sevColor)
                        .lineLimit(1)

                    Text(entry.isChinese ? topDiv.titleZH : topDiv.titleEN)
                        .font(.system(size: 9.0, weight: .medium))
                        .foregroundStyle(palette.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 4.0)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(sevColor.opacity(palette.isLight ? 0.08 : 0.11))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(sevColor.opacity(0.24), lineWidth: 0.5)
                        )
                )
            }
        } else {
            let lens = entry.assessment.kzgLens(isChinese: entry.isChinese)
            let fallbackText = lens.isEmpty
                ? (entry.isChinese ? entry.assessment.regime.descriptionZH : entry.assessment.regime.descriptionEN)
                : lens
            deepLink(to: WidgetDeepLink.calendar) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(palette.champagne)
                        .frame(width: 5, height: 5)
                    Text(fallbackText)
                        .font(.system(size: 8.8, weight: .medium))
                        .foregroundStyle(palette.textSecondary)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 4.0)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(palette.bgPanel)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(palette.hairline, lineWidth: 0.5)
                        )
                )
            }
        }
    }

    private var largeQuickActionsRow: some View {
        HStack(spacing: 5) {
            widgetQuickActionChip(
                title: entry.isChinese ? "晨间" : "Ritual",
                systemImage: "sun.horizon",
                tint: palette.champagne,
                destination: WidgetDeepLink.ritual
            )
            widgetQuickActionChip(
                title: entry.isChinese ? "竞技" : "Arena",
                systemImage: "trophy",
                tint: palette.champagne,
                destination: WidgetDeepLink.arcade
            )
            widgetQuickActionChip(
                title: entry.isChinese ? "曲线" : "Curve",
                systemImage: "chart.xyaxis.line",
                tint: curveSpreadColor,
                destination: WidgetDeepLink.curve
            )
            widgetQuickActionChip(
                title: entry.isChinese ? "搜索" : "Search",
                systemImage: "magnifyingglass",
                tint: palette.textSecondary,
                destination: WidgetDeepLink.search
            )
        }
    }

    // MARK: - Shared Institutional Subcomponents

    private var yieldCurveMicroPill: some View {
        let tint = curveSpreadColor
        let borderOpacity: Double = entry.yieldCurveIsWarning ? 0.42 : 0.22
        return deepLink(to: WidgetDeepLink.curve) {
            Text("10Y-3M \(compactCurveSpreadText(entry.yieldCurve10Y3MBps))")
                .font(.system(size: 7.4, weight: .bold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.74)
                .padding(.horizontal, 5)
                .padding(.vertical, 1.8)
                .background(
                    Capsule(style: .continuous)
                        .fill(tint.opacity(palette.isLight ? 0.12 : 0.15))
                        .overlay(
                            Capsule(style: .continuous)
                                .strokeBorder(tint.opacity(borderOpacity), lineWidth: 0.5)
                        )
                )
        }
    }

    private func topMoverMicroPill(_ mover: RankedMover) -> some View {
        let tint = palette.deltaColor(mover.metricValue)
        let destination = WidgetDeepLink.asset(mover.asset) ?? WidgetDeepLink.search
        return deepLink(to: destination) {
            HStack(spacing: 3) {
                Circle()
                    .fill(tint)
                    .frame(width: 4, height: 4)
                Text("\(mover.asset.shortTicker) \(compactPercentText(mover.metricValue))")
                    .font(.system(size: 7.4, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(tint)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
            .padding(.horizontal, 5)
            .padding(.vertical, 1.8)
            .background(
                Capsule(style: .continuous)
                    .fill(tint.opacity(palette.isLight ? 0.11 : 0.15))
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(tint.opacity(0.28), lineWidth: 0.5)
                    )
            )
        }
    }

    private var streakMicroPill: some View {
        deepLink(to: WidgetDeepLink.arcade) {
            HStack(spacing: 2) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 6.8, weight: .bold))
                Text(entry.isChinese ? "\(entry.streakDays)天" : "\(entry.streakDays)d")
                    .font(.system(size: 7.4, weight: .bold, design: .monospaced))
                    .monospacedDigit()
                    .lineLimit(1)
                    .fixedSize()
            }
            .foregroundStyle(palette.champagne)
            .padding(.horizontal, 4.8)
            .padding(.vertical, 1.8)
            .background(
                Capsule(style: .continuous)
                    .fill(palette.champagne.opacity(palette.isLight ? 0.12 : 0.16))
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(palette.champagne.opacity(0.32), lineWidth: 0.5)
                    )
            )
        }
    }

    private func widgetQuickActionChip(
        title: String,
        systemImage: String,
        tint: Color,
        destination: URL?
    ) -> some View {
        deepLink(to: destination) {
            HStack(spacing: 3) {
                Image(systemName: systemImage)
                    .font(.system(size: 7.6, weight: .semibold))
                    .foregroundStyle(tint)
                Text(title)
                    .font(.system(size: 7.6, weight: .semibold, design: .monospaced))
                    .foregroundStyle(palette.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 4)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(palette.bgElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(palette.hairline, lineWidth: 0.5)
                    )
            )
            .contentShape(Rectangle())
        }
        .frame(maxWidth: .infinity)
    }

    private var kzgMicroHallmark: some View {
        HStack(spacing: 3) {
            WidgetKZGMaskShape()
                .stroke(palette.champagne, style: StrokeStyle(lineWidth: 0.85, lineCap: .round, lineJoin: .round))
                .frame(width: 9, height: 9)
            Text("KZG")
                .font(.system(size: 7.2, weight: .bold, design: .monospaced))
                .tracking(0.6)
                .foregroundStyle(palette.champagne)
        }
        .padding(.horizontal, 5)
        .padding(.vertical, 1.5)
        .background(
            Capsule(style: .continuous)
                .fill(palette.bgPanel.opacity(0.9))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(palette.champagne.opacity(0.32), lineWidth: 0.5)
                )
        )
    }

    private func largeTriadColumn(
        label: String,
        valueText: String,
        progress: Double,
        tint: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 2.2) {
            Text(label)
                .font(.system(size: 7.4, weight: .semibold, design: .monospaced))
                .tracking(0.5)
                .foregroundStyle(palette.textMuted)
                .lineLimit(1)

            Text(valueText)
                .font(.system(size: 15.5, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(palette.textPrimary)
                .lineLimit(1)

            GeometryReader { geo in
                let safeWidth = geo.size.width.isFinite ? max(geo.size.width, 0.0) : 0.0
                let safeProgress = progress.isFinite ? min(max(progress, 0.0), 1.0) : 0.0
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(palette.bgPanel)
                    Capsule(style: .continuous)
                        .fill(tint)
                        .frame(width: max(safeWidth * CGFloat(safeProgress), 3.0))
                }
            }
            .frame(height: 2.8)
        }
        .padding(.horizontal, 7)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func largeBenchmarkCell(quote: AssetQuote) -> some View {
        HStack(spacing: 4) {
            Text(quote.asset.shortTicker)
                .font(.system(size: 8.6, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.textSecondary)
                .lineLimit(1)

            Spacer(minLength: 2)

            VStack(alignment: .trailing, spacing: 1) {
                Text(MacroFormatting.price(quote.price, asset: quote.asset, compact: true))
                    .font(.system(size: 9.8, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(palette.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Text(MacroFormatting.primaryDelta(for: quote))
                    .font(.system(size: 7.8, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(palette.deltaColor(quote.change1D))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4.0)
        .background(
            RoundedRectangle(cornerRadius: 8.5, style: .continuous)
                .fill(palette.bgElevated)
                .overlay(
                    RoundedRectangle(cornerRadius: 8.5, style: .continuous)
                        .strokeBorder(palette.hairline, lineWidth: 0.5)
                )
        )
    }

    private func compactRow(label: String, quote: AssetQuote) -> some View {
        HStack(spacing: 3) {
            Text(label)
                .font(.system(size: 8.8, weight: .semibold, design: .monospaced))
                .foregroundStyle(palette.textSecondary)
                .frame(width: 32, alignment: .leading)
                .lineLimit(1)

            Spacer(minLength: 2)

            Text(MacroFormatting.price(quote.price, asset: quote.asset, compact: true))
                .font(.system(size: 10.0, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(palette.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.72)

            Text(MacroFormatting.primaryDelta(for: quote))
                .font(.system(size: 8.2, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(palette.deltaColor(quote.change1D))
                .lineLimit(1)
                .minimumScaleFactor(0.70)
        }
    }

    private func widgetBackground(radialCenter: UnitPoint, endRadius: CGFloat) -> some View {
        ZStack {
            palette.bgDeep
            RadialGradient(
                colors: [regimeColor.opacity(palette.isLight ? 0.09 : 0.12), Color.clear],
                center: radialCenter,
                startRadius: 4,
                endRadius: endRadius
            )
            LinearGradient(
                colors: [palette.topSheen, Color.clear],
                startPoint: .top,
                endPoint: .center
            )
        }
    }

    private var miniCompass: some View {
        Canvas { context, size in
            guard size.width.isFinite, size.height.isFinite, size.width > 4, size.height > 4 else {
                return
            }
            let rect = CGRect(origin: .zero, size: size).insetBy(dx: 1, dy: 1)
            guard rect.width > 2, rect.height > 2 else { return }
            let center = CGPoint(x: rect.midX, y: rect.midY)
            let isCompact = min(rect.width, rect.height) < 36
            let outerR = min(rect.width, rect.height) * 0.46
            guard outerR.isFinite, outerR > 0.5 else { return }

            // Engraved circular horological dial
            context.stroke(
                Path(ellipseIn: CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2, height: outerR * 2)),
                with: .color(palette.hairlineStrong),
                lineWidth: 0.65
            )

            if !isCompact {
                let innerR = outerR * 0.56
                context.stroke(
                    Path(ellipseIn: CGRect(x: center.x - innerR, y: center.y - innerR, width: innerR * 2, height: innerR * 2)),
                    with: .color(palette.dialDash),
                    style: StrokeStyle(lineWidth: 0.45, dash: [2, 2.5])
                )
            }

            var h = Path()
            h.move(to: CGPoint(x: center.x - outerR, y: center.y))
            h.addLine(to: CGPoint(x: center.x + outerR, y: center.y))
            context.stroke(h, with: .color(palette.dialCrosshair), lineWidth: 0.5)

            var v = Path()
            v.move(to: CGPoint(x: center.x, y: center.y - outerR))
            v.addLine(to: CGPoint(x: center.x, y: center.y + outerR))
            context.stroke(v, with: .color(palette.dialCrosshair), lineWidth: 0.5)

            let scaleFactor: CGFloat = isCompact ? 0.34 : 0.38
            let trailPoints: [CGPoint] = entry.assessment.trajectory.compactMap { stop in
                guard stop.coordinate.x.isFinite, stop.coordinate.y.isFinite else { return nil }
                let clampedX = min(max(stop.coordinate.x, -1.0), 1.0)
                let clampedY = min(max(stop.coordinate.y, -1.0), 1.0)
                return CGPoint(
                    x: center.x + CGFloat(clampedX) * (rect.width * scaleFactor),
                    y: center.y - CGFloat(clampedY) * (rect.height * scaleFactor)
                )
            }

            if trailPoints.count >= 2 {
                var trail = Path()
                trail.move(to: trailPoints[0])
                for pt in trailPoints.dropFirst() {
                    trail.addLine(to: pt)
                }
                context.stroke(
                    trail,
                    with: .linearGradient(
                        Gradient(colors: [palette.champagne.opacity(0.35), regimeColor.opacity(0.95)]),
                        startPoint: trailPoints[0],
                        endPoint: trailPoints[trailPoints.count - 1]
                    ),
                    style: StrokeStyle(lineWidth: isCompact ? 1.0 : 1.35, lineCap: .round, lineJoin: .round)
                )

                let histCount = max(trailPoints.count - 1, 1)
                for (idx, pt) in trailPoints.dropLast().enumerated() {
                    let frac = Double(idx + 1) / Double(histCount)
                    let dotR: CGFloat = isCompact ? 0.95 : 1.25
                    context.fill(
                        Path(ellipseIn: CGRect(x: pt.x - dotR, y: pt.y - dotR, width: dotR * 2, height: dotR * 2)),
                        with: .color(palette.champagne.opacity(0.30 + frac * 0.50))
                    )
                }
            }

            let rawCoordX = entry.assessment.coordinate.x
            let rawCoordY = entry.assessment.coordinate.y
            let safeCoordX = rawCoordX.isFinite ? min(max(rawCoordX, -1.0), 1.0) : 0.0
            let safeCoordY = rawCoordY.isFinite ? min(max(rawCoordY, -1.0), 1.0) : 0.0
            let px = center.x + CGFloat(safeCoordX) * (rect.width * scaleFactor)
            let py = center.y - CGFloat(safeCoordY) * (rect.height * scaleFactor)

            let haloR: CGFloat = isCompact ? 4.0 : 5.6
            let dotR: CGFloat = isCompact ? 2.0 : 2.8
            let coreR: CGFloat = isCompact ? 0.85 : 1.1

            context.fill(
                Path(ellipseIn: CGRect(x: px - haloR, y: py - haloR, width: haloR * 2, height: haloR * 2)),
                with: .color(regimeColor.opacity(0.26))
            )
            context.fill(
                Path(ellipseIn: CGRect(x: px - dotR, y: py - dotR, width: dotR * 2, height: dotR * 2)),
                with: .color(regimeColor)
            )
            context.fill(
                Path(ellipseIn: CGRect(x: px - coreR, y: py - coreR, width: coreR * 2, height: coreR * 2)),
                with: .color(palette.beaconCore)
            )
        }
    }
}

public struct MacroPulseWidget: Widget {
    public let kind: String = "MacroPulseWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MacroPulseTimelineProvider()) { entry in
            MacroPulseWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("MacroPulse Regime")
        .description("Live 36-benchmark macro regime compass, 8 breadth gauges, and core curves across Lock & Home Screen.")
        .contentMarginsDisabled()
        .supportedFamilies([
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline,
            .systemSmall,
            .systemMedium,
            .systemLarge
        ])
    }
}
