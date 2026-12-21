import Foundation
@preconcurrency import UserNotifications

@MainActor
final class AppStore: ObservableObject {
    @Published private(set) var sessions: [WorkoutSession] = []
    @Published var settings: AppSettings = .default
    @Published private(set) var claims: [RewardClaim] = []
    @Published var now: Date = Date()

    private let fileURL: URL
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(fileURL: URL? = nil) {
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
        load()
    }

    var todaySession: WorkoutSession? {
        ChallengeEngine.sessionsOnDay(now, from: sessions).first
    }

    var weekCompletedDays: Int {
        ChallengeEngine.completedDays(inWeekOf: now, from: sessions)
    }

    var weekStatus: ChallengeStatus {
        ChallengeEngine.status(on: now, sessions: sessions, goal: settings.weeklyGoal)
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

    var monthCompletedDays: Int {
        ChallengeEngine.uniqueDays(in: ChallengeEngine.sessionsInMonth(of: now, from: sessions)).count
    }

    func session(on day: Date) -> WorkoutSession? {
        ChallengeEngine.sessionsOnDay(day, from: sessions).first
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
        let trimmed = newSettings.rewardText.trimmingCharacters(in: .whitespacesAndNewlines)
        sanitized.rewardText = trimmed.isEmpty ? AppSettings.default.rewardText : trimmed
        settings = sanitized
        persist()
        refreshReminder()
    }

    func claimReward() -> Bool {
        guard ChallengeEngine.canClaimReward(
            on: now,
            sessions: sessions,
            goal: settings.weeklyGoal,
            claims: claims
        ) else { return false }
        claims.append(
            RewardClaim(
                weekStart: DateRules.dayKey(for: DateRules.startOfWeek(for: now)),
                claimedAt: now
            )
        )
        persist()
        return true
    }

    func refreshClock() {
        now = Date()
        refreshReminder()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let snapshot = try? decoder.decode(AppSnapshot.self, from: data) else { return }
        sessions = snapshot.sessions
        settings = snapshot.settings
        claims = snapshot.claims
    }

    private func persist() {
        let snapshot = AppSnapshot(sessions: sessions, settings: settings, claims: claims)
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
