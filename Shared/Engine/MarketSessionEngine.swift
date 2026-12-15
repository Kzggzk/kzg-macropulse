import Foundation

public enum MarketVenue: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case tokyo
    case hongKong
    case london
    case newYork
    case crypto

    public var id: String { rawValue }

    public var shortCode: String {
        switch self {
        case .tokyo: return "TYO"
        case .hongKong: return "HKG"
        case .london: return "LDN"
        case .newYork: return "NYC"
        case .crypto: return "24/7"
        }
    }

    public func name(isChinese: Bool) -> String {
        switch self {
        case .tokyo: return isChinese ? "东京" : "Tokyo"
        case .hongKong: return isChinese ? "香港" : "Hong Kong"
        case .london: return isChinese ? "伦敦" : "London"
        case .newYork: return isChinese ? "纽约" : "New York"
        case .crypto: return isChinese ? "加密" : "Crypto"
        }
    }

    public var timeZoneIdentifier: String {
        switch self {
        case .tokyo: return "Asia/Tokyo"
        case .hongKong: return "Asia/Hong_Kong"
        case .london: return "Europe/London"
        case .newYork: return "America/New_York"
        case .crypto: return "UTC"
        }
    }
}

public enum MarketSessionStatus: String, Codable, Hashable, Sendable {
    case open
    case lunchBreak
    case preMarket
    case closed

    public func label(isChinese: Bool) -> String {
        switch self {
        case .open: return isChinese ? "交易中" : "OPEN"
        case .lunchBreak: return isChinese ? "午休" : "LUNCH"
        case .preMarket: return isChinese ? "盘前" : "PRE"
        case .closed: return isChinese ? "休市" : "CLOSED"
        }
    }

    public var isLive: Bool {
        self == .open
    }
}

public struct MarketSessionSnapshot: Identifiable, Hashable, Sendable {
    public let id: String
    public let venue: MarketVenue
    public let status: MarketSessionStatus
    public let localClockHHMM: String
    public let countdownTextEN: String
    public let countdownTextZH: String

    public init(
        id: String,
        venue: MarketVenue,
        status: MarketSessionStatus,
        localClockHHMM: String,
        countdownTextEN: String,
        countdownTextZH: String
    ) {
        self.id = id
        self.venue = venue
        self.status = status
        self.localClockHHMM = localClockHHMM
        self.countdownTextEN = countdownTextEN
        self.countdownTextZH = countdownTextZH
    }

    public func countdown(isChinese: Bool) -> String {
        isChinese ? countdownTextZH : countdownTextEN
    }
}

public enum MarketSessionEngine: Sendable {
    private struct ClockPoint: Sendable {
        let hour: Int
        let minute: Int

        var minuteOfDay: Int {
            (hour * 60) + minute
        }
    }

    private struct VenueSchedule: Sendable {
        let preMarketStart: ClockPoint?
        let open: ClockPoint
        let lunchStart: ClockPoint?
        let lunchEnd: ClockPoint?
        let close: ClockPoint
    }

    public static func evaluateAll(at date: Date = Date()) -> [MarketSessionSnapshot] {
        MarketVenue.allCases.map { evaluate($0, at: date) }
    }

    public static func openVenueCount(at date: Date = Date()) -> Int {
        evaluateAll(at: date).reduce(0) { count, snapshot in
            count + (snapshot.status.isLive ? 1 : 0)
        }
    }

    public static func evaluate(_ venue: MarketVenue, at date: Date = Date()) -> MarketSessionSnapshot {
        let fallbackZone = TimeZone(secondsFromGMT: 0) ?? TimeZone.current
        let timeZone = TimeZone(identifier: venue.timeZoneIdentifier) ?? fallbackZone

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone

        let components = calendar.dateComponents(
            [.weekday, .hour, .minute],
            from: date
        )
        let hour = components.hour ?? 0
        let minute = components.minute ?? 0
        let weekday = components.weekday ?? 2
        let localClockHHMM = String(format: "%02d:%02d", hour, minute)

        guard let schedule = schedule(for: venue) else {
            return MarketSessionSnapshot(
                id: venue.rawValue,
                venue: venue,
                status: .open,
                localClockHHMM: localClockHHMM,
                countdownTextEN: "24/7 Continuous",
                countdownTextZH: "7×24 全天候"
            )
        }

        let isWeekend = (weekday == 1 || weekday == 7)
        let nowMinute = (hour * 60) + minute

        let status: MarketSessionStatus
        let targetDate: Date?
        let prefixEN: String
        let prefixZH: String

        if isWeekend {
            status = .closed
            let offset = nextOpenDayOffset(weekday: weekday, beforeOpen: false)
            targetDate = localDate(
                offsetDays: offset,
                at: schedule.open,
                from: date,
                calendar: calendar,
                timeZone: timeZone
            )
            prefixEN = "Opens in"
            prefixZH = "距开盘"
        } else if let lunchStart = schedule.lunchStart,
                  schedule.lunchEnd != nil,
                  nowMinute >= schedule.open.minuteOfDay,
                  nowMinute < lunchStart.minuteOfDay {
            status = .open
            targetDate = localDate(
                offsetDays: 0,
                at: lunchStart,
                from: date,
                calendar: calendar,
                timeZone: timeZone
            )
            prefixEN = "Lunch in"
            prefixZH = "距午休"
        } else if let lunchStart = schedule.lunchStart,
                  let lunchEnd = schedule.lunchEnd,
                  nowMinute >= lunchStart.minuteOfDay,
                  nowMinute < lunchEnd.minuteOfDay {
            status = .lunchBreak
            targetDate = localDate(
                offsetDays: 0,
                at: lunchEnd,
                from: date,
                calendar: calendar,
                timeZone: timeZone
            )
            prefixEN = "Resumes in"
            prefixZH = "距复盘"
        } else if nowMinute >= schedule.open.minuteOfDay,
                  nowMinute < schedule.close.minuteOfDay {
            status = .open
            targetDate = localDate(
                offsetDays: 0,
                at: schedule.close,
                from: date,
                calendar: calendar,
                timeZone: timeZone
            )
            prefixEN = "Closes in"
            prefixZH = "距收盘"
        } else if let preStart = schedule.preMarketStart,
                  nowMinute >= preStart.minuteOfDay,
                  nowMinute < schedule.open.minuteOfDay {
            status = .preMarket
            targetDate = localDate(
                offsetDays: 0,
                at: schedule.open,
                from: date,
                calendar: calendar,
                timeZone: timeZone
            )
            prefixEN = "Opens in"
            prefixZH = "距开盘"
        } else {
            status = .closed
            let beforeOpen = nowMinute < schedule.open.minuteOfDay
            let offset = nextOpenDayOffset(weekday: weekday, beforeOpen: beforeOpen)
            targetDate = localDate(
                offsetDays: offset,
                at: schedule.open,
                from: date,
                calendar: calendar,
                timeZone: timeZone
            )
            prefixEN = "Opens in"
            prefixZH = "距开盘"
        }

        let remainingSeconds = targetDate.map { max(0.0, $0.timeIntervalSince(date)) } ?? 0.0
        let duration = formatDuration(seconds: remainingSeconds)

        return MarketSessionSnapshot(
            id: venue.rawValue,
            venue: venue,
            status: status,
            localClockHHMM: localClockHHMM,
            countdownTextEN: "\(prefixEN) \(duration.en)",
            countdownTextZH: "\(prefixZH) \(duration.zh)"
        )
    }

    private static func schedule(for venue: MarketVenue) -> VenueSchedule? {
        switch venue {
        case .tokyo:
            return VenueSchedule(
                preMarketStart: nil,
                open: ClockPoint(hour: 9, minute: 0),
                lunchStart: ClockPoint(hour: 11, minute: 30),
                lunchEnd: ClockPoint(hour: 12, minute: 30),
                close: ClockPoint(hour: 15, minute: 30)
            )
        case .hongKong:
            return VenueSchedule(
                preMarketStart: nil,
                open: ClockPoint(hour: 9, minute: 30),
                lunchStart: ClockPoint(hour: 12, minute: 0),
                lunchEnd: ClockPoint(hour: 13, minute: 0),
                close: ClockPoint(hour: 16, minute: 0)
            )
        case .london:
            return VenueSchedule(
                preMarketStart: nil,
                open: ClockPoint(hour: 8, minute: 0),
                lunchStart: nil,
                lunchEnd: nil,
                close: ClockPoint(hour: 16, minute: 30)
            )
        case .newYork:
            return VenueSchedule(
                preMarketStart: ClockPoint(hour: 4, minute: 0),
                open: ClockPoint(hour: 9, minute: 30),
                lunchStart: nil,
                lunchEnd: nil,
                close: ClockPoint(hour: 16, minute: 0)
            )
        case .crypto:
            return nil
        }
    }

    /// Gregorian weekday: 1 = Sunday, 2 = Monday, ..., 6 = Friday, 7 = Saturday.
    private static func nextOpenDayOffset(weekday: Int, beforeOpen: Bool) -> Int {
        switch weekday {
        case 7: return 2
        case 1: return 1
        case 6: return beforeOpen ? 0 : 3
        default: return beforeOpen ? 0 : 1
        }
    }

    private static func localDate(
        offsetDays: Int,
        at clock: ClockPoint,
        from referenceDate: Date,
        calendar: Calendar,
        timeZone: TimeZone
    ) -> Date? {
        let startOfToday = calendar.startOfDay(for: referenceDate)
        guard let targetDay = calendar.date(byAdding: .day, value: offsetDays, to: startOfToday) else {
            return nil
        }
        let dayComponents = calendar.dateComponents([.year, .month, .day], from: targetDay)
        var targetComponents = DateComponents()
        targetComponents.calendar = calendar
        targetComponents.timeZone = timeZone
        targetComponents.year = dayComponents.year
        targetComponents.month = dayComponents.month
        targetComponents.day = dayComponents.day
        targetComponents.hour = clock.hour
        targetComponents.minute = clock.minute
        targetComponents.second = 0
        return calendar.date(from: targetComponents)
    }

    private static func formatDuration(seconds: TimeInterval) -> (en: String, zh: String) {
        let clamped = seconds.isFinite ? min(max(0.0, ceil(seconds)), 10_000_000.0) : 0.0
        let safeSeconds = Int(clamped)
        let totalMinutes = max(1, (safeSeconds + 59) / 60)
        let days = totalMinutes / 1_440
        let hours = (totalMinutes % 1_440) / 60
        let minutes = totalMinutes % 60

        if days > 0 {
            if minutes > 0 {
                return ("\(days)d \(hours)h \(minutes)m", "\(days)天\(hours)时\(minutes)分")
            } else if hours > 0 {
                return ("\(days)d \(hours)h", "\(days)天\(hours)小时")
            } else {
                return ("\(days)d", "\(days)天")
            }
        } else if hours > 0 {
            if minutes > 0 {
                return ("\(hours)h \(minutes)m", "\(hours)时\(minutes)分")
            } else {
                return ("\(hours)h", "\(hours)小时")
            }
        } else {
            return ("\(minutes)m", "\(minutes)分钟")
        }
    }
}
