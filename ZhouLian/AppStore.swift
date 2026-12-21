import Foundation
@preconcurrency import UserNotifications

@MainActor
final class AppStore: ObservableObject {
    @Published private(set) var sessions: [WorkoutSession] = []
    @Published var settings: AppSettings = .default
    @Published private(set) var claims: [RewardClaim] = []
    @Published private(set) var periodRewards: [PeriodReward] = []
    @Published var now: Date = Date()

    private var lastWeeklyKey: String?
    private var lastMonthlyKey: String?

    private let fileURL: URL
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(fileURL: URL? = nil, now: Date = Date()) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            self.fileURL = folder.appendingPathComponent("zhoulian.json")
        }
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601
        self.now = now
        load()
        syncCurrentPeriodRewards()
    }

    var todaySession: WorkoutSession? {
        ChallengeEngine.sessionsOnDay(now, from: sessions).first
    }

    var currentGoal: Int {
        settings.currentGoal
    }

    var periodCompletedDays: Int {
        ChallengeEngine.completedDays(in: settings.period, of: now, from: sessions)
    }

    var weekCompletedDays: Int {
        ChallengeEngine.completedDays(inWeekOf: now, from: sessions)
    }

    var periodStatus: ChallengeStatus {
        ChallengeEngine.status(
            on: now,
            sessions: sessions,
            goal: currentGoal,
            period: settings.period
        )
    }

    var weekStatus: ChallengeStatus {
        periodStatus
    }

    var todayMinutes: Int {
        ChallengeEngine.durationMinutes(ChallengeEngine.sessionsOnDay(now, from: sessions))
    }

    var weekMinutes: Int {
        ChallengeEngine.durationMinutes(ChallengeEngine.sessionsInWeek(of: now, from: sessions))
    }

    var monthMinutes: Int {
        ChallengeEngine.durationMinutes(ChallengeEngine.sessionsInMonth(of: now, from: sessions))
    }

    var periodMinutes: Int {
        ChallengeEngine.durationMinutes(
            ChallengeEngine.sessionsInPeriod(settings.period, of: now, from: sessions)
        )
    }

    var monthCompletedDays: Int {
        ChallengeEngine.uniqueDays(in: ChallengeEngine.sessionsInMonth(of: now, from: sessions)).count
    }

    var currentRewardText: String {
        settings.rewardText
    }

    func session(on day: Date) -> WorkoutSession? {
        ChallengeEngine.sessionsOnDay(day, from: sessions).first
    }

    func rewardText(for date: Date) -> String {
        ChallengeEngine.rewardText(
            for: date,
            period: settings.period,
            rewards: periodRewards,
            defaultText: settings.rewardText,
            now: now
        )
    }

    func saveCheckIn(day: Date = Date(), start: Date, end: Date) -> String? {
        let startAt = DateRules.combine(day: day, time: start)
        let endAt = DateRules.combine(day: day, time: end)
        if let error = ChallengeEngine.validateTimes(start: startAt, end: endAt) {
            return error
        }
        let key = DateRules.dayKey(for: day)
        if let index = sessions.firstIndex(where: { $0.day == key }) {
            sessions[index].start = startAt
            sessions[index].end = endAt
        } else {
            sessions.append(WorkoutSession(id: UUID(), day: key, start: startAt, end: endAt))
        }
        persist()
        refreshReminder()
        return nil
    }

    func updateSettings(_ newSettings: AppSettings) {
        var sanitized = newSettings
        sanitized.weeklyGoal = min(7, max(1, newSettings.weeklyGoal))
        sanitized.monthlyGoal = min(31, max(1, newSettings.monthlyGoal))
        sanitized.rewardText = sanitizedReward(newSettings.rewardText)
        settings = sanitized
        persist()
        refreshReminder()
        syncCurrentPeriodRewards()
    }

    func updateCurrentReward(_ text: String) {
        settings.rewardText = sanitizedReward(text)
        upsertReward(settings.rewardText, period: .weekly, date: now)
        upsertReward(settings.rewardText, period: .monthly, date: now)
        persist()
    }

    func claimReward() -> Bool {
        guard ChallengeEngine.canClaimReward(
            on: now,
            sessions: sessions,
            goal: currentGoal,
            claims: claims,
            period: settings.period
        ) else { return false }
        claims.append(
            RewardClaim(
                periodKey: ChallengeEngine.periodKey(for: now, period: settings.period),
                claimedAt: now
            )
        )
        upsertReward(settings.rewardText, period: settings.period, date: now)
        persist()
        return true
    }

    func refreshClock() {
        applyClock(Date())
        refreshReminder()
    }

    func applyClock(_ date: Date) {
        now = date
        syncCurrentPeriodRewards()
    }

    private func sanitizedReward(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? AppSettings.default.rewardText : trimmed
    }

    private func syncCurrentPeriodRewards() {
        freezePeriodIfNeeded(period: .weekly, lastKey: &lastWeeklyKey)
        freezePeriodIfNeeded(period: .monthly, lastKey: &lastMonthlyKey)
        upsertReward(settings.rewardText, period: .weekly, date: now)
        upsertReward(settings.rewardText, period: .monthly, date: now)
        persist()
    }

    private func freezePeriodIfNeeded(period: ChallengePeriod, lastKey: inout String?) {
        let currentKey = ChallengeEngine.periodKey(for: now, period: period)
        if let previousKey = lastKey, previousKey < currentKey {
            if !periodRewards.contains(where: { $0.period == period && $0.periodKey == previousKey }) {
                periodRewards.append(PeriodReward(period: period, periodKey: previousKey, text: settings.rewardText))
            }
        }
        lastKey = currentKey
    }

    private func upsertReward(_ text: String, period: ChallengePeriod, date: Date) {
        let key = ChallengeEngine.periodKey(for: date, period: period)
        if let index = periodRewards.firstIndex(where: { $0.period == period && $0.periodKey == key }) {
            periodRewards[index].text = text
        } else {
            periodRewards.append(PeriodReward(period: period, periodKey: key, text: text))
        }
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let snapshot = try? decoder.decode(AppSnapshot.self, from: data) else { return }
        sessions = snapshot.sessions
        settings = snapshot.settings
        claims = snapshot.claims
        periodRewards = snapshot.periodRewards
        lastWeeklyKey = snapshot.lastWeeklyKey
        lastMonthlyKey = snapshot.lastMonthlyKey
    }

    private func persist() {
        let snapshot = AppSnapshot(
            sessions: sessions,
            settings: settings,
            claims: claims,
            periodRewards: periodRewards,
            lastWeeklyKey: lastWeeklyKey,
            lastMonthlyKey: lastMonthlyKey
        )
        guard let data = try? encoder.encode(snapshot) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    func refreshReminder() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["zhoulian.daily"])
        guard settings.reminderEnabled else { return }
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return }
            var components = DateComponents()
            components.hour = 20
            components.minute = 0
            let content = UNMutableNotificationContent()
            content.title = "周练"
            content.body = "今天还没打卡。练完后记得记下开始和结束时间。"
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            let request = UNNotificationRequest(identifier: "zhoulian.daily", content: content, trigger: trigger)
            UNUserNotificationCenter.current().add(request)
        }
    }
}
