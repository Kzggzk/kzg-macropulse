import SwiftUI

public enum ObsidianTheme {
    // MARK: - Wave 3 Private Bank Carbon Obsidian Surface Hierarchy
    public static let carbonObsidian = Color(hex: 0x09090B)
    public static let milledGraphite = Color(hex: 0x111216)
    public static let anodizedSlate = Color(hex: 0x181A20)
    public static let brushedTitanium = Color(hex: 0x232630)

    // Backward-compatible semantic surface aliases
    public static let bgDeep = carbonObsidian
    public static let bgElevated = milledGraphite
    public static let bgPanel = anodizedSlate
    public static let bgHighlight = brushedTitanium
    public static let cardSurface = milledGraphite

    public static let bg0 = bgDeep
    public static let bg1 = bgElevated
    public static let bg2 = bgPanel

    // MARK: - Satin Champagne Gold Primary Accent & Restrained Semantic Data Inks
    public static let champagne = Color(hex: 0xDFB66A)
    public static let champagneSoft = Color(hex: 0xC49C54)
    public static let champagneInk = Color(hex: 0x09090B)

    // Single primary accent (zero loud orange-yellow #F5A623 or neon chrome)
    public static let gold = champagne
    public static let amber = champagne

    // Restrained semantic data inks (strictly for market deltas & regimes)
    public static let emerald = Color(hex: 0x2EC486)
    public static let crimson = Color(hex: 0xE55353)
    public static let cyan = Color(hex: 0x6BA3BE)
    public static let violet = Color(hex: 0x9C8FB8)

    // MARK: - Editorial Typography Ink
    public static let textPrimary = Color(hex: 0xF4F4F5)
    public static let textSecondary = Color(hex: 0xA1A1AA)
    public static let textMuted = Color(hex: 0x63636E)

    // MARK: - Whisper Specular Hairlines & Top-Edge Rim Tokens
    public static let hairline = Color.white.opacity(0.07)
    public static let hairlineStrong = Color.white.opacity(0.11)
    public static let champagneHairline = Color(hex: 0xDFB66A).opacity(0.28)
    public static let amberHairline = champagneHairline
    public static let specularTop = Color.white.opacity(0.13)
    public static let specularMid = Color.white.opacity(0.06)
    public static let specularBottom = Color.white.opacity(0.03)
    public static let surfaceSheenTop = Color.white.opacity(0.025)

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
        if abs(delta) < 0.0005 {
            return textSecondary
        }
        return delta > 0 ? emerald : crimson
    }

    public static func categoryAccent(_ category: AssetCategory) -> Color {
        switch category {
        case .rates: return textSecondary
        case .fx: return champagne
        case .volatility: return crimson
        case .commodities: return champagneSoft
        case .equities: return emerald
        case .crypto: return textSecondary
        }
    }

    public static func correlationCellColor(_ r: Double) -> Color {
        let clamped = min(max(r, -1.0), 1.0)
        if abs(clamped) < 0.08 {
            return anodizedSlate
        }
        let intensity = 0.11 + abs(clamped) * 0.34
        return clamped > 0 ? emerald.opacity(intensity) : crimson.opacity(intensity)
    }

    /// Refined dark-tinted translucent wash capped strictly in 14–26% opacity (never garish neon blocks).
    public static func heatmapTileFill(changePercent: Double, isTightening: Bool = false) -> Color {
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
        case .obsidianGold: return ObsidianTheme.carbonObsidian
        case .editorialIvory: return Color(hex: 0xF6F2E9)
        case .midnightEmerald: return Color(hex: 0x071110)
        }
    }

    public var cardBackground: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.milledGraphite
        case .editorialIvory: return Color(hex: 0xEFE9DC)
        case .midnightEmerald: return Color(hex: 0x0D1B19)
        }
    }

    public var panelBackground: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.anodizedSlate
        case .editorialIvory: return Color(hex: 0xE8E0CF)
        case .midnightEmerald: return Color(hex: 0x132623)
        }
    }

    public var primaryInk: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.textPrimary
        case .editorialIvory: return Color(hex: 0x171614)
        case .midnightEmerald: return Color(hex: 0xF0F5F3)
        }
    }

    public var secondaryInk: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.textSecondary
        case .editorialIvory: return Color(hex: 0x52504A)
        case .midnightEmerald: return Color(hex: 0x94ADA8)
        }
    }

    public var mutedInk: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.textMuted
        case .editorialIvory: return Color(hex: 0x7D7970)
        case .midnightEmerald: return Color(hex: 0x5C7671)
        }
    }

    public var brandAccent: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.champagne
        case .editorialIvory: return Color(hex: 0x9A6B2F)
        case .midnightEmerald: return Color(hex: 0x3CD099)
        }
    }

    public var secondaryAccent: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.champagneSoft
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
        case .obsidianGold: return ObsidianTheme.emerald
        case .editorialIvory: return Color(hex: 0x1B7A56)
        case .midnightEmerald: return Color(hex: 0x3CD099)
        }
    }

    public var negativeInk: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.crimson
        case .editorialIvory: return Color(hex: 0xB53838)
        case .midnightEmerald: return Color(hex: 0xE55353)
        }
    }

    public var swatchPrimary: Color { canvasBackground }
    public var swatchAccent: Color { brandAccent }

    public func deltaColor(_ delta: Double) -> Color {
        if abs(delta) < 0.0005 { return secondaryInk }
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
        return ObsidianTheme.regimeColor(regime)
    }

    public func severityColor(_ severity: DivergenceSeverity) -> Color {
        if self == .editorialIvory {
            switch severity {
            case .elevated: return Color(hex: 0xB53838)
            case .watch: return Color(hex: 0x9A6B2F)
            case .constructive: return Color(hex: 0x1B7A56)
            }
        }
        return ObsidianTheme.severityColor(severity)
    }
}

public extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let red = Double((hex >> 16) & 0xFF) / 255.0
        let green = Double((hex >> 8) & 0xFF) / 255.0
        let blue = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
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

// MARK: - Top-Lit Chamfered Specular Card Surface

public struct ObsidianCardModifier: ViewModifier {
    let padding: CGFloat
    let cornerRadius: CGFloat
    let accentBorder: Color?
    let background: Color

    private var borderGradient: LinearGradient {
        if let accentBorder {
            return LinearGradient(
                colors: [
                    accentBorder.opacity(0.62),
                    accentBorder.opacity(0.22),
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
                        .strokeBorder(borderGradient, lineWidth: accentBorder == nil ? 0.5 : 0.65)
                )
            )
            .shadow(color: ObsidianTheme.carbonObsidian.opacity(0.42), radius: 10, x: 0, y: 5)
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
