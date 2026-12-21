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

    static func sessionsInPeriod(_ period: ChallengePeriod, of date: Date, from sessions: [WorkoutSession]) -> [WorkoutSession] {
        switch period {
        case .weekly: return sessionsInWeek(of: date, from: sessions)
        case .monthly: return sessionsInMonth(of: date, from: sessions)
        }
    }

    static func completedDays(inWeekOf date: Date, from sessions: [WorkoutSession]) -> Int {
        uniqueDays(in: sessionsInWeek(of: date, from: sessions)).count
    }

    static func completedDays(in period: ChallengePeriod, of date: Date, from sessions: [WorkoutSession]) -> Int {
        uniqueDays(in: sessionsInPeriod(period, of: date, from: sessions)).count
    }

    static func durationMinutes(_ sessions: [WorkoutSession]) -> Int {
        sessions.reduce(0) { $0 + $1.durationMinutes }
    }

    static func remainingDays(inWeekOf date: Date) -> Int {
        remainingDays(in: .weekly, of: date)
    }

    static func remainingDays(in period: ChallengePeriod, of date: Date) -> Int {
        let end: Date
        switch period {
        case .weekly:
            end = DateRules.endOfWeek(for: date)
        case .monthly:
            end = DateRules.endOfMonth(for: date)
        }
        let today = DateRules.startOfDay(date)
        let days = DateRules.calendar.dateComponents([.day], from: today, to: end).day ?? 0
        return max(0, days + 1)
    }

    static func periodKey(for date: Date, period: ChallengePeriod) -> String {
        switch period {
        case .weekly:
            return DateRules.dayKey(for: DateRules.startOfWeek(for: date))
        case .monthly:
            return DateRules.monthKey(for: date)
        }
    }

    static func rewardText(
        for date: Date,
        period: ChallengePeriod,
        rewards: [PeriodReward],
        defaultText: String,
        now: Date
    ) -> String {
        if periodKey(for: date, period: period) == periodKey(for: now, period: period) {
            return defaultText
        }
        let key = periodKey(for: date, period: period)
        if let match = rewards.first(where: { $0.period == period && $0.periodKey == key }) {
            return match.text
        }
        return defaultText
    }

    static func status(on date: Date, sessions: [WorkoutSession], goal: Int) -> ChallengeStatus {
        status(on: date, sessions: sessions, goal: goal, period: .weekly)
    }

    static func status(
        on date: Date,
        sessions: [WorkoutSession],
        goal: Int,
        period: ChallengePeriod
    ) -> ChallengeStatus {
        let done = completedDays(in: period, of: date, from: sessions)
        if done >= goal { return .succeeded }
        if DateRules.isSettlementDay(date, period: period) { return .failed }
        return .inProgress
    }

    static func canClaimReward(
        on date: Date,
        sessions: [WorkoutSession],
        goal: Int,
        claims: [RewardClaim]
    ) -> Bool {
        canClaimReward(on: date, sessions: sessions, goal: goal, claims: claims, period: .weekly)
    }

    static func canClaimReward(
        on date: Date,
        sessions: [WorkoutSession],
        goal: Int,
        claims: [RewardClaim],
        period: ChallengePeriod
    ) -> Bool {
        guard DateRules.isSettlementDay(date, period: period) else { return false }
        guard completedDays(in: period, of: date, from: sessions) >= goal else { return false }
        let key = periodKey(for: date, period: period)
        return !claims.contains { $0.periodKey == key }
    }

    static func hasClaimed(on date: Date, claims: [RewardClaim]) -> Bool {
        hasClaimed(on: date, claims: claims, period: .weekly)
    }

    static func hasClaimed(on date: Date, claims: [RewardClaim], period: ChallengePeriod) -> Bool {
        let key = periodKey(for: date, period: period)
        return claims.contains { $0.periodKey == key }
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
