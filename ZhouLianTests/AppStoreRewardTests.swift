import XCTest
@testable import ZhouLian

@MainActor
final class AppStoreRewardTests: XCTestCase {
    private func date(_ value: String) -> Date {
        let formatter = DateFormatter()
        formatter.calendar = DateRules.calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = DateRules.calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter.date(from: value)!
    }

    func testHomeRewardUpdateAppliesNowAndKeepsPastWeek() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("zhoulian-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }

        let store = AppStore(fileURL: url, now: date("2026-12-16 12:00"))
        store.updateCurrentReward("吃一顿火锅")
        XCTAssertEqual(store.currentRewardText, "吃一顿火锅")
        XCTAssertEqual(store.rewardText(for: date("2026-12-16 12:00")), "吃一顿火锅")

        store.applyClock(date("2026-12-24 12:00"))
        store.updateCurrentReward("看一场电影")
        XCTAssertEqual(store.currentRewardText, "看一场电影")
        XCTAssertEqual(store.rewardText(for: date("2026-12-24 12:00")), "看一场电影")
        XCTAssertEqual(store.rewardText(for: date("2026-12-16 12:00")), "吃一顿火锅")

        var monthly = store.settings
        monthly.period = .monthly
        store.updateSettings(monthly)
        XCTAssertEqual(store.currentRewardText, "看一场电影")
        XCTAssertEqual(store.rewardText(for: date("2026-12-24 12:00")), "看一场电影")

        store.updateCurrentReward("去海边散步")
        XCTAssertEqual(store.currentRewardText, "去海边散步")
        XCTAssertEqual(store.rewardText(for: date("2026-12-24 12:00")), "去海边散步")
        XCTAssertEqual(store.rewardText(for: date("2026-12-16 12:00")), "去海边散步")

        store.applyClock(date("2027-01-04 12:00"))
        store.updateCurrentReward("买一双跑鞋")
        XCTAssertEqual(store.currentRewardText, "买一双跑鞋")
        XCTAssertEqual(store.rewardText(for: date("2027-01-04 12:00")), "买一双跑鞋")
        XCTAssertEqual(store.rewardText(for: date("2026-12-24 12:00")), "去海边散步")

        var weekly = store.settings
        weekly.period = .weekly
        store.updateSettings(weekly)
        XCTAssertEqual(store.currentRewardText, "买一双跑鞋")
        XCTAssertEqual(store.rewardText(for: date("2026-12-16 12:00")), "吃一顿火锅")
        XCTAssertEqual(store.rewardText(for: date("2026-12-24 12:00")), "去海边散步")

        let reloaded = AppStore(fileURL: url, now: date("2027-01-04 12:00"))
        XCTAssertEqual(reloaded.currentRewardText, "买一双跑鞋")
        var reloadedWeekly = reloaded.settings
        reloadedWeekly.period = .weekly
        reloaded.updateSettings(reloadedWeekly)
        XCTAssertEqual(reloaded.rewardText(for: date("2026-12-16 12:00")), "吃一顿火锅")
        XCTAssertEqual(reloaded.rewardText(for: date("2026-12-24 12:00")), "去海边散步")
    }
}
