import Foundation

enum DateRules {
    static var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "zh_CN")
        calendar.firstWeekday = 2
        calendar.timeZone = .current
        return calendar
    }()

    static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    static let monthFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM"
        return formatter
    }()

    static func dayKey(for date: Date) -> String {
        dayFormatter.string(from: date)
    }

    static func monthKey(for date: Date) -> String {
        monthFormatter.string(from: date)
    }

    static func date(from dayKey: String) -> Date? {
        dayFormatter.date(from: dayKey)
    }

    static func startOfDay(_ date: Date) -> Date {
        calendar.startOfDay(for: date)
    }

    static func startOfWeek(for date: Date) -> Date {
        let start = startOfDay(date)
        let weekday = calendar.component(.weekday, from: start)
        let daysFromMonday = (weekday + 5) % 7
        return calendar.date(byAdding: .day, value: -daysFromMonday, to: start) ?? start
    }

    static func endOfWeek(for date: Date) -> Date {
        calendar.date(byAdding: .day, value: 6, to: startOfWeek(for: date)) ?? date
    }

    static func startOfMonth(for date: Date) -> Date {
        let comps = calendar.dateComponents([.year, .month], from: date)
        return calendar.date(from: comps) ?? startOfDay(date)
    }

    static func endOfMonth(for date: Date) -> Date {
        guard let next = calendar.date(byAdding: .month, value: 1, to: startOfMonth(for: date)),
              let last = calendar.date(byAdding: .day, value: -1, to: next) else {
            return date
        }
        return last
    }

    static func nextPeriodStart(after date: Date, period: ChallengePeriod) -> Date {
        switch period {
        case .weekly:
            return calendar.date(byAdding: .day, value: 7, to: startOfWeek(for: date)) ?? date
        case .monthly:
            return calendar.date(byAdding: .month, value: 1, to: startOfMonth(for: date)) ?? date
        }
    }

    static func isSunday(_ date: Date) -> Bool {
        calendar.component(.weekday, from: date) == 1
    }

    static func isLastDayOfMonth(_ date: Date) -> Bool {
        dayKey(for: date) == dayKey(for: endOfMonth(for: date))
    }

    static func isSettlementDay(_ date: Date, period: ChallengePeriod) -> Bool {
        switch period {
        case .weekly: return isSunday(date)
        case .monthly: return isLastDayOfMonth(date)
        }
    }

    static func daysInMonth(for date: Date) -> [Date] {
        guard let interval = calendar.dateInterval(of: .month, for: date) else { return [] }
        var days: [Date] = []
        var current = interval.start
        while current < interval.end {
            days.append(current)
            guard let next = calendar.date(byAdding: .day, value: 1, to: current) else { break }
            current = next
        }
        return days
    }

    static func mondayBasedWeekdayIndex(for date: Date) -> Int {
        let weekday = calendar.component(.weekday, from: date)
        return (weekday + 5) % 7
    }

    static func combine(day: Date, time: Date) -> Date {
        let dayParts = calendar.dateComponents([.year, .month, .day], from: day)
        let timeParts = calendar.dateComponents([.hour, .minute], from: time)
        var merged = DateComponents()
        merged.year = dayParts.year
        merged.month = dayParts.month
        merged.day = dayParts.day
        merged.hour = timeParts.hour
        merged.minute = timeParts.minute
        return calendar.date(from: merged) ?? day
    }

    static func formatDuration(_ minutes: Int) -> String {
        let hours = minutes / 60
        let remain = minutes % 60
        if hours == 0 { return "\(remain) 分" }
        if remain == 0 { return "\(hours) 小时" }
        return "\(hours) 小时 \(remain) 分"
    }

    static func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    static func formatMonthTitle(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy年M月"
        return formatter.string(from: date)
    }

    static func formatDayTitle(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日"
        return formatter.string(from: date)
    }

    static func formatWeekRange(_ date: Date) -> String {
        let start = startOfWeek(for: date)
        let end = endOfWeek(for: date)
        return "\(formatDayTitle(start))–\(formatDayTitle(end))"
    }

    static func formatPeriodRange(_ date: Date, period: ChallengePeriod) -> String {
        switch period {
        case .weekly:
            return formatWeekRange(date)
        case .monthly:
            return "\(formatDayTitle(startOfMonth(for: date)))–\(formatDayTitle(endOfMonth(for: date)))"
        }
    }
}
