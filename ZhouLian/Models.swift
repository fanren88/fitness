import Foundation

struct WorkoutSession: Codable, Identifiable, Equatable {
    var id: UUID
    var day: String
    var start: Date
    var end: Date

    var durationMinutes: Int {
        max(0, Int(end.timeIntervalSince(start) / 60))
    }
}

struct AppSettings: Codable, Equatable {
    var weeklyGoal: Int
    var rewardText: String
    var reminderEnabled: Bool

    static let `default` = AppSettings(
        weeklyGoal: 3,
        rewardText: "吃一顿火锅",
        reminderEnabled: false
    )
}

struct RewardClaim: Codable, Equatable {
    var weekStart: String
    var claimedAt: Date
}

struct AppSnapshot: Codable, Equatable {
    var sessions: [WorkoutSession]
    var settings: AppSettings
    var claims: [RewardClaim]
}

enum AppPage: String, CaseIterable, Identifiable {
    case challenge
    case calendar
    case reward
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .challenge: return "挑战"
        case .calendar: return "日历"
        case .reward: return "奖励"
        case .settings: return "设置"
        }
    }
}

enum ChallengeStatus: Equatable {
    case inProgress
    case succeeded
    case failed
}
