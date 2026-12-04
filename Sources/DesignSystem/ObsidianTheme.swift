import SwiftUI

public enum ObsidianTheme {
    // MARK: - Core Obsidian Surface Hierarchy
    public static let bgDeep = Color(hex: 0x07090D)
    public static let bgElevated = Color(hex: 0x0E1219)
    public static let bgPanel = Color(hex: 0x151B26)
    public static let bgHighlight = Color(hex: 0x1D2534)

    public static let bg0 = bgDeep
    public static let bg1 = bgElevated
    public static let bg2 = bgPanel

    // MARK: - Bloomberg Terminal Semantic Accents
    public static let amber = Color(hex: 0xF5A623)
    public static let gold = Color(hex: 0xFFD166)
    public static let emerald = Color(hex: 0x10B981)
    public static let crimson = Color(hex: 0xEF4444)
    public static let cyan = Color(hex: 0x38BDF8)
    public static let violet = Color(hex: 0xA78BFA)

    // MARK: - High-Contrast Typography Ink
    public static let textPrimary = Color(hex: 0xF4F6FA)
    public static let textSecondary = Color(hex: 0x9AA6B8)
    public static let textMuted = Color(hex: 0x64748B)

    // MARK: - Precision Hairlines & Specular Edge Tokens
    public static let hairline = Color.white.opacity(0.09)
    public static let hairlineStrong = Color.white.opacity(0.16)
    public static let amberHairline = Color(hex: 0xF5A623).opacity(0.38)
    public static let specularTop = Color.white.opacity(0.16)
    public static let specularMid = Color.white.opacity(0.08)
    public static let specularBottom = Color.white.opacity(0.04)
    public static let surfaceSheenTop = Color.white.opacity(0.038)

    public static func regimeColor(_ regime: MacroRegime) -> Color {
        switch regime {
        case .expansion: return emerald
        case .reflation: return amber
        case .stagflation: return cyan
        case .panicFlush: return crimson
        }
    }

    public static func severityColor(_ severity: DivergenceSeverity) -> Color {
        switch severity {
        case .elevated: return crimson
        case .watch: return amber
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
        case .rates: return cyan
        case .fx: return gold
        case .volatility: return crimson
        case .commodities: return amber
        case .equities: return emerald
        case .crypto: return violet
        }
    }

    public static func correlationCellColor(_ r: Double) -> Color {
        let clamped = min(max(r, -1.0), 1.0)
        if abs(clamped) < 0.08 {
            return bgPanel
        }
        let intensity = 0.16 + abs(clamped) * 0.56
        return clamped > 0 ? emerald.opacity(intensity) : crimson.opacity(intensity)
    }

    public static func heatmapTileFill(changePercent: Double, isTightening: Bool = false) -> Color {
        let mag = min(abs(changePercent), 10.0) / 10.0
        if abs(changePercent) < 0.05 {
            return bgPanel
        }
        let alpha = 0.18 + mag * 0.44
        if isTightening {
            return changePercent > 0 ? amber.opacity(alpha) : cyan.opacity(alpha)
        }
        return changePercent > 0 ? emerald.opacity(alpha) : crimson.opacity(alpha)
    }

    public static func heatmapTileBorder(changePercent: Double, isTightening: Bool = false) -> Color {
        let mag = min(abs(changePercent), 10.0) / 10.0
        if abs(changePercent) < 0.05 {
            return hairlineStrong
        }
        let alpha = 0.34 + mag * 0.46
        if isTightening {
            return changePercent > 0 ? amber.opacity(alpha) : cyan.opacity(alpha)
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
        case .obsidianGold: return "彭博黑金"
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
        case .obsidianGold: return ObsidianTheme.bgDeep
        case .editorialIvory: return Color(hex: 0xF6F2E9)
        case .midnightEmerald: return Color(hex: 0x041114)
        }
    }

    public var cardBackground: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.bgElevated
        case .editorialIvory: return Color(hex: 0xEFE9DC)
        case .midnightEmerald: return Color(hex: 0x0A1D21)
        }
    }

    public var panelBackground: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.bgPanel
        case .editorialIvory: return Color(hex: 0xE6DEC9)
        case .midnightEmerald: return Color(hex: 0x102A30)
        }
    }

    public var primaryInk: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.textPrimary
        case .editorialIvory: return Color(hex: 0x14181F)
        case .midnightEmerald: return Color(hex: 0xECFDF5)
        }
    }

    public var secondaryInk: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.textSecondary
        case .editorialIvory: return Color(hex: 0x475569)
        case .midnightEmerald: return Color(hex: 0x94B8B4)
        }
    }

    public var mutedInk: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.textMuted
        case .editorialIvory: return Color(hex: 0x6B7280)
        case .midnightEmerald: return Color(hex: 0x5F8583)
        }
    }

    public var brandAccent: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.gold
        case .editorialIvory: return Color(hex: 0x9A6B26)
        case .midnightEmerald: return Color(hex: 0x2DD4BF)
        }
    }

    public var secondaryAccent: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.amber
        case .editorialIvory: return Color(hex: 0x7C5318)
        case .midnightEmerald: return Color(hex: 0x10B981)
        }
    }

    public var hairline: Color {
        switch self {
        case .obsidianGold: return Color.white.opacity(0.10)
        case .editorialIvory: return Color(hex: 0x14181F).opacity(0.13)
        case .midnightEmerald: return Color(hex: 0x2DD4BF).opacity(0.18)
        }
    }

    public var strongBorder: Color {
        switch self {
        case .obsidianGold: return Color.white.opacity(0.18)
        case .editorialIvory: return Color(hex: 0x14181F).opacity(0.24)
        case .midnightEmerald: return Color(hex: 0x2DD4BF).opacity(0.32)
        }
    }

    public var positiveInk: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.emerald
        case .editorialIvory: return Color(hex: 0x0F7654)
        case .midnightEmerald: return Color(hex: 0x34D399)
        }
    }

    public var negativeInk: Color {
        switch self {
        case .obsidianGold: return ObsidianTheme.crimson
        case .editorialIvory: return Color(hex: 0xB91C1C)
        case .midnightEmerald: return Color(hex: 0xF87171)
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
            case .expansion: return Color(hex: 0x0F7654)
            case .reflation: return Color(hex: 0xB45309)
            case .stagflation: return Color(hex: 0x0369A1)
            case .panicFlush: return Color(hex: 0xB91C1C)
            }
        }
        return ObsidianTheme.regimeColor(regime)
    }

    public func severityColor(_ severity: DivergenceSeverity) -> Color {
        if self == .editorialIvory {
            switch severity {
            case .elevated: return Color(hex: 0xB91C1C)
            case .watch: return Color(hex: 0xB45309)
            case .constructive: return Color(hex: 0x0F7654)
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

public struct ObsidianCardModifier: ViewModifier {
    let padding: CGFloat
    let cornerRadius: CGFloat
    let accentBorder: Color?
    let background: Color

    private var borderGradient: LinearGradient {
        if let accentBorder {
            return LinearGradient(
                colors: [
                    accentBorder,
                    accentBorder.opacity(0.55),
                    accentBorder.opacity(0.24)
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
                        .strokeBorder(borderGradient, lineWidth: accentBorder == nil ? 0.85 : 1.0)
                )
            )
            .shadow(color: Color.black.opacity(0.36), radius: 10, x: 0, y: 5)
    }
}

public extension View {
    func obsidianCard(
        padding: CGFloat = 14,
        cornerRadius: CGFloat = 14,
        accentBorder: Color? = nil,
        background: Color = ObsidianTheme.bgElevated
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

