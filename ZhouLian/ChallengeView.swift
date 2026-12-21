import SwiftUI

struct ChallengeView: View {
    @EnvironmentObject private var store: AppStore
    @Binding var showingCheckIn: Bool
    @State private var rewardDraft = ""
    @FocusState private var rewardFieldFocused: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                challengeCard
                if store.settings.period == .weekly {
                    weekStrip
                } else {
                    monthStrip
                }
                durationRow
                Button(store.todaySession == nil ? "今日打卡" : "修改今日记录") {
                    showingCheckIn = true
                }
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityLabel(store.todaySession == nil ? "今日打卡" : "修改今日记录")

                Text("当天完成一次训练，即算有效打卡")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity)

                rewardCard
            }
            .padding(18)
        }
        .onAppear { rewardDraft = store.currentRewardText }
        .onChange(of: store.currentRewardText) { _, newValue in
            if !rewardFieldFocused {
                rewardDraft = newValue
            }
        }
    }

    private var challengeCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(statusText)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.green)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Theme.greenSoft)
                    .clipShape(Capsule())
                Spacer()
                Text(DateRules.formatPeriodRange(store.now, period: store.settings.period))
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
            }

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(store.periodCompletedDays)")
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(Theme.green)
                Text("/ \(store.currentGoal) 天")
                    .font(.title3)
                    .foregroundStyle(Theme.muted)
            }

            Text(goalDescription)
                .foregroundStyle(Theme.muted)

            ProgressView(value: progress)
                .tint(Theme.green)

            Text(progressHint)
                .font(.footnote)
                .foregroundStyle(Theme.muted)
        }
        .padding(16)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Theme.line, lineWidth: 1)
        )
    }

    private var weekStrip: some View {
        let start = DateRules.startOfWeek(for: store.now)
        return HStack(spacing: 6) {
            ForEach(0..<7, id: \.self) { offset in
                let day = DateRules.calendar.date(byAdding: .day, value: offset, to: start) ?? start
                let done = store.session(on: day) != nil
                let isToday = DateRules.dayKey(for: day) == DateRules.dayKey(for: store.now)
                VStack(spacing: 6) {
                    Text(["一", "二", "三", "四", "五", "六", "日"][offset])
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                    ZStack {
                        Circle()
                            .fill(done ? Theme.green : Color.clear)
                            .overlay(Circle().stroke(isToday ? Theme.green : Theme.line, lineWidth: 1.5))
                            .frame(width: 34, height: 34)
                        if done {
                            Image(systemName: "checkmark")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.white)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private var monthStrip: some View {
        let days = DateRules.daysInMonth(for: store.now)
        let leading = days.first.map { DateRules.mondayBasedWeekdayIndex(for: $0) } ?? 0
        let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
        return VStack(spacing: 8) {
            HStack {
                ForEach(["一", "二", "三", "四", "五", "六", "日"], id: \.self) { label in
                    Text(label)
                        .font(.caption2)
                        .foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity)
                }
            }
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(0..<leading, id: \.self) { _ in
                    Color.clear.frame(height: 28)
                }
                ForEach(days, id: \.self) { day in
                    let done = store.session(on: day) != nil
                    let isToday = DateRules.dayKey(for: day) == DateRules.dayKey(for: store.now)
                    Text("\(DateRules.calendar.component(.day, from: day))")
                        .font(.caption2.weight(done ? .semibold : .regular))
                        .foregroundStyle(done ? Color.white : Theme.ink)
                        .frame(width: 28, height: 28)
                        .background(done ? Theme.green : Color.clear)
                        .clipShape(Circle())
                        .overlay(
                            Circle().stroke(isToday ? Theme.green : Color.clear, lineWidth: 1.5)
                        )
                }
            }
        }
        .padding(12)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Theme.line, lineWidth: 1)
        )
    }

    private var durationRow: some View {
        HStack(spacing: 8) {
            durationTile("今日", store.todayMinutes)
            durationTile("本周", store.weekMinutes)
            durationTile("本月", store.monthMinutes)
        }
    }

    private func durationTile(_ title: String, _ minutes: Int) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(Theme.muted)
            Text(DateRules.formatDuration(minutes))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.ink)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Theme.line, lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title)训练时长 \(DateRules.formatDuration(minutes))")
    }

    private var rewardCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("\(store.settings.period.currentTitle)挑战成功奖励")
                .font(.footnote)
                .foregroundStyle(Theme.muted)
            TextField("吃一顿火锅", text: $rewardDraft)
                .textFieldStyle(.roundedBorder)
                .focused($rewardFieldFocused)
                .onSubmit(saveReward)
                .accessibilityLabel("修改本期奖励")
            Button("保存奖励", action: saveReward)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.green)
                .accessibilityLabel("保存奖励")
            Text("修改后立即生效，已经过去的周期保持原来的奖励")
                .font(.caption)
                .foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Theme.line, lineWidth: 1)
        )
    }

    private func saveReward() {
        store.updateCurrentReward(rewardDraft)
        rewardDraft = store.currentRewardText
        rewardFieldFocused = false
    }

    private var progress: Double {
        guard store.currentGoal > 0 else { return 0 }
        return min(1, Double(store.periodCompletedDays) / Double(store.currentGoal))
    }

    private var statusText: String {
        switch store.periodStatus {
        case .inProgress: return "进行中"
        case .succeeded: return "已达标"
        case .failed: return "未完成"
        }
    }

    private var goalDescription: String {
        switch store.settings.period {
        case .weekly:
            return "7 天内完成 \(store.currentGoal) 次有效打卡"
        case .monthly:
            return "本月完成 \(store.currentGoal) 次有效打卡"
        }
    }

    private var progressHint: String {
        let remain = max(0, store.currentGoal - store.periodCompletedDays)
        let periodName = store.settings.period.currentTitle
        if remain == 0 {
            if DateRules.isSettlementDay(store.now, period: store.settings.period) {
                return "\(periodName)已达标，可以去领取奖励"
            }
            return store.settings.period == .weekly
                ? "本周已达标，周日可领取奖励"
                : "本月已达标，月末可领取奖励"
        }
        return "还差 \(remain) 天 · 剩余 \(ChallengeEngine.remainingDays(in: store.settings.period, of: store.now)) 天"
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Theme.green.opacity(configuration.isPressed ? 0.85 : 1))
            .clipShape(Capsule())
    }
}
