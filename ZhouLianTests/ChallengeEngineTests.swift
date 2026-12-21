import XCTest
@testable import ZhouLian

final class ChallengeEngineTests: XCTestCase {
    private func date(_ value: String) -> Date {
        let formatter = DateFormatter()
        formatter.calendar = DateRules.calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = DateRules.calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter.date(from: value)!
    }

    private func session(day: String, start: String, end: String) -> WorkoutSession {
        WorkoutSession(
            id: UUID(),
            day: day,
            start: date("\(day) \(start)"),
            end: date("\(day) \(end)")
        )
    }

    func testMondayWeekStart() {
        let thursday = date("2026-12-24 10:00")
        XCTAssertEqual(DateRules.dayKey(for: DateRules.startOfWeek(for: thursday)), "2026-12-21")
        XCTAssertEqual(DateRules.dayKey(for: DateRules.endOfWeek(for: thursday)), "2026-12-27")
    }

    func testDurationAndValidation() {
        let start = date("2026-12-24 19:10")
        let end = date("2026-12-24 20:25")
        XCTAssertEqual(ChallengeEngine.validateTimes(start: start, end: end), nil)
        XCTAssertEqual(Int(end.timeIntervalSince(start) / 60), 75)
        XCTAssertEqual(DateRules.formatDuration(75), "1 小时 15 分")
        XCTAssertNotNil(ChallengeEngine.validateTimes(start: end, end: start))
    }

    func testWeeklyChallengeCountsUniqueDays() {
        let sessions = [
            session(day: "2026-12-21", start: "19:00", end: "20:00"),
            session(day: "2026-12-23", start: "18:30", end: "19:45")
        ]
        let thursday = date("2026-12-24 12:00")
        XCTAssertEqual(ChallengeEngine.completedDays(inWeekOf: thursday, from: sessions), 2)
        XCTAssertEqual(ChallengeEngine.status(on: thursday, sessions: sessions, goal: 3), .inProgress)
        XCTAssertEqual(ChallengeEngine.remainingDays(inWeekOf: thursday), 4)
    }

    func testSundaySuccessAndClaim() {
        let sessions = [
            session(day: "2026-12-21", start: "19:00", end: "20:00"),
            session(day: "2026-12-23", start: "18:30", end: "19:45"),
            session(day: "2026-12-26", start: "09:00", end: "10:10")
        ]
        let sunday = date("2026-12-27 18:00")
        XCTAssertEqual(ChallengeEngine.status(on: sunday, sessions: sessions, goal: 3), .succeeded)
        XCTAssertTrue(ChallengeEngine.canClaimReward(on: sunday, sessions: sessions, goal: 3, claims: []))
        XCTAssertFalse(
            ChallengeEngine.canClaimReward(
                on: date("2026-12-26 18:00"),
                sessions: sessions,
                goal: 3,
                claims: []
            )
        )
    }

    func testSundayFailure() {
        let sessions = [
            session(day: "2026-12-21", start: "19:00", end: "20:00")
        ]
        let sunday = date("2026-12-27 21:00")
        XCTAssertEqual(ChallengeEngine.status(on: sunday, sessions: sessions, goal: 3), .failed)
        XCTAssertFalse(ChallengeEngine.canClaimReward(on: sunday, sessions: sessions, goal: 3, claims: []))
    }

    func testMonthAndWeekDuration() {
        let sessions = [
            session(day: "2026-12-21", start: "19:00", end: "20:00"),
            session(day: "2026-12-23", start: "18:30", end: "19:45"),
            session(day: "2026-12-02", start: "07:00", end: "07:40")
        ]
        let thursday = date("2026-12-24 12:00")
        XCTAssertEqual(ChallengeEngine.durationMinutes(ChallengeEngine.sessionsInWeek(of: thursday, from: sessions)), 135)
        XCTAssertEqual(ChallengeEngine.durationMinutes(ChallengeEngine.sessionsInMonth(of: thursday, from: sessions)), 175)
    }

    func testMonthlyChallengeProgressAndSettlement() {
        let sessions = [
            session(day: "2026-12-02", start: "07:00", end: "07:40"),
            session(day: "2026-12-21", start: "19:00", end: "20:00"),
            session(day: "2026-12-23", start: "18:30", end: "19:45")
        ]
        let midMonth = date("2026-12-24 12:00")
        XCTAssertEqual(ChallengeEngine.completedDays(in: .monthly, of: midMonth, from: sessions), 3)
        XCTAssertEqual(
            ChallengeEngine.status(on: midMonth, sessions: sessions, goal: 3, period: .monthly),
            .succeeded
        )
        XCTAssertEqual(ChallengeEngine.remainingDays(in: .monthly, of: midMonth), 8)
        XCTAssertFalse(
            ChallengeEngine.canClaimReward(
                on: midMonth,
                sessions: sessions,
                goal: 3,
                claims: [],
                period: .monthly
            )
        )

        let lastDay = date("2026-12-31 18:00")
        XCTAssertTrue(
            ChallengeEngine.canClaimReward(
                on: lastDay,
                sessions: sessions,
                goal: 3,
                claims: [],
                period: .monthly
            )
        )
        XCTAssertEqual(ChallengeEngine.periodKey(for: lastDay, period: .monthly), "2026-12")
        XCTAssertEqual(ChallengeEngine.periodKey(for: lastDay, period: .weekly), "2026-12-28")
    }

    func testMonthlyFailureOnLastDay() {
        let sessions = [
            session(day: "2026-12-21", start: "19:00", end: "20:00")
        ]
        let lastDay = date("2026-12-31 21:00")
        XCTAssertEqual(
            ChallengeEngine.status(on: lastDay, sessions: sessions, goal: 12, period: .monthly),
            .failed
        )
        XCTAssertFalse(
            ChallengeEngine.canClaimReward(
                on: lastDay,
                sessions: sessions,
                goal: 12,
                claims: [],
                period: .monthly
            )
        )
    }

    func testCurrentPeriodUsesLatestRewardAndHistoryStays() {
        let rewards = [
            PeriodReward(period: .weekly, periodKey: "2026-12-14", text: "吃一顿火锅"),
            PeriodReward(period: .weekly, periodKey: "2026-12-21", text: "旧的本周奖励"),
            PeriodReward(period: .monthly, periodKey: "2026-11", text: "买一双跑鞋")
        ]
        let now = date("2026-12-24 12:00")
        XCTAssertEqual(
            ChallengeEngine.rewardText(
                for: now,
                period: .weekly,
                rewards: rewards,
                defaultText: "看一场电影",
                now: now
            ),
            "看一场电影"
        )
        XCTAssertEqual(
            ChallengeEngine.rewardText(
                for: date("2026-12-16 12:00"),
                period: .weekly,
                rewards: rewards,
                defaultText: "看一场电影",
                now: now
            ),
            "吃一顿火锅"
        )
        XCTAssertEqual(
            ChallengeEngine.rewardText(
                for: date("2026-11-20 12:00"),
                period: .monthly,
                rewards: rewards,
                defaultText: "看一场电影",
                now: now
            ),
            "买一双跑鞋"
        )
        XCTAssertEqual(
            ChallengeEngine.rewardText(
                for: now,
                period: .monthly,
                rewards: rewards,
                defaultText: "看一场电影",
                now: now
            ),
            "看一场电影"
        )
    }
}
