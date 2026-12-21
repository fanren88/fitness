import SwiftUI

struct ChallengeView: View {
    @EnvironmentObject private var store: AppStore
    @Binding var showingCheckIn: Bool
    @Binding var showingWorkout: Bool
    @State private var rewardDraft = ""
    @FocusState private var rewardFieldFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            PageHeader(leading: "今日")

            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 14) {
                        ringRow
                        weekStrip
                        todayPlan
                        rewardCard
                            .id("reward")
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                }
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: rewardFieldFocused) { _, focused in
                    if focused {
                        withAnimation {
                            proxy.scrollTo("reward", anchor: .center)
                        }
                    }
                }
            }

            if !rewardFieldFocused {
                goButton
                    .padding(.bottom, 10)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .onAppear { rewardDraft = store.currentRewardText }
        .onChange(of: store.currentRewardText) { _, newValue in
            if !rewardFieldFocused {
                rewardDraft = newValue
            }
        }
    }

    private var ringRow: some View {
        HStack(spacing: 10) {
            RingMetric(
                progress: progress,
                value: "\(store.periodCompletedDays)/\(store.currentGoal)",
                caption: "\(store.settings.period.currentTitle)次数",
                color: Theme.lime
            )
            RingMetric(
                progress: minuteProgress(store.todayMinutes, scale: 60),
                value: "\(store.todayMinutes)",
                caption: "今日分钟",
                color: Theme.cyan
            )
            RingMetric(
                progress: minuteProgress(periodMinutes, scale: periodMinuteScale),
                value: "\(periodMinutes)",
                caption: "\(store.settings.period.currentTitle)分钟",
                color: Theme.purple
            )
        }
    }

    private var weekStrip: some View {
        let start = DateRules.startOfWeek(for: store.now)
        return HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { offset in
                let day = DateRules.calendar.date(byAdding: .day, value: offset, to: start) ?? start
                let done = store.session(on: day) != nil
                let isToday = DateRules.dayKey(for: day) == DateRules.dayKey(for: store.now)
                VStack(spacing: 8) {
                    Text(["一", "二", "三", "四", "五", "六", "日"][offset])
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                    Text("\(DateRules.calendar.component(.day, from: day))")
                        .font(.subheadline.weight(isToday || done ? .semibold : .regular))
                        .foregroundStyle(isToday ? Color.white : Theme.ink)
                        .frame(width: 34, height: 34)
                        .background(isToday ? Theme.today : (done ? Theme.greenSoft : Color.clear))
                        .clipShape(Circle())
                    Circle()
                        .fill(done ? Theme.green : Color.clear)
                        .frame(width: 5, height: 5)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(DateRules.formatDayTitle(day))\(done ? "，已打卡" : "，未打卡")")
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 14)
        .cardSurface()
    }

    private var todayPlan: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("今日安排")
                .font(.headline)
                .foregroundStyle(Theme.ink)

            if let session = store.todaySession {
                HStack(alignment: .top, spacing: 12) {
                    Circle()
                        .fill(Theme.green)
                        .frame(width: 22, height: 22)
                        .overlay {
                            Image(systemName: "checkmark")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.white)
                        }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("已完成")
                            .font(.headline)
                            .foregroundStyle(Theme.ink)
                        Text("\(session.durationMinutes) 分钟")
                            .foregroundStyle(Theme.ink)
                        Text("\(DateRules.formatTime(session.start)) – \(DateRules.formatTime(session.end))")
                            .font(.footnote)
                            .foregroundStyle(Theme.muted)
                    }
                    Spacer()
                }
            } else if store.isWorkoutActive {
                HStack(alignment: .top, spacing: 12) {
                    Circle()
                        .fill(Theme.greenSoft)
                        .frame(width: 22, height: 22)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(store.activeWorkout?.isPaused == true ? "训练已暂停" : "训练进行中")
                            .font(.headline)
                            .foregroundStyle(Theme.ink)
                        Text("点 GO 回到计时页，满 1 分钟后结束才会记入")
                            .font(.footnote)
                            .foregroundStyle(Theme.muted)
                    }
                    Spacer()
                }
            } else {
                HStack(alignment: .top, spacing: 12) {
                    Circle()
                        .stroke(Theme.line, lineWidth: 2)
                        .frame(width: 22, height: 22)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("今天还没打卡")
                            .font(.headline)
                            .foregroundStyle(Theme.ink)
                        Text("点 GO 开始训练，满 1 分钟后自动记录")
                            .font(.footnote)
                            .foregroundStyle(Theme.muted)
                    }
                    Spacer()
                }
            }

            Text(progressHint)
                .font(.footnote)
                .foregroundStyle(Theme.muted)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
    }

    private var rewardCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("\(store.settings.period.currentTitle)奖励")
                .font(.footnote)
                .foregroundStyle(Theme.muted)
            TextField("吃一顿火锅", text: $rewardDraft)
                .textFieldStyle(.roundedBorder)
                .focused($rewardFieldFocused)
                .onSubmit(saveReward)
                .toolbar {
                    ToolbarItemGroup(placement: .keyboard) {
                        Spacer()
                        Button("保存奖励", action: saveReward)
                    }
                }
                .accessibilityLabel("修改本期奖励")
            Button("保存奖励", action: saveReward)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.green)
                .accessibilityLabel("保存奖励")
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardSurface()
    }

    private var goButton: some View {
        Button {
            if store.todaySession != nil {
                showingCheckIn = true
            } else {
                store.startWorkout()
                showingWorkout = true
            }
        } label: {
            Text("GO")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 84, height: 84)
                .background(Theme.green)
                .clipShape(Circle())
                .shadow(color: Theme.green.opacity(0.35), radius: 12, y: 6)
        }
        .accessibilityLabel(goAccessibilityLabel)
        .accessibilityIdentifier("goWorkout")
    }

    private var goAccessibilityLabel: String {
        if store.todaySession != nil { return "修改今日记录" }
        if store.isWorkoutActive { return "回到训练" }
        return "开始训练"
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

    private var periodMinutes: Int {
        store.settings.period == .weekly ? store.weekMinutes : store.monthMinutes
    }

    private var periodMinuteScale: Int {
        store.settings.period == .weekly ? 180 : 720
    }

    private func minuteProgress(_ minutes: Int, scale: Int) -> Double {
        guard scale > 0 else { return 0 }
        return min(1, Double(minutes) / Double(scale))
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
        return "还差 \(remain) 次 · 剩余 \(ChallengeEngine.remainingDays(in: store.settings.period, of: store.now)) 天"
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
