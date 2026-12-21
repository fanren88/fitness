import Foundation

struct WorkoutSession: Codable, Identifiable, Equatable {
    var id: UUID
    var day: String
    var start: Date
    var end: Date
    var activeSeconds: Int?

    var durationMinutes: Int {
        if let activeSeconds {
            return max(0, activeSeconds / 60)
        }
        return max(0, Int(end.timeIntervalSince(start) / 60))
    }

    enum CodingKeys: String, CodingKey {
        case id, day, start, end, activeSeconds
    }

    init(id: UUID, day: String, start: Date, end: Date, activeSeconds: Int? = nil) {
        self.id = id
        self.day = day
        self.start = start
        self.end = end
        self.activeSeconds = activeSeconds
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        day = try container.decode(String.self, forKey: .day)
        start = try container.decode(Date.self, forKey: .start)
        end = try container.decode(Date.self, forKey: .end)
        activeSeconds = try container.decodeIfPresent(Int.self, forKey: .activeSeconds)
    }
}

struct ActiveWorkout: Codable, Equatable {
    var startedAt: Date
    var accumulatedSeconds: TimeInterval
    var runningSince: Date?
    var day: String

    var isPaused: Bool { runningSince == nil }

    func elapsedSeconds(at date: Date) -> TimeInterval {
        var total = accumulatedSeconds
        if let runningSince {
            total += max(0, date.timeIntervalSince(runningSince))
        }
        return total
    }
}

enum WorkoutFinishResult: Equatable {
    case saved
    case tooShort
    case missing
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
    var activeWorkout: ActiveWorkout?

    enum CodingKeys: String, CodingKey {
        case sessions, settings, claims, periodRewards, lastWeeklyKey, lastMonthlyKey, activeWorkout
    }

    init(
        sessions: [WorkoutSession],
        settings: AppSettings,
        claims: [RewardClaim],
        periodRewards: [PeriodReward],
        lastWeeklyKey: String? = nil,
        lastMonthlyKey: String? = nil,
        activeWorkout: ActiveWorkout? = nil
    ) {
        self.sessions = sessions
        self.settings = settings
        self.claims = claims
        self.periodRewards = periodRewards
        self.lastWeeklyKey = lastWeeklyKey
        self.lastMonthlyKey = lastMonthlyKey
        self.activeWorkout = activeWorkout
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        sessions = try container.decodeIfPresent([WorkoutSession].self, forKey: .sessions) ?? []
        settings = try container.decodeIfPresent(AppSettings.self, forKey: .settings) ?? .default
        claims = try container.decodeIfPresent([RewardClaim].self, forKey: .claims) ?? []
        periodRewards = try container.decodeIfPresent([PeriodReward].self, forKey: .periodRewards) ?? []
        lastWeeklyKey = try container.decodeIfPresent(String.self, forKey: .lastWeeklyKey)
        lastMonthlyKey = try container.decodeIfPresent(String.self, forKey: .lastMonthlyKey)
        activeWorkout = try container.decodeIfPresent(ActiveWorkout.self, forKey: .activeWorkout)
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
        case .challenge: return "今日"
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
