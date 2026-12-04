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

            VStack(alignment: .leading, spacing: 2) {
                Text(entry.isChinese ? entry.assessment.regime.shortTagZH : entry.assessment.regime.shortTagEN)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(WidgetTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Text(
                    entry.isChinese
                        ? "流动 \(Int(entry.assessment.liquidityScore.rounded())) · 压力 \(Int(entry.assessment.stressScore.rounded()))"
                        : "LIQ \(Int(entry.assessment.liquidityScore.rounded())) · STR \(Int(entry.assessment.stressScore.rounded()))"
                )
                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                .foregroundStyle(regimeColor)
            }

            Spacer(minLength: 2)

            VStack(spacing: 5) {
                compactRow(label: "US10Y", quote: tnx)
                compactRow(label: "VIX", quote: vix)
            }
        }
        .padding(12)
        .containerBackground(for: .widget) {
            WidgetTheme.bgDeep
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
                    .frame(height: 54)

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
            WidgetTheme.bgDeep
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
        HStack(spacing: 4) {
            Text(label)
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(WidgetTheme.textSecondary)
                .frame(width: 36, alignment: .leading)

            Spacer(minLength: 2)

            Text(MacroFormatting.price(quote.price, asset: quote.asset, compact: true))
                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                .foregroundStyle(WidgetTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Text(MacroFormatting.primaryDelta(for: quote))
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .foregroundStyle(WidgetTheme.deltaColor(quote.change1D))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
    }

    private var miniCompass: some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size).insetBy(dx: 1, dy: 1)
            let center = CGPoint(x: rect.midX, y: rect.midY)

            context.fill(Path(roundedRect: rect, cornerRadius: 8), with: .color(WidgetTheme.bgElevated))
            context.stroke(Path(roundedRect: rect, cornerRadius: 8), with: .color(WidgetTheme.hairline), lineWidth: 0.75)

            var h = Path()
            h.move(to: CGPoint(x: rect.minX, y: center.y))
            h.addLine(to: CGPoint(x: rect.maxX, y: center.y))
            context.stroke(h, with: .color(Color.white.opacity(0.18)), lineWidth: 0.6)

            var v = Path()
            v.move(to: CGPoint(x: center.x, y: rect.minY))
            v.addLine(to: CGPoint(x: center.x, y: rect.maxY))
            context.stroke(v, with: .color(Color.white.opacity(0.18)), lineWidth: 0.6)

            let px = center.x + CGFloat(entry.assessment.coordinate.x) * (rect.width * 0.42)
            let py = center.y - CGFloat(entry.assessment.coordinate.y) * (rect.height * 0.42)

            context.fill(
                Path(ellipseIn: CGRect(x: px - 6, y: py - 6, width: 12, height: 12)),
                with: .color(regimeColor.opacity(0.28))
            )
            context.fill(
                Path(ellipseIn: CGRect(x: px - 3, y: py - 3, width: 6, height: 6)),
                with: .color(regimeColor)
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
