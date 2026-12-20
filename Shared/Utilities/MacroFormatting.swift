import Foundation

public enum MacroFormatting: Sendable {
    public static func price(_ value: Double, asset: MacroAssetID, compact: Bool = false) -> String {
        guard value.isFinite else { return "--" }
        switch asset {
        case .us10y, .us3m, .us5y, .us30y:
            return String(format: "%.2f%%", value)
        case .dxy, .vix:
            return String(format: "%.2f", value)
        case .eurusd:
            return String(format: "%.4f", value)
        case .usdjpy:
            return "¥" + grouped(value, decimals: compact ? 1 : 2)
        case .usdcny:
            return "¥" + grouped(value, decimals: compact ? 2 : 3)
        case .wti, .hyg, .copper, .tlt, .tip, .lqd, .silver, .natgas,
             .eem, .xlf, .sol, .nvda, .aapl, .msft, .tsla, .tsm, .amzn:
            return "$" + grouped(value, decimals: 2)
        case .gold:
            return "$" + grouped(value, decimals: compact ? 0 : 1)
        case .btc, .eth:
            return "$" + grouped(value, decimals: compact ? 0 : 2)
        case .ndx, .sox, .spx, .rut, .nikkei, .dax:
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

    /// Uses bps for Treasury yields (`^IRX`, `^FVX`, `^TNX`, `^TYX`) and percentage for all other asset classes.
    public static func primaryDelta(for quote: AssetQuote) -> String {
        switch quote.asset {
        case .us10y, .us3m, .us5y, .us30y:
            return signedBps(quote.change1DBps, decimals: 1)
        default:
            return signedPercent(quote.change1DPercent, decimals: 2)
        }
    }

    /// Safely converts any `Double` to a bounded `Int` without risking an `EXC_BREAKPOINT` trap on `NaN`, `±Inf`, or out-of-range magnitudes.
    public static func safeInt(
        _ value: Double,
        min lower: Int = -1_000_000_000,
        max upper: Int = 1_000_000_000,
        fallback: Int = 0
    ) -> Int {
        guard value.isFinite else { return fallback }
        let rounded = value.rounded()
        guard rounded.isFinite else { return fallback }
        let effectiveLower = Swift.min(lower, upper)
        let effectiveUpper = Swift.max(lower, upper)
        let safeLowerBound = Swift.max(Double(effectiveLower), -9_007_199_254_740_992.0)
        let safeUpperBound = Swift.min(Double(effectiveUpper), 9_007_199_254_740_992.0)
        let clamped = Swift.min(Swift.max(rounded, safeLowerBound), safeUpperBound)
        return Int(clamped)
    }

    public static func relativeAge(from date: Date, now: Date = Date(), isChinese: Bool) -> String {
        let delta = now.timeIntervalSince(date)
        guard delta.isFinite else {
            return isChinese ? "刚刚" : "Just now"
        }
        let clampedDelta = Swift.min(Swift.max(delta, -31_536_000_000.0), 31_536_000_000.0)
        let elapsed = max(0, Int(clampedDelta))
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
        let delta = target.timeIntervalSince(now)
        guard delta.isFinite else {
            return isChinese ? "正在公布" : "LIVE NOW"
        }
        let clampedDelta = Swift.min(Swift.max(delta, -31_536_000_000.0), 31_536_000_000.0)
        let remaining = Int(clampedDelta)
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
            Date.FormatStyle(locale: locale, calendar: Calendar(identifier: .gregorian))
                .month(.abbreviated)
                .day()
        )
    }

    public static func localizedFullDate(_ date: Date, isChinese: Bool) -> String {
        let locale = Locale(identifier: isChinese ? "zh_Hans" : "en_US")
        return date.formatted(
            Date.FormatStyle(locale: locale, calendar: Calendar(identifier: .gregorian))
                .year()
                .month(.abbreviated)
                .day()
        )
    }

    /// Parses user-entered numeric thresholds across US dot-decimal (`"4.75"`, `"1,234.56"`)
    /// and European comma-decimal (`"4,75"`, `"1.234,56"`) keyboards, rejecting non-finite values
    /// and clamping cleanly inside `[minValue, maxValue]` so arithmetic can never overflow to `±inf`.
    public static func parseLocalizedThreshold(
        _ raw: String,
        min minValue: Double = -1_000_000.0,
        max maxValue: Double = 1_000_000.0
    ) -> Double? {
        let trimmed = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "\u{00A0}", with: "")
        guard !trimmed.isEmpty else { return nil }

        let normalized: String
        let commaCount = trimmed.filter { $0 == "," }.count
        let dotCount = trimmed.filter { $0 == "." }.count

        if commaCount > 0 && dotCount > 0 {
            if let lastComma = trimmed.lastIndex(of: ","), let lastDot = trimmed.lastIndex(of: ".") {
                if lastComma > lastDot {
                    // European grouping + comma decimal: "1.234,56"
                    normalized = trimmed
                        .replacingOccurrences(of: ".", with: "")
                        .replacingOccurrences(of: ",", with: ".")
                } else {
                    // US grouping + dot decimal: "1,234.56"
                    normalized = trimmed.replacingOccurrences(of: ",", with: "")
                }
            } else {
                normalized = trimmed.replacingOccurrences(of: ",", with: "")
            }
        } else if commaCount == 1 && dotCount == 0 {
            // Single comma with no dot: treat as decimal separator ("4,75", "1,0750"),
            // unless exact US thousands form like "1,000" or "95,000" with 3 trailing digits and >=1 leading digit
            // AND no leading zero like "0,125".
            let parts = trimmed.split(separator: ",", omittingEmptySubsequences: false)
            if parts.count == 2,
               parts[1].count == 3,
               parts[0].count >= 1,
               parts[0] != "0",
               parts[0] != "-0",
               parts[0] != "+0",
               let whole = Int(parts[0]),
               abs(whole) >= 10 {
                // e.g. "95,000" -> 95000
                normalized = trimmed.replacingOccurrences(of: ",", with: "")
            } else {
                // e.g. "4,75", "0,125", "1,075", "1,0750" -> decimal comma
                normalized = trimmed.replacingOccurrences(of: ",", with: ".")
            }
        } else if commaCount > 1 && dotCount == 0 {
            normalized = trimmed.replacingOccurrences(of: ",", with: "")
        } else {
            normalized = trimmed
        }

        guard let parsed = Double(normalized), parsed.isFinite else { return nil }
        return Swift.min(Swift.max(parsed, minValue), maxValue)
    }

    private final class FormatterRegistry: @unchecked Sendable {
        private let lock = NSLock()
        private var numberFormatters: [Int: NumberFormatter] = [:]
        private let enGMTDateFormatter: DateFormatter
        private let zhGMTDateFormatter: DateFormatter

        init() {
            let gmt = TimeZone(secondsFromGMT: 0) ?? TimeZone.current
            let gregorian = Calendar(identifier: .gregorian)

            let enFmt = DateFormatter()
            enFmt.calendar = gregorian
            enFmt.timeZone = gmt
            enFmt.locale = Locale(identifier: "en_US_POSIX")
            enFmt.dateFormat = "MMM d · HH:mm"
            self.enGMTDateFormatter = enFmt

            let zhFmt = DateFormatter()
            zhFmt.calendar = gregorian
            zhFmt.timeZone = gmt
            zhFmt.locale = Locale(identifier: "zh_Hans")
            zhFmt.dateFormat = "M月d日 · HH:mm"
            self.zhGMTDateFormatter = zhFmt
        }

        func formatGrouped(_ value: Double, decimals: Int) -> String {
            let clampedDecimals = max(0, min(decimals, 6))
            lock.lock()
            defer { lock.unlock() }

            let formatter: NumberFormatter
            if let cached = numberFormatters[clampedDecimals] {
                formatter = cached
            } else {
                let created = NumberFormatter()
                created.locale = Locale(identifier: "en_US")
                created.numberStyle = .decimal
                created.usesGroupingSeparator = true
                created.groupingSeparator = ","
                created.decimalSeparator = "."
                created.groupingSize = 3
                created.minimumFractionDigits = clampedDecimals
                created.maximumFractionDigits = clampedDecimals
                numberFormatters[clampedDecimals] = created
                formatter = created
            }
            return formatter.string(from: NSNumber(value: value))
                ?? String(format: "%.\(clampedDecimals)f", value)
        }

        func formatGMT24Hour(_ date: Date, isChinese: Bool, timeZone: TimeZone?) -> String {
            lock.lock()
            defer { lock.unlock() }

            if let timeZone, timeZone.secondsFromGMT(for: date) != 0 {
                let custom = DateFormatter()
                custom.calendar = Calendar(identifier: .gregorian)
                custom.timeZone = timeZone
                custom.locale = Locale(identifier: isChinese ? "zh_Hans" : "en_US_POSIX")
                custom.dateFormat = isChinese ? "M月d日 · HH:mm" : "MMM d · HH:mm"
                let tz = timeZone.abbreviation(for: date) ?? "LOCAL"
                return "\(custom.string(from: date)) \(tz)"
            }

            let base = isChinese
                ? zhGMTDateFormatter.string(from: date)
                : enGMTDateFormatter.string(from: date)
            return "\(base) GMT"
        }
    }

    private static let registry = FormatterRegistry()

    /// Formats event release timestamps in strict 24-hour `HH:mm` GMT (e.g. `Dec 10 · 13:30 GMT` / `12月10日 · 13:30 GMT`).
    public static func localizedDateTime(
        _ date: Date,
        isChinese: Bool,
        timeZone: TimeZone? = nil
    ) -> String {
        registry.formatGMT24Hour(date, isChinese: isChinese, timeZone: timeZone)
    }

    /// Formats numbers with deterministic `en_US` thousands comma separators (`27,071`, `3,779.0`, `50,588`).
    public static func grouped(_ value: Double, decimals: Int) -> String {
        guard value.isFinite else { return "--" }
        return registry.formatGrouped(value, decimals: decimals)
    }
}

