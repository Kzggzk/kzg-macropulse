import SwiftUI

public enum ObsidianTheme {
    // MARK: - Core Obsidian Surface Hierarchy
    public static let bgDeep = Color(hex: 0x07090D)
    public static let bgElevated = Color(hex: 0x0E1219)
    public static let bgPanel = Color(hex: 0x151B26)
    public static let bgHighlight = Color(hex: 0x1D2534)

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
