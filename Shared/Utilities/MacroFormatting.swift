import Foundation

public enum MacroFormatting: Sendable {
    public static func price(_ value: Double, asset: MacroAssetID, compact: Bool = false) -> String {
        guard value.isFinite else { return "--" }
        switch asset {
        case .us10y:
            return String(format: "%.2f%%", value)
        case .dxy, .vix:
            return String(format: "%.2f", value)
        case .wti:
            return "$" + grouped(value, decimals: 2)
        case .gold:
            return "$" + grouped(value, decimals: compact ? 0 : 1)
        case .btc:
            return "$" + grouped(value, decimals: compact ? 0 : 2)
        case .ndx, .sox, .spx:
            return grouped(value, decimals: compact ? 0 : 2)
        case .hstech:
            return "HK$" + grouped(value, decimals: 2)
        }
    }

    public static func signedPercent(_ value: Double, decimals: Int = 2) -> String {
        guard value.isFinite else { return "--" }
        let rounded = abs(value) < 0.0005 ? 0.0 : value
        let sign = rounded > 0 ? "+" : ""
        return "\(sign)\(String(format: "%.\(decimals)f%%", rounded))"
    }

    public static func signedBps(_ bps: Double, decimals: Int = 1) -> String {
        guard bps.isFinite else { return "--" }
        let rounded = abs(bps) < 0.05 ? 0.0 : bps
        let sign = rounded > 0 ? "+" : ""
        return "\(sign)\(String(format: "%.\(decimals)f", rounded)) bps"
    }

    /// Uses bps for Treasury yields (`^TNX`) and percentage for all other asset classes.
    public static func primaryDelta(for quote: AssetQuote) -> String {
        if quote.asset == .us10y {
            return signedBps(quote.change1DBps, decimals: 1)
        }
        return signedPercent(quote.change1DPercent, decimals: 2)
    }

    public static func relativeAge(from date: Date, now: Date = Date(), isChinese: Bool) -> String {
        let elapsed = max(0, Int(now.timeIntervalSince(date)))
        if elapsed < 15 {
            return isChinese ? "刚刚" : "Just now"
        } else if elapsed < 60 {
            return isChinese ? "\(elapsed)秒前" : "\(elapsed)s ago"
        } else if elapsed < 3_600 {
            let minutes = elapsed / 60
            return isChinese ? "\(minutes)分钟前" : "\(minutes)m ago"
        } else if elapsed < 86_400 {
            let hours = elapsed / 3_600
            return isChinese ? "\(hours)小时前" : "\(hours)h ago"
        } else {
            let days = elapsed / 86_400
            return isChinese ? "\(days)天前" : "\(days)d ago"
        }
    }

    public static func countdownString(to target: Date, now: Date = Date(), isChinese: Bool) -> String {
        let remaining = Int(target.timeIntervalSince(now))
        if remaining <= 0 {
            return isChinese ? "正在公布" : "LIVE NOW"
        }
        let days = remaining / 86_400
        let hours = (remaining % 86_400) / 3_600
        let minutes = (remaining % 3_600) / 60
        let seconds = remaining % 60

        if days > 0 {
            return String(format: "%dd %02dh %02dm", days, hours, minutes)
        }
        return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }

    public static func localizedShortDate(_ date: Date, isChinese: Bool) -> String {
        let locale = Locale(identifier: isChinese ? "zh_Hans" : "en_US")
        return date.formatted(
            Date.FormatStyle(locale: locale)
                .month(.abbreviated)
                .day()
        )
    }

    public static func localizedFullDate(_ date: Date, isChinese: Bool) -> String {
        let locale = Locale(identifier: isChinese ? "zh_Hans" : "en_US")
        return date.formatted(
            Date.FormatStyle(locale: locale)
                .year()
                .month(.abbreviated)
                .day()
        )
    }

    public static func localizedDateTime(_ date: Date, isChinese: Bool) -> String {
        let locale = Locale(identifier: isChinese ? "zh_Hans" : "en_US")
        let tz = TimeZone.current.abbreviation() ?? "LOCAL"
        let formatted = date.formatted(
            Date.FormatStyle(locale: locale)
                .month(.abbreviated)
                .day()
                .hour(.twoDigits(amPM: .omitted))
                .minute(.twoDigits)
        )
        return "\(formatted) \(tz)"
    }

    public static func grouped(_ value: Double, decimals: Int) -> String {
        let style = FloatingPointFormatStyle<Double>.number
            .locale(Locale(identifier: "en_US_POSIX"))
            .grouping(.automatic)
            .precision(.fractionLength(decimals))
        return value.formatted(style)
    }
}
