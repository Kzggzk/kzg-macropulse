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

    public init(
        date: Date,
        snapshot: MarketSnapshot,
        assessment: RegimeAssessment,
        isChinese: Bool,
        themeModeRaw: String? = nil,
        kzgSignatureEnabled: Bool = true,
        triggeredAlertCount: Int = 0,
        topAlertText: String? = nil
    ) {
        self.date = date
        self.snapshot = snapshot
        self.assessment = assessment
        self.isChinese = isChinese
        self.themeModeRaw = themeModeRaw
        self.kzgSignatureEnabled = kzgSignatureEnabled
        self.triggeredAlertCount = triggeredAlertCount
        self.topAlertText = topAlertText
    }
}

public struct MacroPulseTimelineProvider: TimelineProvider {
    public init() {}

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
        return MacroPulseWidgetEntry(
            date: date,
            snapshot: snapshot,
            assessment: assessment,
            isChinese: isChinese,
            themeModeRaw: themeModeRaw,
            kzgSignatureEnabled: kzgSignatureEnabled,
            triggeredAlertCount: triggered.count,
            topAlertText: topAlertText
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

        Task {
            let service = MacroDataService()
            let fresh = await service.fetchLiveSnapshot(fallbackSnapshot: fallback)
            let now = Date()
            let entry = Self.makeEntry(
                date: now,
                snapshot: fresh,
                assessment: RegimeEngine.evaluate(snapshot: fresh, now: now),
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

    private var curveSpreadBps: Double {
        let y10 = quote(.us10y).price
        let y3m = quote(.us3m).price
        return (y10 - y3m) * 100.0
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
        let rounded = Int(value.rounded())
        return rounded > 0 ? "+\(rounded)" : "\(rounded)"
    }

    private func compactCurveSpreadText(_ bps: Double) -> String {
        let rounded = Int(bps.rounded())
        let sign = rounded > 0 ? "+" : ""
        return "\(sign)\(rounded)bp"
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
        let stress = min(max(entry.assessment.stressScore, 0.0), 100.0)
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

                Text("\(Int(stress.rounded()))")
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
        let confPct = Int(entry.assessment.confidence.rounded())
        let liq = Int(entry.assessment.liquidityScore.rounded())
        let grw = signedInt(entry.assessment.growthScore)
        let str = Int(entry.assessment.stressScore.rounded())
        let curveTag = compactCurveSpreadText(curveSpreadBps)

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

            Text("10Y \(MacroFormatting.price(tnx.price, asset: .us10y)) · VIX \(String(format: "%.1f", vix.price)) · \(curveTag)")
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
        let qCode = quadrantCode(entry.assessment.regime)
        let shortWord = inlineRegimeWord(entry.assessment.regime, isChinese: entry.isChinese)

        return Text("\(qCode) \(shortWord) · 10Y \(MacroFormatting.price(tnx.price, asset: .us10y)) · VIX \(String(format: "%.1f", vix.price))")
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
                            ? "流 \(Int(entry.assessment.liquidityScore.rounded())) · 压 \(Int(entry.assessment.stressScore.rounded()))"
                            : "LIQ \(Int(entry.assessment.liquidityScore.rounded())) · STR \(Int(entry.assessment.stressScore.rounded()))"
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

    // MARK: - 5. Home Screen Medium (Dual-Pane Institutional Deck + 10Y-3M Curve Pill)

    private var mediumWidgetView: some View {
        let benchmarks: [MacroAssetID] = [.us10y, .dxy, .vix, .spx]
        let qCode = quadrantCode(entry.assessment.regime)
        let liq = Int(entry.assessment.liquidityScore.rounded())
        let grw = signedInt(entry.assessment.growthScore)
        let str = Int(entry.assessment.stressScore.rounded())
        let spreadBps = curveSpreadBps
        let spreadColor: Color = spreadBps < 0 ? palette.crimson : (spreadBps < 25 ? palette.champagne : palette.emerald)

        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Text("MACROPULSE")
                        .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                        .tracking(0.9)
                        .foregroundStyle(palette.champagne)
                        .lineLimit(1)
                    Spacer(minLength: 2)
                    if entry.kzgSignatureEnabled {
                        kzgMicroHallmark
                    }
                }

                HStack {
                    Spacer(minLength: 0)
                    miniCompass
                        .frame(width: 58, height: 58)
                    Spacer(minLength: 0)
                }

                deepLink(to: WidgetDeepLink.ledger) {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 4) {
                            Text(qCode)
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(regimeColor)
                                .padding(.horizontal, 4)
                                .padding(.vertical, 1)
                                .background(regimeColor.opacity(palette.isLight ? 0.13 : 0.16), in: Capsule(style: .continuous))
                            Text(entry.isChinese ? entry.assessment.regime.shortTagZH : entry.assessment.regime.shortTagEN)
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(palette.textPrimary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }

                        Text(
                            entry.isChinese
                                ? "流\(liq) · 增\(grw) · 压\(str)"
                                : "LIQ \(liq) · GRW \(grw) · STR \(str)"
                        )
                        .font(.system(size: 8.4, weight: .medium, design: .monospaced))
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

            VStack(alignment: .leading, spacing: 5.5) {
                HStack(spacing: 4) {
                    Text(entry.isChinese ? "核心脉搏" : "CORE PULSE")
                        .font(.system(size: 8.0, weight: .semibold, design: .monospaced))
                        .tracking(0.5)
                        .foregroundStyle(palette.textMuted)
                        .lineLimit(1)

                    Spacer(minLength: 2)

                    Text("10Y-3M \(compactCurveSpreadText(spreadBps))")
                        .font(.system(size: 7.6, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(spreadColor)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(spreadColor.opacity(palette.isLight ? 0.12 : 0.15), in: Capsule(style: .continuous))
                        .lineLimit(1)
                }

                ForEach(benchmarks) { asset in
                    deepLink(to: WidgetDeepLink.asset(asset)) {
                        compactRow(label: asset.shortTicker, quote: quote(asset))
                    }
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
                    .font(.system(size: 7.4, weight: .semibold, design: .monospaced))
                    .foregroundStyle(palette.textMuted)
                    Spacer()
                    Text("\(Int(entry.assessment.confidence.rounded()))% CONF")
                        .font(.system(size: 7.4, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(palette.champagne)
                }
                .padding(.top, 1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(13)
        .containerBackground(for: .widget) {
            widgetBackground(radialCenter: .topLeading, endRadius: 210)
        }
        .widgetURL(WidgetDeepLink.radar)
    }

    // MARK: - 6. Home Screen Large (Full Institutional Command Deck Widget)

    private var largeWidgetView: some View {
        VStack(alignment: .leading, spacing: 9) {
            largeHeaderSection

            Rectangle()
                .fill(palette.hairline)
                .frame(height: 0.5)

            largeTriadSection
            largeBreadthSection
            largeMatrixSection
            largeFooterSection
        }
        .padding(14)
        .containerBackground(for: .widget) {
            widgetBackground(radialCenter: .topTrailing, endRadius: 260)
        }
        .widgetURL(WidgetDeepLink.radar)
    }

    private var largeHeaderSection: some View {
        let qCode = quadrantCode(entry.assessment.regime)
        let confPct = Int(entry.assessment.confidence.rounded())

        return deepLink(to: WidgetDeepLink.radar) {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text("MACROPULSE")
                            .font(.system(size: 9.2, weight: .bold, design: .monospaced))
                            .tracking(1.1)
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
                            .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(entry.snapshot.freshness.isLiveAny ? palette.emerald : palette.textMuted)
                            .lineLimit(1)
                            .fixedSize()
                        }
                    }

                    Text(entry.isChinese ? entry.assessment.regime.titleZH : entry.assessment.regime.titleEN)
                        .font(.system(size: 17, weight: .semibold, design: .serif))
                        .foregroundStyle(palette.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    HStack(spacing: 5) {
                        Text("\(qCode) · \(confPct)%")
                            .font(.system(size: 8.4, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(regimeColor)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(regimeColor.opacity(palette.isLight ? 0.13 : 0.16), in: Capsule(style: .continuous))

                        Text(entry.isChinese ? "30日轨迹" : "30D TRAIL")
                            .font(.system(size: 8.0, weight: .semibold, design: .monospaced))
                            .foregroundStyle(palette.champagne)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(palette.champagne.opacity(palette.isLight ? 0.11 : 0.14), in: Capsule(style: .continuous))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                miniCompass
                    .frame(width: 60, height: 60)
            }
        }
    }

    private var largeTriadSection: some View {
        HStack(spacing: 0) {
            deepLink(to: WidgetDeepLink.ledger) {
                largeTriadColumn(
                    label: entry.isChinese ? "流动性" : "LIQUIDITY",
                    valueText: "\(Int(entry.assessment.liquidityScore.rounded()))",
                    progress: min(max(entry.assessment.liquidityScore / 100.0, 0.0), 1.0),
                    tint: entry.assessment.liquidityScore >= 50 ? palette.emerald : palette.crimson
                )
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Rectangle()
                .fill(palette.hairline)
                .frame(width: 0.5, height: 34)

            deepLink(to: WidgetDeepLink.ledger) {
                largeTriadColumn(
                    label: entry.isChinese ? "增长动能" : "GROWTH",
                    valueText: signedInt(entry.assessment.growthScore),
                    progress: min(max((entry.assessment.growthScore + 100.0) / 200.0, 0.0), 1.0),
                    tint: entry.assessment.growthScore >= 0 ? palette.emerald : palette.champagne
                )
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Rectangle()
                .fill(palette.hairline)
                .frame(width: 0.5, height: 34)

            deepLink(to: WidgetDeepLink.stressCompare) {
                largeTriadColumn(
                    label: entry.isChinese ? "压力指数" : "STRESS",
                    valueText: "\(Int(entry.assessment.stressScore.rounded()))",
                    progress: min(max(entry.assessment.stressScore / 100.0, 0.0), 1.0),
                    tint: entry.assessment.stressScore >= 60 ? palette.crimson : (entry.assessment.stressScore >= 38 ? palette.champagne : palette.emerald)
                )
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var largeBreadthSection: some View {
        let hygQuote = quote(.hyg)
        let spreadBps = curveSpreadBps
        let spreadColor: Color = spreadBps < 0 ? palette.crimson : (spreadBps < 25 ? palette.champagne : palette.emerald)
        let hygColor = palette.deltaColor(hygQuote.change1D)

        let curveBreadthValue = entry.assessment.breadthMetrics.first(where: { $0.linkedAsset == .us3m })?.valueText
            ?? compactCurveSpreadText(spreadBps)
        let curveBreadthStatus = entry.assessment.breadthMetrics.first(where: { $0.linkedAsset == .us3m })?.status(isChinese: entry.isChinese)
            ?? (spreadBps < 0 ? (entry.isChinese ? "倒挂" : "Inverted") : (entry.isChinese ? "陡峭" : "Steep"))
        let hygBreadthStatus = entry.assessment.breadthMetrics.first(where: { $0.linkedAsset == .hyg })?.status(isChinese: entry.isChinese)
            ?? MacroFormatting.primaryDelta(for: hygQuote)

        return deepLink(to: WidgetDeepLink.stressCompare) {
            HStack(spacing: 8) {
                HStack(spacing: 4) {
                    Text("10Y-3M")
                        .font(.system(size: 8.2, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.textMuted)
                    Text(curveBreadthValue)
                        .font(.system(size: 9.2, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(spreadColor)
                    Text(curveBreadthStatus)
                        .font(.system(size: 8.0, weight: .medium))
                        .foregroundStyle(palette.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Rectangle()
                    .fill(palette.hairline)
                    .frame(width: 0.5, height: 14)

                HStack(spacing: 4) {
                    Text("HYG")
                        .font(.system(size: 8.2, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.textMuted)
                    Text(MacroFormatting.price(hygQuote.price, asset: .hyg, compact: true))
                        .font(.system(size: 9.2, weight: .bold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(palette.textPrimary)
                    Text(hygBreadthStatus)
                        .font(.system(size: 8.0, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(hygColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(palette.bgElevated)
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .strokeBorder(palette.hairline, lineWidth: 0.5)
                    )
            )
        }
    }

    private var largeMatrixSection: some View {
        let matrixAssets: [MacroAssetID] = [.us10y, .dxy, .vix, .gold, .ndx, .btc]

        return LazyVGrid(
            columns: [
                GridItem(.flexible(), spacing: 7),
                GridItem(.flexible(), spacing: 7)
            ],
            spacing: 6.5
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
                .padding(.vertical, 5.5)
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
                        .font(.system(size: 9.2, weight: .medium))
                        .foregroundStyle(palette.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 5.5)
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
                        .font(.system(size: 9.0, weight: .medium))
                        .foregroundStyle(palette.textSecondary)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 5.5)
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

    // MARK: - Shared Institutional Subcomponents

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
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.system(size: 7.6, weight: .semibold, design: .monospaced))
                .tracking(0.5)
                .foregroundStyle(palette.textMuted)
                .lineLimit(1)

            Text(valueText)
                .font(.system(size: 16.5, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(palette.textPrimary)
                .lineLimit(1)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(palette.bgPanel)
                    Capsule(style: .continuous)
                        .fill(tint)
                        .frame(width: max(geo.size.width * CGFloat(progress), 3.0))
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
                .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.textSecondary)
                .lineLimit(1)

            Spacer(minLength: 2)

            VStack(alignment: .trailing, spacing: 1) {
                Text(MacroFormatting.price(quote.price, asset: quote.asset, compact: true))
                    .font(.system(size: 10.2, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(palette.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Text(MacroFormatting.primaryDelta(for: quote))
                    .font(.system(size: 8.0, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(palette.deltaColor(quote.change1D))
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5.5)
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
            let rect = CGRect(origin: .zero, size: size).insetBy(dx: 1, dy: 1)
            let center = CGPoint(x: rect.midX, y: rect.midY)
            let isCompact = min(rect.width, rect.height) < 36
            let outerR = min(rect.width, rect.height) * 0.46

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

            let px = center.x + CGFloat(entry.assessment.coordinate.x) * (rect.width * scaleFactor)
            let py = center.y - CGFloat(entry.assessment.coordinate.y) * (rect.height * scaleFactor)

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
        .description("Live 24-benchmark macro regime compass, 8 breadth gauges, and core curves across Lock & Home Screen.")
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
