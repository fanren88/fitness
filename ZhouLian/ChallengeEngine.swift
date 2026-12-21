import Foundation

enum ChallengeEngine {
    static func sessionsOnDay(_ day: Date, from sessions: [WorkoutSession]) -> [WorkoutSession] {
        let key = DateRules.dayKey(for: day)
        return sessions.filter { $0.day == key }.sorted { $0.start < $1.start }
    }

    static func uniqueDays(in sessions: [WorkoutSession]) -> Set<String> {
        Set(sessions.map(\.day))
    }

    static func sessionsInWeek(of date: Date, from sessions: [WorkoutSession]) -> [WorkoutSession] {
        let start = DateRules.startOfWeek(for: date)
        let end = DateRules.calendar.date(byAdding: .day, value: 7, to: start) ?? start
        return sessions.filter { session in
            guard let day = DateRules.date(from: session.day) else { return false }
            return day >= start && day < end
        }
    }

    static func sessionsInMonth(of date: Date, from sessions: [WorkoutSession]) -> [WorkoutSession] {
        let comps = DateRules.calendar.dateComponents([.year, .month], from: date)
        return sessions.filter { session in
            guard let day = DateRules.date(from: session.day) else { return false }
            let sessionComps = DateRules.calendar.dateComponents([.year, .month], from: day)
            return sessionComps.year == comps.year && sessionComps.month == comps.month
        }
    }

    static func completedDays(inWeekOf date: Date, from sessions: [WorkoutSession]) -> Int {
        uniqueDays(in: sessionsInWeek(of: date, from: sessions)).count
    }

    static func durationMinutes(_ sessions: [WorkoutSession]) -> Int {
        sessions.reduce(0) { $0 + $1.durationMinutes }
    }

    static func remainingDays(inWeekOf date: Date) -> Int {
        let end = DateRules.endOfWeek(for: date)
        let today = DateRules.startOfDay(date)
        let days = DateRules.calendar.dateComponents([.day], from: today, to: end).day ?? 0
        return max(0, days + 1)
    }

    static func status(on date: Date, sessions: [WorkoutSession], goal: Int) -> ChallengeStatus {
        let done = completedDays(inWeekOf: date, from: sessions)
        if done >= goal { return .succeeded }
        if DateRules.isSunday(date) { return .failed }
        return .inProgress
    }

    static func canClaimReward(
        on date: Date,
        sessions: [WorkoutSession],
        goal: Int,
        claims: [RewardClaim]
    ) -> Bool {
        guard DateRules.isSunday(date) else { return false }
        guard completedDays(inWeekOf: date, from: sessions) >= goal else { return false }
        let weekStart = DateRules.dayKey(for: DateRules.startOfWeek(for: date))
        return !claims.contains { $0.weekStart == weekStart }
    }

    static func hasClaimed(on date: Date, claims: [RewardClaim]) -> Bool {
        let weekStart = DateRules.dayKey(for: DateRules.startOfWeek(for: date))
        return claims.contains { $0.weekStart == weekStart }
    }

    static func validateTimes(start: Date, end: Date) -> String? {
        if end <= start {
            return "结束时间需要晚于开始时间。"
        }
        if Int(end.timeIntervalSince(start) / 60) < 1 {
            return "训练时长至少 1 分钟。"
        }
        return nil
    }
}
