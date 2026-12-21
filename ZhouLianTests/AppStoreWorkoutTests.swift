import XCTest
@testable import ZhouLian

@MainActor
final class AppStoreWorkoutTests: XCTestCase {
    private func date(_ value: String) -> Date {
        let formatter = DateFormatter()
        formatter.calendar = DateRules.calendar
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = DateRules.calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.date(from: value)!
    }

    private func makeStore(now: Date) -> (AppStore, URL) {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("zhoulian-workout-\(UUID().uuidString).json")
        return (AppStore(fileURL: url, now: now), url)
    }

    func testFinishUnderOneMinuteDoesNotSave() {
        let start = date("2026-12-21 19:00:00")
        let (store, url) = makeStore(now: start)
        defer { try? FileManager.default.removeItem(at: url) }

        XCTAssertTrue(store.startWorkout(at: start))
        XCTAssertEqual(store.finishWorkout(at: date("2026-12-21 19:00:59")), .tooShort)
        XCTAssertNil(store.todaySession)
        XCTAssertFalse(store.isWorkoutActive)
        XCTAssertEqual(store.todayMinutes, 0)
    }

    func testFinishAtOneMinuteSavesActiveDuration() {
        let start = date("2026-12-21 19:00:00")
        let (store, url) = makeStore(now: start)
        defer { try? FileManager.default.removeItem(at: url) }

        XCTAssertTrue(store.startWorkout(at: start))
        XCTAssertEqual(store.finishWorkout(at: date("2026-12-21 19:01:00")), .saved)
        XCTAssertEqual(store.todaySession?.durationMinutes, 1)
        XCTAssertEqual(store.todayMinutes, 1)
        XCTAssertEqual(store.periodCompletedDays, 1)
    }

    func testPauseTimeIsExcludedFromDuration() {
        let start = date("2026-12-21 19:00:00")
        let (store, url) = makeStore(now: start)
        defer { try? FileManager.default.removeItem(at: url) }

        XCTAssertTrue(store.startWorkout(at: start))
        store.pauseWorkout(at: date("2026-12-21 19:00:40"))
        store.resumeWorkout(at: date("2026-12-21 19:05:40"))
        XCTAssertEqual(store.finishWorkout(at: date("2026-12-21 19:06:10")), .saved)
        XCTAssertEqual(store.todaySession?.activeSeconds, 70)
        XCTAssertEqual(store.todaySession?.durationMinutes, 1)
    }

    func testEditingUnchangedTimesKeepsPausedDuration() {
        let start = date("2026-12-21 19:00:00")
        let (store, url) = makeStore(now: start)
        defer { try? FileManager.default.removeItem(at: url) }

        XCTAssertTrue(store.startWorkout(at: start))
        store.pauseWorkout(at: date("2026-12-21 19:00:40"))
        store.resumeWorkout(at: date("2026-12-21 19:05:40"))
        XCTAssertEqual(store.finishWorkout(at: date("2026-12-21 19:06:10")), .saved)
        XCTAssertEqual(store.todaySession?.durationMinutes, 1)

        XCTAssertNil(store.saveCheckIn(day: start, start: start, end: date("2026-12-21 19:06:10")))
        XCTAssertEqual(store.todaySession?.activeSeconds, 70)
        XCTAssertEqual(store.todaySession?.durationMinutes, 1)

        XCTAssertNil(store.saveCheckIn(day: start, start: start, end: date("2026-12-21 19:10:00")))
        XCTAssertNil(store.todaySession?.activeSeconds)
        XCTAssertEqual(store.todaySession?.durationMinutes, 10)
    }

    func testActiveWorkoutSurvivesReload() {
        let start = date("2026-12-21 19:00:00")
        let (store, url) = makeStore(now: start)
        defer { try? FileManager.default.removeItem(at: url) }

        XCTAssertTrue(store.startWorkout(at: start))
        store.pauseWorkout(at: date("2026-12-21 19:00:20"))

        let reloaded = AppStore(fileURL: url, now: date("2026-12-21 19:10:00"))
        XCTAssertTrue(reloaded.isWorkoutActive)
        XCTAssertEqual(reloaded.activeWorkout?.isPaused, true)
        XCTAssertEqual(Int(reloaded.elapsedSeconds(at: date("2026-12-21 19:10:00"))), 20)
    }
}
