import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: AppStore
    @State private var defaultRewardText = ""
    @State private var currentRewardText = ""
    @State private var nextRewardText = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                periodPicker

                HStack {
                    Text("有效打卡")
                    Spacer()
                    Button {
                        changeGoal(-1)
                    } label: {
                        Image(systemName: "minus")
                            .frame(width: 32, height: 32)
                    }
                    .accessibilityLabel("减少次数")
                    Text("\(store.currentGoal) 次")
                        .foregroundStyle(Theme.green)
                        .font(.headline)
                    Button {
                        changeGoal(1)
                    } label: {
                        Image(systemName: "plus")
                            .frame(width: 32, height: 32)
                    }
                    .accessibilityLabel("增加次数")
                }
                .padding(16)
                .background(Theme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Theme.line, lineWidth: 1)
                )

                rewardEditor(
                    title: "\(store.settings.period.currentTitle)奖励",
                    text: $currentRewardText,
                    saveTitle: "保存\(store.settings.period.currentTitle)奖励",
                    action: saveCurrentReward
                )

                rewardEditor(
                    title: "\(store.settings.period.nextTitle)奖励",
                    text: $nextRewardText,
                    saveTitle: "保存\(store.settings.period.nextTitle)奖励",
                    action: saveNextReward
                )

                rewardEditor(
                    title: "默认奖励",
                    text: $defaultRewardText,
                    saveTitle: "保存默认奖励",
                    action: saveDefaultReward
                )

                Toggle("打卡提醒", isOn: reminderBinding)
                    .padding(16)
                    .background(Theme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(Theme.line, lineWidth: 1)
                    )

                Text(footerText)
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(18)
        }
        .onAppear(perform: loadRewardFields)
        .onChange(of: store.settings.period) { _, _ in
            loadRewardFields()
        }
    }

    private var periodPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("挑战周期")
            HStack(spacing: 8) {
                ForEach(ChallengePeriod.allCases) { period in
                    Button {
                        changePeriod(period)
                    } label: {
                        Text(period.title)
                            .font(.headline)
                            .foregroundStyle(store.settings.period == period ? Color.white : Theme.ink)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(store.settings.period == period ? Theme.green : Theme.greenSoft)
                            .clipShape(Capsule())
                    }
                    .accessibilityLabel(period.title)
                }
            }
        }
        .padding(16)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Theme.line, lineWidth: 1)
        )
    }

    private func rewardEditor(
        title: String,
        text: Binding<String>,
        saveTitle: String,
        action: @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
            TextField("吃一顿火锅", text: text)
                .textFieldStyle(.roundedBorder)
                .onSubmit(action)
            Button(saveTitle, action: action)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.green)
                .accessibilityLabel(saveTitle)
        }
        .padding(16)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Theme.line, lineWidth: 1)
        )
    }

    private var reminderBinding: Binding<Bool> {
        Binding(
            get: { store.settings.reminderEnabled },
            set: { enabled in
                var next = store.settings
                next.reminderEnabled = enabled
                store.updateSettings(next)
            }
        )
    }

    private var footerText: String {
        if store.settings.period == .weekly {
            return "未完成挑战，则本周奖励不可领取。每一周都可以单独设定奖励。时长会按每次打卡的开始和结束时间累计。"
        }
        return "未完成挑战，则本月奖励不可领取。每一月都可以单独设定奖励。时长会按每次打卡的开始和结束时间累计。"
    }

    private func loadRewardFields() {
        defaultRewardText = store.settings.rewardText
        currentRewardText = store.currentRewardText
        nextRewardText = store.nextRewardText
    }

    private func changePeriod(_ period: ChallengePeriod) {
        var next = store.settings
        next.period = period
        store.updateSettings(next)
        loadRewardFields()
    }

    private func changeGoal(_ delta: Int) {
        var next = store.settings
        if next.period == .weekly {
            next.weeklyGoal += delta
        } else {
            next.monthlyGoal += delta
        }
        store.updateSettings(next)
    }

    private func saveDefaultReward() {
        var next = store.settings
        next.rewardText = defaultRewardText
        store.updateSettings(next)
        defaultRewardText = store.settings.rewardText
        loadRewardFields()
    }

    private func saveCurrentReward() {
        store.setReward(currentRewardText, for: store.now)
        currentRewardText = store.currentRewardText
    }

    private func saveNextReward() {
        store.setReward(nextRewardText, for: store.nextPeriodDate)
        nextRewardText = store.nextRewardText
    }
}
