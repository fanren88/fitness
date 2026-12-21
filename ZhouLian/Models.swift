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

enum ChallengePeriod: String, Codable, CaseIterable, Identifiable {
    case weekly
    case monthly

    var id: String { rawValue }

    var title: String {
        switch self {
        case .weekly: return "每周"
        case .monthly: return "每月"
        }
    }

    var currentTitle: String {
        switch self {
        case .weekly: return "本周"
        case .monthly: return "本月"
        }
    }

}

struct AppSettings: Codable, Equatable {
    var period: ChallengePeriod
    var weeklyGoal: Int
    var monthlyGoal: Int
    var rewardText: String
    var reminderEnabled: Bool

    static let `default` = AppSettings(
        period: .weekly,
        weeklyGoal: 3,
        monthlyGoal: 12,
        rewardText: "吃一顿火锅",
        reminderEnabled: false
    )

    var currentGoal: Int {
        period == .weekly ? weeklyGoal : monthlyGoal
    }

    enum CodingKeys: String, CodingKey {
        case period, weeklyGoal, monthlyGoal, rewardText, reminderEnabled
    }

    init(
        period: ChallengePeriod,
        weeklyGoal: Int,
        monthlyGoal: Int,
        rewardText: String,
        reminderEnabled: Bool
    ) {
        self.period = period
        self.weeklyGoal = weeklyGoal
        self.monthlyGoal = monthlyGoal
        self.rewardText = rewardText
        self.reminderEnabled = reminderEnabled
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        period = try container.decodeIfPresent(ChallengePeriod.self, forKey: .period) ?? .weekly
        weeklyGoal = try container.decodeIfPresent(Int.self, forKey: .weeklyGoal) ?? 3
        monthlyGoal = try container.decodeIfPresent(Int.self, forKey: .monthlyGoal) ?? 12
        rewardText = try container.decodeIfPresent(String.self, forKey: .rewardText) ?? AppSettings.default.rewardText
        reminderEnabled = try container.decodeIfPresent(Bool.self, forKey: .reminderEnabled) ?? false
    }
}

struct PeriodReward: Codable, Equatable, Identifiable {
    var period: ChallengePeriod
    var periodKey: String
    var text: String

    var id: String { "\(period.rawValue)-\(periodKey)" }
}

struct RewardClaim: Codable, Equatable {
    var periodKey: String
    var claimedAt: Date

    enum CodingKeys: String, CodingKey {
        case periodKey, weekStart, claimedAt
    }

    init(periodKey: String, claimedAt: Date) {
        self.periodKey = periodKey
        self.claimedAt = claimedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let periodKey = try container.decodeIfPresent(String.self, forKey: .periodKey) {
            self.periodKey = periodKey
        } else {
            self.periodKey = try container.decode(String.self, forKey: .weekStart)
        }
        claimedAt = try container.decode(Date.self, forKey: .claimedAt)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(periodKey, forKey: .periodKey)
        try container.encode(claimedAt, forKey: .claimedAt)
    }
}

struct AppSnapshot: Codable, Equatable {
    var sessions: [WorkoutSession]
    var settings: AppSettings
    var claims: [RewardClaim]
    var periodRewards: [PeriodReward]
    var lastWeeklyKey: String?
    var lastMonthlyKey: String?

    enum CodingKeys: String, CodingKey {
        case sessions, settings, claims, periodRewards, lastWeeklyKey, lastMonthlyKey
    }

    init(
        sessions: [WorkoutSession],
        settings: AppSettings,
        claims: [RewardClaim],
        periodRewards: [PeriodReward],
        lastWeeklyKey: String? = nil,
        lastMonthlyKey: String? = nil
    ) {
        self.sessions = sessions
        self.settings = settings
        self.claims = claims
        self.periodRewards = periodRewards
        self.lastWeeklyKey = lastWeeklyKey
        self.lastMonthlyKey = lastMonthlyKey
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        sessions = try container.decodeIfPresent([WorkoutSession].self, forKey: .sessions) ?? []
        settings = try container.decodeIfPresent(AppSettings.self, forKey: .settings) ?? .default
        claims = try container.decodeIfPresent([RewardClaim].self, forKey: .claims) ?? []
        periodRewards = try container.decodeIfPresent([PeriodReward].self, forKey: .periodRewards) ?? []
        lastWeeklyKey = try container.decodeIfPresent(String.self, forKey: .lastWeeklyKey)
        lastMonthlyKey = try container.decodeIfPresent(String.self, forKey: .lastMonthlyKey)
    }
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
