import SwiftUI
import UIKit

public enum ObsidianTheme: Sendable {
    // MARK: - Dynamic Swiss Dual-Theme Color Engine (Carbon Obsidian Dark × Museum Ivory Light)

    public static func adaptiveColor(
        darkHex: UInt,
        lightHex: UInt,
        darkAlpha: CGFloat = 1,
        lightAlpha: CGFloat = 1
    ) -> Color {
        Color(uiColor: UIColor { traits in
            let isLight = traits.userInterfaceStyle == .light
            let hex = isLight ? lightHex : darkHex
            let alpha = isLight ? lightAlpha : darkAlpha
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255.0,
                green: CGFloat((hex >> 8) & 0xFF) / 255.0,
                blue: CGFloat(hex & 0xFF) / 255.0,
                alpha: alpha
            )
        })
    }

    // MARK: - Fixed Dark Reference Tokens (for PosterTheme isolation & invariant dark shadows)
    public static let darkCarbonObsidian = Color(hex: 0x09090B)
    public static let darkMilledGraphite = Color(hex: 0x111216)
    public static let darkAnodizedSlate = Color(hex: 0x181A20)
    public static let darkChampagne = Color(hex: 0xDFB66A)
    public static let darkChampagneSoft = Color(hex: 0xC49C54)
    public static let darkTextPrimary = Color(hex: 0xF5F5F7)
    public static let darkTextSecondary = Color(hex: 0xA1A1AA)
    public static let darkTextMuted = Color(hex: 0x63636E)
    public static let darkEmerald = Color(hex: 0x2EC486)
    public static let darkCrimson = Color(hex: 0xE55353)
    public static let darkCyan = Color(hex: 0x5AB4D6)

    // MARK: - Adaptive Surface Hierarchy
    // Dark: Carbon Obsidian (#09090B) -> Milled Graphite (#111216) -> Anodized Slate (#181A20) -> Brushed Titanium (#24262E)
    // Light: Swiss Museum Ivory (#F6F2EA) -> Alabaster Paper (#FFFFFF) -> Warm Parchment (#EFEAE0) -> Sandstone Trim (#E4DDD0)
    public static let carbonObsidian = adaptiveColor(darkHex: 0x09090B, lightHex: 0xF6F2EA)
    public static let milledGraphite = adaptiveColor(darkHex: 0x111216, lightHex: 0xFFFFFF)
    public static let anodizedSlate = adaptiveColor(darkHex: 0x181A20, lightHex: 0xEFEAE0)
    public static let brushedTitanium = adaptiveColor(darkHex: 0x24262E, lightHex: 0xE4DDD0)

    // Backward-compatible semantic surface aliases (identical static instances for equality checks)
    public static let bgDeep = carbonObsidian
    public static let bgElevated = milledGraphite
    public static let bgPanel = anodizedSlate
    public static let bgHighlight = brushedTitanium
    public static let cardSurface = milledGraphite

    public static let bg0 = bgDeep
    public static let bg1 = bgElevated
    public static let bg2 = bgPanel

    // MARK: - Primary Accent (Satin Champagne Gold in Dark × Deep Burnished Bronze-Gold in Light)
    public static let champagne = adaptiveColor(darkHex: 0xDFB66A, lightHex: 0x9A7228)
    public static let champagneSoft = adaptiveColor(darkHex: 0xC49C54, lightHex: 0x7E5B1E)
    public static let champagneInk = adaptiveColor(darkHex: 0x0B0B0D, lightHex: 0xFCFBF8)

    // Single primary accent aliases
    public static let gold = champagne
    public static let amber = champagne

    // Calibrated semantic data inks (WCAG AA/AAA legibility on both Carbon Obsidian and Museum Ivory)
    public static let emerald = adaptiveColor(darkHex: 0x2EC486, lightHex: 0x168356)
    public static let crimson = adaptiveColor(darkHex: 0xE55353, lightHex: 0xC83333)
    public static let cyan = adaptiveColor(darkHex: 0x5AB4D6, lightHex: 0x1D7599)
    public static let violet = adaptiveColor(darkHex: 0x9C8FB8, lightHex: 0x6A5B8C)

    // MARK: - Editorial Typography Ink
    public static let textPrimary = adaptiveColor(darkHex: 0xF5F5F7, lightHex: 0x14151A)
    public static let textSecondary = adaptiveColor(darkHex: 0xA1A1AA, lightHex: 0x50535E)
    public static let textMuted = adaptiveColor(darkHex: 0x63636E, lightHex: 0x858894)

    // MARK: - Whisper Specular Hairlines, Top-Edge Rim & Elevation Shadow Tokens
    public static let hairline = adaptiveColor(
        darkHex: 0xFFFFFF,
        lightHex: 0x14151A,
        darkAlpha: 0.07,
        lightAlpha: 0.08
    )
    public static let hairlineStrong = adaptiveColor(
        darkHex: 0xFFFFFF,
        lightHex: 0x14151A,
        darkAlpha: 0.12,
        lightAlpha: 0.14
    )
    public static let champagneHairline = adaptiveColor(
        darkHex: 0xDFB66A,
        lightHex: 0x9A7228,
        darkAlpha: 0.28,
        lightAlpha: 0.30
    )
    public static let amberHairline = champagneHairline

    public static let specularTop = adaptiveColor(
        darkHex: 0xFFFFFF,
        lightHex: 0x14151A,
        darkAlpha: 0.13,
        lightAlpha: 0.10
    )
    public static let specularMid = adaptiveColor(
        darkHex: 0xFFFFFF,
        lightHex: 0x14151A,
        darkAlpha: 0.06,
        lightAlpha: 0.065
    )
    public static let specularBottom = adaptiveColor(
        darkHex: 0xFFFFFF,
        lightHex: 0x14151A,
        darkAlpha: 0.03,
        lightAlpha: 0.045
    )
    public static let surfaceSheenTop = adaptiveColor(
        darkHex: 0xFFFFFF,
        lightHex: 0xFFFFFF,
        darkAlpha: 0.025,
        lightAlpha: 0.55
    )
    public static let cardShadow = adaptiveColor(
        darkHex: 0x09090B,
        lightHex: 0x14151A,
        darkAlpha: 0.42,
        lightAlpha: 0.075
    )
    public static let chartGridline = adaptiveColor(
        darkHex: 0xFFFFFF,
        lightHex: 0x14151A,
        darkAlpha: 0.08,
        lightAlpha: 0.08
    )

    // MARK: - Horology Spring Motion
    public static var horologySpring: Animation {
        .spring(response: 0.36, dampingFraction: 0.84)
    }

    public static func regimeColor(_ regime: MacroRegime) -> Color {
        switch regime {
        case .expansion: return emerald
        case .reflation: return champagne
        case .stagflation: return cyan
        case .panicFlush: return crimson
        }
    }

    public static func severityColor(_ severity: DivergenceSeverity) -> Color {
        switch severity {
        case .elevated: return crimson
        case .watch: return champagne
        case .constructive: return emerald
        }
    }

    public static func deltaColor(_ delta: Double) -> Color {
        guard delta.isFinite, abs(delta) >= 0.0005 else {
            return textSecondary
        }
        return delta > 0 ? emerald : crimson
    }

    public static func categoryAccent(_ category: AssetCategory) -> Color {
        switch category {
        case .rates: return textSecondary
        case .credit: return violet
        case .fx: return champagne
        case .volatility: return crimson
        case .commodities: return champagneSoft
        case .equities: return emerald
        case .crypto: return cyan
        case .megaCap: return champagne
        }
    }

    /// Adaptive correlation cell wash calibrated for crisp tabular legibility in both Obsidian Dark and Museum Ivory Light.
    public static func correlationCellColor(_ r: Double) -> Color {
        guard r.isFinite else {
            return anodizedSlate
        }
        let clamped = min(max(r, -1.0), 1.0)
        if abs(clamped) < 0.08 {
            return anodizedSlate
        }
        let magnitude = CGFloat(abs(clamped))
        let darkAlpha = 0.11 + magnitude * 0.34
        let lightAlpha = 0.08 + magnitude * 0.22
        if clamped > 0 {
            return adaptiveColor(
                darkHex: 0x2EC486,
                lightHex: 0x168356,
                darkAlpha: darkAlpha,
                lightAlpha: lightAlpha
            )
        }
        return adaptiveColor(
            darkHex: 0xE55353,
            lightHex: 0xC83333,
            darkAlpha: darkAlpha,
            lightAlpha: lightAlpha
        )
    }

    /// Refined translucent wash capped strictly in 14–26% opacity across both themes (never garish neon blocks).
    public static func heatmapTileFill(changePercent: Double, isTightening: Bool = false) -> Color {
        guard changePercent.isFinite else {
            return milledGraphite
        }
        let mag = min(abs(changePercent), 10.0) / 10.0
        if abs(changePercent) < 0.05 {
            return milledGraphite
        }
        let alpha = 0.14 + mag * 0.12
        if isTightening {
            return changePercent > 0 ? champagne.opacity(alpha) : cyan.opacity(alpha)
        }
        return changePercent > 0 ? emerald.opacity(alpha) : crimson.opacity(alpha)
    }

    public static func heatmapTileBorder(changePercent: Double, isTightening: Bool = false) -> Color {
        guard changePercent.isFinite else {
            return hairline
        }
        let mag = min(abs(changePercent), 10.0) / 10.0
        if abs(changePercent) < 0.05 {
            return hairline
        }
        let alpha = 0.18 + mag * 0.16
        if isTightening {
            return changePercent > 0 ? champagne.opacity(alpha) : cyan.opacity(alpha)
        }
        return changePercent > 0 ? emerald.opacity(alpha) : crimson.opacity(alpha)
    }
}

// MARK: - Next-Level Editorial Chart & Display Typography System

public enum ObsidianTypography: Sendable {
    /// Swiss Private-Bank × Financial Times serif masthead title.
    public static var mastheadTitle: Font {
        .system(size: 22, weight: .semibold, design: .serif)
    }

    /// Secondary editorial serif section heading.
    public static var editorialSubhead: Font {
        .system(size: 16, weight: .semibold, design: .serif)
    }

    /// Large tabular horological numeral for primary price / regime KPIs.
    public static var heroMetric: Font {
        .system(size: 30, weight: .semibold, design: .monospaced)
    }

    /// Crisp monospaced axis tick numerals for Swift Charts & Compass plots.
    public static var chartAxis: Font {
        .system(size: 9.5, weight: .medium, design: .monospaced)
    }

    /// High-contrast monospaced callout readout for scrubbers & ±1σ band overlays.
    public static var chartCallout: Font {
        .system(size: 11.5, weight: .semibold, design: .monospaced)
    }

    /// Tracked all-caps private-bank monograph eyebrow label.
    public static var monographEyebrow: Font {
        .system(size: 9.5, weight: .semibold, design: .monospaced)
    }

    /// Clean editorial prose contrasting crisp `.default` readability against `.serif` titles and `.monospaced` telemetry.
    public static var editorialBody: Font {
        .system(size: 13.5, weight: .regular, design: .default)
    }
}

// MARK: - KZG / 口罩哥 Swiss Horological Monograph Seal

private struct KZGMaskContourShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        var p = Path()
        // Architectural protective mask shield silhouette (clean chamfered bridge + tapered lower V)
        p.move(to: CGPoint(x: w * 0.18, y: h * 0.36))
        p.addLine(to: CGPoint(x: w * 0.50, y: h * 0.24))
        p.addLine(to: CGPoint(x: w * 0.82, y: h * 0.36))
        p.addLine(to: CGPoint(x: w * 0.78, y: h * 0.66))
        p.addLine(to: CGPoint(x: w * 0.50, y: h * 0.82))
        p.addLine(to: CGPoint(x: w * 0.22, y: h * 0.66))
        p.closeSubpath()

        // Delicate horological side tension straps
        p.move(to: CGPoint(x: w * 0.05, y: h * 0.44))
        p.addLine(to: CGPoint(x: w * 0.18, y: h * 0.40))
        p.move(to: CGPoint(x: w * 0.07, y: h * 0.60))
        p.addLine(to: CGPoint(x: w * 0.21, y: h * 0.62))

        p.move(to: CGPoint(x: w * 0.95, y: h * 0.44))
        p.addLine(to: CGPoint(x: w * 0.82, y: h * 0.40))
        p.move(to: CGPoint(x: w * 0.93, y: h * 0.60))
        p.addLine(to: CGPoint(x: w * 0.79, y: h * 0.62))

        // Inner center nose-bridge seam & precision horizontal pleat
        p.move(to: CGPoint(x: w * 0.50, y: h * 0.27))
        p.addLine(to: CGPoint(x: w * 0.50, y: h * 0.79))
        p.move(to: CGPoint(x: w * 0.29, y: h * 0.52))
        p.addLine(to: CGPoint(x: w * 0.71, y: h * 0.52))
        return p
    }
}

/// Ultra-tasteful Swiss horological KZG / 口罩哥 private-bank signature seal.
/// Renders either as a compact masthead hallmark or a full Geneva-seal editorial colophon.
@MainActor
public struct KZGMonographSeal: View {
    public let compact: Bool
    public let isChinese: Bool
    private let accentOverride: Color?
    private let inkOverride: Color?
    private let surfaceOverride: Color?
    private let hairlineOverride: Color?

    public init(
        compact: Bool = false,
        isChinese: Bool = false,
        accentColor: Color? = nil,
        inkColor: Color? = nil,
        surfaceColor: Color? = nil,
        hairlineColor: Color? = nil
    ) {
        self.compact = compact
        self.isChinese = isChinese
        self.accentOverride = accentColor
        self.inkOverride = inkColor
        self.surfaceOverride = surfaceColor
        self.hairlineOverride = hairlineColor
    }

    private var accent: Color { accentOverride ?? ObsidianTheme.champagne }
    private var ink: Color { inkOverride ?? ObsidianTheme.textPrimary }
    private var secondaryInk: Color { inkOverride?.opacity(0.68) ?? ObsidianTheme.textSecondary }
    private var surface: Color { surfaceOverride ?? ObsidianTheme.anodizedSlate }
    private var border: Color { hairlineOverride ?? ObsidianTheme.champagneHairline }

    public var body: some View {
        Group {
            if compact {
                compactBadge
            } else {
                fullMonographSeal
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(isChinese ? "KZG 口罩哥宏观实验室徽章" : "KZG Macro Desk Monograph Seal")
    }

    private var compactBadge: some View {
        HStack(spacing: 5) {
            ZStack {
                Circle()
                    .strokeBorder(accent.opacity(0.42), lineWidth: 0.6)
                KZGMaskContourShape()
                    .stroke(accent, style: StrokeStyle(lineWidth: 0.9, lineCap: .round, lineJoin: .round))
                    .padding(2.6)
            }
            .frame(width: 15, height: 15)

            Rectangle()
                .fill(border)
                .frame(width: 0.5, height: 9)

            Text("KZG")
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .tracking(1.1)
                .foregroundStyle(accent)

            Text(isChinese ? "宏观实验室" : "DESK")
                .font(.system(size: 7.5, weight: .semibold, design: .monospaced))
                .tracking(isChinese ? 0.3 : 0.8)
                .foregroundStyle(secondaryInk)
                .lineLimit(1)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule(style: .continuous)
                .fill(surface.opacity(0.92))
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(border, lineWidth: 0.6)
                )
        )
    }

    private var fullMonographSeal: some View {
        HStack(spacing: 10) {
            // Engraved Swiss Geneva-style watchmaker medallion
            ZStack {
                Circle()
                    .strokeBorder(accent.opacity(0.55), lineWidth: 0.75)
                Circle()
                    .stroke(
                        accent.opacity(0.28),
                        style: StrokeStyle(lineWidth: 0.5, dash: [1.5, 2.0])
                    )
                    .padding(2.5)
                KZGMaskContourShape()
                    .stroke(accent, style: StrokeStyle(lineWidth: 1.05, lineCap: .round, lineJoin: .round))
                    .padding(5.5)
            }
            .frame(width: 28, height: 28)

            Rectangle()
                .fill(border)
                .frame(width: 0.5, height: 22)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text("KZG")
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .tracking(1.6)
                        .foregroundStyle(accent)

                    Text("·")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(accent.opacity(0.75))

                    Text(isChinese ? "口罩哥宏观实验室" : "KZG MACRO DESK")
                        .font(.system(size: 9.5, weight: .semibold, design: isChinese ? .default : .monospaced))
                        .tracking(isChinese ? 0.6 : 1.0)
                        .foregroundStyle(ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }

                Text(isChinese ? "独立宏观量化研究 · 瑞士精工版式" : "SWISS MONOGRAPH TELEMETRY · EDITION 1.06")
                    .font(.system(size: 7.5, weight: .medium, design: .monospaced))
                    .tracking(isChinese ? 0.3 : 0.7)
                    .foregroundStyle(secondaryInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(surface.opacity(0.88))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(border, lineWidth: 0.65)
                )
        )
    }
}

// MARK: - Morning Brief Poster Themes (Fixed Invariant Editorial Papers)

public enum PosterTheme: String, CaseIterable, Identifiable, Codable, Hashable, Sendable {
    case obsidianGold
    case editorialIvory
    case midnightEmerald

    public var id: String { rawValue }

    public var titleEN: String {
        switch self {
        case .obsidianGold: return "Obsidian Gold"
        case .editorialIvory: return "Editorial Ivory"
        case .midnightEmerald: return "Midnight Emerald"
        }
    }

    public var titleZH: String {
        switch self {
        case .obsidianGold: return "黑曜香槟"
        case .editorialIvory: return "瑞士白纸"
        case .midnightEmerald: return "深海翡翠"
        }
    }

    public func title(isChinese: Bool) -> String {
        isChinese ? titleZH : titleEN
    }

    public var isLightPaper: Bool {
        self == .editorialIvory
    }

    public var canvasBackground: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.darkCarbonObsidian
        case .editorialIvory: return Color(hex: 0xF6F2E9)
        case .midnightEmerald: return Color(hex: 0x071110)
        }
    }

    public var cardBackground: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.darkMilledGraphite
        case .editorialIvory: return Color(hex: 0xEFE9DC)
        case .midnightEmerald: return Color(hex: 0x0D1B19)
        }
    }

    public var panelBackground: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.darkAnodizedSlate
        case .editorialIvory: return Color(hex: 0xE8E0CF)
        case .midnightEmerald: return Color(hex: 0x132623)
        }
    }

    public var primaryInk: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.darkTextPrimary
        case .editorialIvory: return Color(hex: 0x171614)
        case .midnightEmerald: return Color(hex: 0xF0F5F3)
        }
    }

    public var secondaryInk: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.darkTextSecondary
        case .editorialIvory: return Color(hex: 0x52504A)
        case .midnightEmerald: return Color(hex: 0x94ADA8)
        }
    }

    public var mutedInk: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.darkTextMuted
        case .editorialIvory: return Color(hex: 0x7D7970)
        case .midnightEmerald: return Color(hex: 0x5C7671)
        }
    }

    public var brandAccent: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.darkChampagne
        case .editorialIvory: return Color(hex: 0x9A6B2F)
        case .midnightEmerald: return Color(hex: 0x3CD099)
        }
    }

    public var secondaryAccent: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.darkChampagneSoft
        case .editorialIvory: return Color(hex: 0x7A5322)
        case .midnightEmerald: return Color(hex: 0xDFB66A)
        }
    }

    public var hairline: Color {
        switch self {
        case .obsidianGold: return Color.white.opacity(0.08)
        case .editorialIvory: return Color(hex: 0x171614).opacity(0.12)
        case .midnightEmerald: return Color(hex: 0x3CD099).opacity(0.15)
        }
    }

    public var strongBorder: Color {
        switch self {
        case .obsidianGold: return Color.white.opacity(0.15)
        case .editorialIvory: return Color(hex: 0x171614).opacity(0.24)
        case .midnightEmerald: return Color(hex: 0x3CD099).opacity(0.28)
        }
    }

    public var positiveInk: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.darkEmerald
        case .editorialIvory: return Color(hex: 0x1B7A56)
        case .midnightEmerald: return Color(hex: 0x3CD099)
        }
    }

    public var negativeInk: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.darkCrimson
        case .editorialIvory: return Color(hex: 0xB53838)
        case .midnightEmerald: return Color(hex: 0xE55353)
        }
    }

    public var swatchPrimary: Color { canvasBackground }
    public var swatchAccent: Color { brandAccent }

    public func deltaColor(_ delta: Double) -> Color {
        guard delta.isFinite, abs(delta) >= 0.0005 else { return secondaryInk }
        return delta > 0 ? positiveInk : negativeInk
    }

    public func regimeColor(_ regime: MacroRegime) -> Color {
        if self == .editorialIvory {
            switch regime {
            case .expansion: return Color(hex: 0x1B7A56)
            case .reflation: return Color(hex: 0x9A6B2F)
            case .stagflation: return Color(hex: 0x2F6680)
            case .panicFlush: return Color(hex: 0xB53838)
            }
        }
        switch regime {
        case .expansion: return ObsidianTheme.darkEmerald
        case .reflation: return ObsidianTheme.darkChampagne
        case .stagflation: return ObsidianTheme.darkCyan
        case .panicFlush: return ObsidianTheme.darkCrimson
        }
    }

    public func severityColor(_ severity: DivergenceSeverity) -> Color {
        if self == .editorialIvory {
            switch severity {
            case .elevated: return Color(hex: 0xB53838)
            case .watch: return Color(hex: 0x9A6B2F)
            case .constructive: return Color(hex: 0x1B7A56)
            }
        }
        switch severity {
        case .elevated: return ObsidianTheme.darkCrimson
        case .watch: return ObsidianTheme.darkChampagne
        case .constructive: return ObsidianTheme.darkEmerald
        }
    }
}

public extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let red = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8) & 0xFF) / 255.0
        let blue = Double(hex & 0xFF) / 255.0
        let safeAlpha = alpha.isFinite ? min(max(alpha, 0.0), 1.0) : 1.0
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: safeAlpha)
    }
}

// MARK: - Reusable 0.5pt Whisper Specular Hairline Divider

public struct HairlineDivider: View {
    public enum Axis: Sendable {
        case horizontal
        case vertical
    }

    let axis: Axis
    let color: Color

    public init(axis: Axis = .horizontal, color: Color = ObsidianTheme.hairline) {
        self.axis = axis
        self.color = color
    }

    public var body: some View {
        Rectangle()
            .fill(color)
            .frame(
                width: axis == .vertical ? 0.5 : nil,
                height: axis == .horizontal ? 0.5 : nil
            )
    }
}

// MARK: - Top-Lit Chamfered Specular Card Surface (Dark Obsidian × Museum Alabaster Elevation)

public struct ObsidianCardModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    let padding: CGFloat
    let cornerRadius: CGFloat
    let accentBorder: Color?
    let background: Color

    private var isLight: Bool {
        colorScheme == .light
    }

    private var borderGradient: LinearGradient {
        if let accentBorder {
            return LinearGradient(
                colors: [
                    accentBorder.opacity(isLight ? 0.54 : 0.62),
                    accentBorder.opacity(isLight ? 0.22 : 0.22),
                    ObsidianTheme.specularBottom
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        return LinearGradient(
            colors: [
                ObsidianTheme.specularTop,
                ObsidianTheme.specularMid,
                ObsidianTheme.specularBottom
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    public func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(background)
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [ObsidianTheme.surfaceSheenTop, Color.clear],
                                startPoint: .top,
                                endPoint: .center
                            )
                        )
                }
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(
                            borderGradient,
                            lineWidth: accentBorder == nil ? (isLight ? 0.65 : 0.5) : 0.7
                        )
                )
            )
            .shadow(
                color: ObsidianTheme.cardShadow,
                radius: isLight ? 14 : 10,
                x: 0,
                y: 5
            )
            .shadow(
                color: isLight ? Color(hex: 0x14151A).opacity(0.03) : Color.clear,
                radius: 2,
                x: 0,
                y: 1
            )
    }
}

public extension View {
    func obsidianCard(
        padding: CGFloat = 16,
        cornerRadius: CGFloat = 20,
        accentBorder: Color? = nil,
        background: Color = ObsidianTheme.milledGraphite
    ) -> some View {
        modifier(ObsidianCardModifier(
            padding: padding,
            cornerRadius: cornerRadius,
            accentBorder: accentBorder,
            background: background
        ))
    }
}

/// Tactile button style for terminal pills and filter chips that uses crisp micro-scaling
/// without iOS `.plain` opacity dimming (preserving WCAG-AAA contrast immediately on tap).
public struct NoDimPillButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: - Luxury Horological Motion System (v1.04)

public enum ObsidianMotion: Sendable {
    /// Crisp mechanical escapement detent for pills, toggles, faders & interactive chips.
    public static var horologySnap: Animation {
        .spring(response: 0.32, dampingFraction: 0.84, blendDuration: 0.08)
    }

    /// Measured architectural reveal for expandable drawers, analog panels & encyclopedia sheets.
    public static var cardReveal: Animation {
        .spring(response: 0.44, dampingFraction: 0.88, blendDuration: 0.10)
    }

    /// Serene slow horological breathing oscillation for live Radar compass beacons & status halos.
    public static var radarBreathing: Animation {
        .easeInOut(duration: 2.8).repeatForever(autoreverses: true)
    }

    /// Smooth tabular numeral roll paired with `.contentTransition(.numericText())`.
    public static var numericRoll: Animation {
        .spring(response: 0.28, dampingFraction: 0.92)
    }

    /// Buoyant tactile spring for Morning Ritual check-in completion & correct Macro Arcade answers.
    public static let celebrationSpring: Animation = .spring(response: 0.42, dampingFraction: 0.68)
}

/// Subtle concentric breathing halo for the live Radar Compass beacon & active status indicators.
/// Automatically stays serene when Accessibility Reduce Motion is enabled or during `-UITestMode` runs.
@MainActor
public struct HorologicalPulseHalo: View {
    public let color: Color
    public let size: CGFloat
    public let isActive: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @State private var isBreathing: Bool = false

    public init(
        color: Color = ObsidianTheme.champagne,
        size: CGFloat = 28,
        isActive: Bool = true
    ) {
        self.color = color
        self.size = max(size, 8)
        self.isActive = isActive
    }

    private var shouldAnimate: Bool {
        isActive && !reduceMotion && !ProcessInfo.processInfo.arguments.contains("-UITestMode")
    }

    private var isLight: Bool {
        colorScheme == .light
    }

    public var body: some View {
        ZStack {
            // Soft outer horological atmosphere wash
            Circle()
                .fill(
                    color.opacity(
                        isLight
                            ? (isBreathing ? 0.15 : 0.07)
                            : (isBreathing ? 0.19 : 0.08)
                    )
                )
                .scaleEffect(isBreathing ? 1.24 : 0.92)

            // Outer concentric escapement pulse ring
            Circle()
                .strokeBorder(
                    color.opacity(
                        isLight
                            ? (isBreathing ? 0.36 : 0.18)
                            : (isBreathing ? 0.44 : 0.22)
                    ),
                    lineWidth: 0.75
                )
                .scaleEffect(isBreathing ? 1.28 : 0.95)

            // Calibrated inner horological hairline ring
            Circle()
                .strokeBorder(
                    color.opacity(
                        isLight
                            ? (isBreathing ? 0.48 : 0.30)
                            : (isBreathing ? 0.56 : 0.34)
                    ),
                    lineWidth: 0.65
                )
                .padding(size * 0.16)
                .scaleEffect(isBreathing ? 1.06 : 0.97)
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            syncBreathingState()
        }
        .onChange(of: shouldAnimate) { _, _ in
            syncBreathingState()
        }
    }

    private func syncBreathingState() {
        if shouldAnimate {
            withAnimation(ObsidianMotion.radarBreathing) {
                isBreathing = true
            }
        } else {
            withAnimation(.easeOut(duration: 0.15)) {
                isBreathing = false
            }
        }
    }
}
