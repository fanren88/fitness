import SwiftUI

struct ChallengeView: View {
    @EnvironmentObject private var store: AppStore
    @Binding var showingCheckIn: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                challengeCard
                weekStrip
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
                Text(DateRules.formatWeekRange(store.now))
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
            }

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(store.weekCompletedDays)")
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(Theme.green)
                Text("/ \(store.settings.weeklyGoal) 天")
                    .font(.title3)
                    .foregroundStyle(Theme.muted)
            }

            Text("7 天内完成 \(store.settings.weeklyGoal) 次有效打卡")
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
        VStack(alignment: .leading, spacing: 6) {
            Text("挑战成功奖励")
                .font(.footnote)
                .foregroundStyle(Theme.muted)
            Text(store.settings.rewardText)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.ink)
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

    private var progress: Double {
        guard store.settings.weeklyGoal > 0 else { return 0 }
        return min(1, Double(store.weekCompletedDays) / Double(store.settings.weeklyGoal))
    }

    private var statusText: String {
        switch store.weekStatus {
        case .inProgress: return "进行中"
        case .succeeded: return "已达标"
        case .failed: return "未完成"
        }
    }

    private var progressHint: String {
        let remain = max(0, store.settings.weeklyGoal - store.weekCompletedDays)
        if remain == 0 {
            return DateRules.isSunday(store.now) ? "本周已达标，可以去领取奖励" : "本周已达标，周日可领取奖励"
        }
        return "还差 \(remain) 天 · 剩余 \(ChallengeEngine.remainingDays(inWeekOf: store.now)) 天"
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
