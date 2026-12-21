import SwiftUI

struct CalendarView: View {
    @EnvironmentObject private var store: AppStore
    @State private var month = Date()
    @State private var selectedDay = Date()

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

    var body: some View {
        VStack(spacing: 0) {
            PageHeader(leading: "日历")

            ScrollView {
                VStack(spacing: 16) {
                    monthCard
                    detailCard
                    summaryCard
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 18)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .onAppear {
            month = store.now
            selectedDay = store.now
        }
    }

    private var monthCard: some View {
        VStack(spacing: 14) {
            HStack {
                Button {
                    shiftMonth(-1)
                } label: {
                    Image(systemName: "chevron.left")
                        .foregroundStyle(Theme.ink)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("上个月")

                Spacer()
                Text(DateRules.formatMonthTitle(month))
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                Spacer()

                Button {
                    shiftMonth(1)
                } label: {
                    Image(systemName: "chevron.right")
                        .foregroundStyle(Theme.ink)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("下个月")
            }

            HStack {
                ForEach(["一", "二", "三", "四", "五", "六", "日"], id: \.self) { label in
                    Text(label)
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(0..<leadingBlanks, id: \.self) { _ in
                    Color.clear.frame(height: 36)
                }
                ForEach(DateRules.daysInMonth(for: month), id: \.self) { day in
                    dayCell(day)
                }
            }

            HStack(spacing: 6) {
                Circle().fill(Theme.green).frame(width: 10, height: 10)
                Text("有效打卡")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
                Spacer()
            }
        }
        .padding(16)
        .cardSurface()
    }

    private var leadingBlanks: Int {
        guard let first = DateRules.daysInMonth(for: month).first else { return 0 }
        return DateRules.mondayBasedWeekdayIndex(for: first)
    }

    private func dayCell(_ day: Date) -> some View {
        let done = store.session(on: day) != nil
        let selected = DateRules.dayKey(for: day) == DateRules.dayKey(for: selectedDay)
        let isToday = DateRules.dayKey(for: day) == DateRules.dayKey(for: store.now)
        return Button {
            selectedDay = day
        } label: {
            Text("\(DateRules.calendar.component(.day, from: day))")
                .font(.subheadline.weight(done || selected ? .semibold : .regular))
                .foregroundStyle(done ? Color.white : Theme.ink)
                .frame(width: 36, height: 36)
                .background(done ? Theme.green : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(selected || isToday ? Theme.today : Color.clear, lineWidth: 1.5)
                )
        }
        .accessibilityLabel("\(DateRules.formatDayTitle(day))\(done ? "，已打卡" : "，未打卡")")
    }

    private var detailCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(DateRules.formatDayTitle(selectedDay))
                .font(.footnote)
                .foregroundStyle(Theme.muted)
            if let session = store.session(on: selectedDay) {
                Text("\(DateRules.formatTime(session.start)) – \(DateRules.formatTime(session.end))")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Theme.ink)
                Text("训练 \(session.durationMinutes) 分钟")
                    .foregroundStyle(Theme.muted)
            } else {
                Text("这一天还没有打卡")
                    .foregroundStyle(Theme.muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .cardSurface()
    }

    private var summaryCard: some View {
        let monthSessions = ChallengeEngine.sessionsInMonth(of: month, from: store.sessions)
        let days = ChallengeEngine.uniqueDays(in: monthSessions).count
        let minutes = ChallengeEngine.durationMinutes(monthSessions)
        return VStack(alignment: .leading, spacing: 6) {
            Text("本月有效打卡 \(days) 天")
                .font(.headline)
                .foregroundStyle(Theme.ink)
            Text("本月训练 \(minutes) 分钟")
                .foregroundStyle(Theme.muted)
            Text("\(store.settings.period.currentTitle)挑战 \(store.periodCompletedDays)/\(store.currentGoal)")
                .foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .cardSurface()
    }

    private func shiftMonth(_ value: Int) {
        if let next = DateRules.calendar.date(byAdding: .month, value: value, to: month) {
            month = next
            if DateRules.calendar.isDate(store.now, equalTo: next, toGranularity: .month) {
                selectedDay = store.now
            } else if let first = DateRules.daysInMonth(for: next).first {
                selectedDay = first
            }
        }
    }
}
