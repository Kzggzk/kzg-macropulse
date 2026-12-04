import SwiftUI
import WidgetKit

private enum WidgetTheme {
    static let bgDeep = Color(red: 0x07 / 255.0, green: 0x09 / 255.0, blue: 0x0D / 255.0)
    static let bgElevated = Color(red: 0x0E / 255.0, green: 0x12 / 255.0, blue: 0x19 / 255.0)
    static let bgPanel = Color(red: 0x15 / 255.0, green: 0x1B / 255.0, blue: 0x26 / 255.0)

    static let amber = Color(red: 0xF5 / 255.0, green: 0xA6 / 255.0, blue: 0x23 / 255.0)
    static let gold = Color(red: 0xFF / 255.0, green: 0xD1 / 255.0, blue: 0x66 / 255.0)
    static let emerald = Color(red: 0x10 / 255.0, green: 0xB9 / 255.0, blue: 0x81 / 255.0)
    static let crimson = Color(red: 0xEF / 255.0, green: 0x44 / 255.0, blue: 0x44 / 255.0)
    static let cyan = Color(red: 0x38 / 255.0, green: 0xBD / 255.0, blue: 0xF8 / 255.0)

    static let textPrimary = Color(red: 0xF4 / 255.0, green: 0xF6 / 255.0, blue: 0xFA / 255.0)
    static let textSecondary = Color(red: 0x9A / 255.0, green: 0xA6 / 255.0, blue: 0xB8 / 255.0)
    static let textMuted = Color(red: 0x64 / 255.0, green: 0x74 / 255.0, blue: 0x8B / 255.0)
    static let hairline = Color.white.opacity(0.11)

    static func regimeColor(_ regime: MacroRegime) -> Color {
        switch regime {
        case .expansion: return emerald
        case .reflation: return amber
        case .stagflation: return cyan
        case .panicFlush: return crimson
        }
    }

    static func deltaColor(_ value: Double) -> Color {
        if abs(value) < 0.0005 { return textSecondary }
        return value > 0 ? emerald : crimson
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

    public init(date: Date, snapshot: MarketSnapshot, assessment: RegimeAssessment, isChinese: Bool) {
        self.date = date
        self.snapshot = snapshot
        self.assessment = assessment
        self.isChinese = isChinese
    }
}

public struct MacroPulseTimelineProvider: TimelineProvider {
    public init() {}

    public func placeholder(in context: Context) -> MacroPulseWidgetEntry {
        let now = Date()
        let snapshot = SnapshotStore.baselineSnapshot(now: now)
        let assessment = RegimeEngine.evaluate(snapshot: snapshot, now: now)
        return MacroPulseWidgetEntry(
            date: now,
            snapshot: snapshot,
            assessment: assessment,
            isChinese: WidgetLanguageResolver.isChinese()
        )
    }

    public func getSnapshot(in context: Context, completion: @escaping (MacroPulseWidgetEntry) -> Void) {
        let now = Date()
        let snapshot = SnapshotStore.loadInitialSnapshot(now: now)
        let assessment = RegimeEngine.evaluate(snapshot: snapshot, now: now)
        let entry = MacroPulseWidgetEntry(
            date: now,
            snapshot: snapshot,
            assessment: assessment,
            isChinese: WidgetLanguageResolver.isChinese()
        )
        completion(entry)
    }

    public func getTimeline(in context: Context, completion: @escaping (Timeline<MacroPulseWidgetEntry>) -> Void) {
        let box = WidgetCompletionBox(completion)
        let isChinese = WidgetLanguageResolver.isChinese()
        let fallback = SnapshotStore.loadInitialSnapshot()

        if context.isPreview {
            let now = Date()
            let entry = MacroPulseWidgetEntry(
                date: now,
                snapshot: fallback,
                assessment: RegimeEngine.evaluate(snapshot: fallback, now: now),
                isChinese: isChinese
            )
            let nextUpdate = now.addingTimeInterval(1_800)
            box.handler(Timeline(entries: [entry], policy: .after(nextUpdate)))
            return
        }

        Task {
            let service = MacroDataService()
            let fresh = await service.fetchLiveSnapshot(fallbackSnapshot: fallback)
            let now = Date()
            let entry = MacroPulseWidgetEntry(
                date: now,
                snapshot: fresh,
                assessment: RegimeEngine.evaluate(snapshot: fresh, now: now),
                isChinese: isChinese
            )
            let nextRefresh = now.addingTimeInterval(1_800)
            box.handler(Timeline(entries: [entry], policy: .after(nextRefresh)))
        }
    }
}

public struct MacroPulseWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: MacroPulseWidgetEntry

    public init(entry: MacroPulseWidgetEntry) {
        self.entry = entry
    }

    private var regimeColor: Color {
        WidgetTheme.regimeColor(entry.assessment.regime)
    }

    private func quote(_ asset: MacroAssetID) -> AssetQuote {
        entry.snapshot.quote(for: asset) ?? SnapshotStore.baselineQuote(for: asset)
    }

    public var body: some View {
        Group {
            switch family {
            case .systemSmall:
                smallWidgetView
            case .systemMedium:
                mediumWidgetView
            case .accessoryRectangular:
                accessoryRectangularView
            case .accessoryCircular:
                accessoryCircularView
            default:
                smallWidgetView
            }
        }
        .widgetURL(URL(string: "macropulse://radar"))
    }

    // MARK: - Home Screen Small

    private var smallWidgetView: some View {
        let tnx = quote(.us10y)
        let vix = quote(.vix)

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 5) {
                Circle()
                    .fill(regimeColor)
                    .frame(width: 7, height: 7)
                Text("MACROPULSE")
                    .font(.system(size: 9, weight: .heavy, design: .monospaced))
                    .foregroundStyle(WidgetTheme.gold)
                Spacer()
                Text(entry.snapshot.freshness.isLiveAny ? (entry.isChinese ? "实时" : "LIVE") : (entry.isChinese ? "快照" : "SYNC"))
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundStyle(entry.snapshot.freshness.isLiveAny ? WidgetTheme.emerald : WidgetTheme.textMuted)
            }

            HStack(alignment: .center, spacing: 6) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.isChinese ? entry.assessment.regime.shortTagZH : entry.assessment.regime.shortTagEN)
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundStyle(WidgetTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    Text(
                        entry.isChinese
                            ? "流动 \(Int(entry.assessment.liquidityScore.rounded())) · 压力 \(Int(entry.assessment.stressScore.rounded()))"
                            : "LIQ \(Int(entry.assessment.liquidityScore.rounded())) · STR \(Int(entry.assessment.stressScore.rounded()))"
                    )
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .foregroundStyle(regimeColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                }

                Spacer(minLength: 2)

                miniCompass
                    .frame(width: 28, height: 28)
            }

            Spacer(minLength: 2)

            VStack(spacing: 5) {
                compactRow(label: "US10Y", quote: tnx)
                compactRow(label: "VIX", quote: vix)
            }
        }
        .padding(12)
        .containerBackground(for: .widget) {
            ZStack {
                WidgetTheme.bgDeep
                RadialGradient(
                    colors: [regimeColor.opacity(0.18), Color.clear],
                    center: .topTrailing,
                    startRadius: 4,
                    endRadius: 120
                )
                LinearGradient(
                    colors: [Color.white.opacity(0.05), Color.clear],
                    startPoint: .top,
                    endPoint: .center
                )
            }
        }
    }

    // MARK: - Home Screen Medium

    private var mediumWidgetView: some View {
        let benchmarks: [MacroAssetID] = [.us10y, .dxy, .vix, .spx]

        return HStack(spacing: 12) {
            // Left Regime Compass & Triad
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 5) {
                    RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                        .fill(WidgetTheme.amber)
                        .frame(width: 3, height: 11)
                    Text("MACROPULSE")
                        .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                        .foregroundStyle(WidgetTheme.gold)
                }

                miniCompass
                    .frame(height: 56)

                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.isChinese ? entry.assessment.regime.shortTagZH : entry.assessment.regime.shortTagEN)
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(regimeColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text(
                        entry.isChinese
                            ? "流动 \(Int(entry.assessment.liquidityScore.rounded())) · 增长 \(String(format: "%+.0f", entry.assessment.growthScore))"
                            : "LIQ \(Int(entry.assessment.liquidityScore.rounded())) · GRW \(String(format: "%+.0f", entry.assessment.growthScore))"
                    )
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .foregroundStyle(WidgetTheme.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Rectangle()
                .fill(WidgetTheme.hairline)
                .frame(width: 0.75)

            // Right 4 Key Benchmarks
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(entry.isChinese ? "核心脉搏" : "CORE PULSE")
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(WidgetTheme.textMuted)
                    Spacer()
                    Text(
                        entry.snapshot.freshness.isLiveAny
                            ? (entry.isChinese ? "实时" : "LIVE")
                            : (entry.isChinese ? "缓存" : "CACHE")
                    )
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundStyle(entry.snapshot.freshness.isLiveAny ? WidgetTheme.emerald : WidgetTheme.textMuted)
                }

                ForEach(benchmarks) { asset in
                    compactRow(label: asset.shortTicker, quote: quote(asset))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(13)
        .containerBackground(for: .widget) {
            ZStack {
                WidgetTheme.bgDeep
                RadialGradient(
                    colors: [regimeColor.opacity(0.16), Color.clear],
                    center: .topLeading,
                    startRadius: 6,
                    endRadius: 200
                )
                LinearGradient(
                    colors: [Color.white.opacity(0.045), Color.clear],
                    startPoint: .top,
                    endPoint: .center
                )
            }
        }
    }

    // MARK: - Lock Screen Accessory Rectangular

    private var accessoryRectangularView: some View {
        let tnx = quote(.us10y)
        let vix = quote(.vix)
        let spx = quote(.spx)

        return VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                Text("MACROPULSE")
                    .font(.system(size: 9, weight: .heavy, design: .monospaced))
                    .widgetAccentable()
                Text("·")
                Text(entry.isChinese ? entry.assessment.regime.shortTagZH : entry.assessment.regime.shortTagEN)
                    .font(.system(size: 9, weight: .bold))
                    .lineLimit(1)
            }
            Text("10Y \(MacroFormatting.price(tnx.price, asset: .us10y))  VIX \(MacroFormatting.price(vix.price, asset: .vix))")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text("SPX \(MacroFormatting.price(spx.price, asset: .spx, compact: true)) (\(MacroFormatting.primaryDelta(for: spx)))")
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .containerBackground(for: .widget) {
            Color.clear
        }
    }

    // MARK: - Lock Screen Accessory Circular

    private var accessoryCircularView: some View {
        let score = min(max(entry.assessment.liquidityScore, 0.0), 100.0)
        return Gauge(value: score, in: 0...100) {
            Text(entry.isChinese ? "流" : "LIQ")
                .font(.system(size: 8, weight: .bold, design: .monospaced))
        } currentValueLabel: {
            Text("\(Int(score.rounded()))")
                .font(.system(size: 14, weight: .bold, design: .monospaced))
        }
        .gaugeStyle(.accessoryCircular)
        .widgetAccentable()
        .containerBackground(for: .widget) {
            Color.clear
        }
    }

    // MARK: - Shared Helpers

    private func compactRow(label: String, quote: AssetQuote) -> some View {
        HStack(spacing: 3) {
            Text(label)
                .font(.system(size: 9.2, weight: .bold, design: .monospaced))
                .foregroundStyle(WidgetTheme.textSecondary)
                .frame(width: 34, alignment: .leading)
                .lineLimit(1)

            Spacer(minLength: 2)

            Text(MacroFormatting.price(quote.price, asset: quote.asset, compact: true))
                .font(.system(size: 10.2, weight: .bold, design: .monospaced))
                .foregroundStyle(WidgetTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.72)

            Text(MacroFormatting.primaryDelta(for: quote))
                .font(.system(size: 8.4, weight: .bold, design: .monospaced))
                .foregroundStyle(WidgetTheme.deltaColor(quote.change1D))
                .lineLimit(1)
                .minimumScaleFactor(0.70)
        }
    }

    private var miniCompass: some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size).insetBy(dx: 1, dy: 1)
            let center = CGPoint(x: rect.midX, y: rect.midY)
            let isCompact = min(rect.width, rect.height) < 34
            let cornerR: CGFloat = isCompact ? 6 : 8

            let borderPath = Path(roundedRect: rect, cornerRadius: cornerR)
            context.fill(borderPath, with: .color(WidgetTheme.bgElevated))
            context.stroke(
                borderPath,
                with: .linearGradient(
                    Gradient(colors: [Color.white.opacity(0.20), WidgetTheme.hairline]),
                    startPoint: CGPoint(x: rect.midX, y: rect.minY),
                    endPoint: CGPoint(x: rect.midX, y: rect.maxY)
                ),
                lineWidth: 0.75
            )

            // Subtle horological radar ring on medium dial
            if !isCompact {
                let ringR = min(rect.width, rect.height) * 0.36
                context.stroke(
                    Path(ellipseIn: CGRect(x: center.x - ringR, y: center.y - ringR, width: ringR * 2, height: ringR * 2)),
                    with: .color(Color.white.opacity(0.08)),
                    style: StrokeStyle(lineWidth: 0.55, dash: [2, 2.5])
                )
            }

            var h = Path()
            h.move(to: CGPoint(x: rect.minX, y: center.y))
            h.addLine(to: CGPoint(x: rect.maxX, y: center.y))
            context.stroke(h, with: .color(Color.white.opacity(0.16)), lineWidth: 0.55)

            var v = Path()
            v.move(to: CGPoint(x: center.x, y: rect.minY))
            v.addLine(to: CGPoint(x: center.x, y: rect.maxY))
            context.stroke(v, with: .color(Color.white.opacity(0.16)), lineWidth: 0.55)

            let scaleFactor: CGFloat = isCompact ? 0.34 : 0.38
            let trailPoints: [CGPoint] = entry.assessment.trajectory.map { stop in
                CGPoint(
                    x: center.x + CGFloat(stop.coordinate.x) * (rect.width * scaleFactor),
                    y: center.y - CGFloat(stop.coordinate.y) * (rect.height * scaleFactor)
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
                        Gradient(colors: [WidgetTheme.gold.opacity(0.32), regimeColor.opacity(0.95)]),
                        startPoint: trailPoints[0],
                        endPoint: trailPoints[trailPoints.count - 1]
                    ),
                    style: StrokeStyle(lineWidth: isCompact ? 1.0 : 1.35, lineCap: .round, lineJoin: .round)
                )

                let histCount = max(trailPoints.count - 1, 1)
                for (idx, pt) in trailPoints.dropLast().enumerated() {
                    let frac = Double(idx + 1) / Double(histCount)
                    let dotR: CGFloat = isCompact ? 1.0 : 1.35
                    context.fill(
                        Path(ellipseIn: CGRect(x: pt.x - dotR, y: pt.y - dotR, width: dotR * 2, height: dotR * 2)),
                        with: .color(WidgetTheme.gold.opacity(0.28 + frac * 0.52))
                    )
                }
            }

            let px = center.x + CGFloat(entry.assessment.coordinate.x) * (rect.width * scaleFactor)
            let py = center.y - CGFloat(entry.assessment.coordinate.y) * (rect.height * scaleFactor)

            let haloR: CGFloat = isCompact ? 4.2 : 6.0
            let dotR: CGFloat = isCompact ? 2.1 : 3.0
            let coreR: CGFloat = isCompact ? 0.85 : 1.2

            context.fill(
                Path(ellipseIn: CGRect(x: px - haloR, y: py - haloR, width: haloR * 2, height: haloR * 2)),
                with: .color(regimeColor.opacity(0.30))
            )
            context.fill(
                Path(ellipseIn: CGRect(x: px - dotR, y: py - dotR, width: dotR * 2, height: dotR * 2)),
                with: .color(regimeColor)
            )
            context.fill(
                Path(ellipseIn: CGRect(x: px - coreR, y: py - coreR, width: coreR * 2, height: coreR * 2)),
                with: .color(Color.white.opacity(0.90))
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
        .description("Live cross-asset macro regime compass and core benchmarks (US10Y, DXY, VIX, SPX).")
        .contentMarginsDisabled()
        .supportedFamilies([
            .systemSmall,
            .systemMedium,
            .accessoryRectangular,
            .accessoryCircular
        ])
    }
}
