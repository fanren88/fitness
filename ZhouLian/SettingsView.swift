import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        VStack(spacing: 0) {
            PageHeader(leading: "设置")

            ScrollView {
                VStack(spacing: 12) {
                    periodPicker
                    goalRow
                    Toggle("打卡提醒", isOn: reminderBinding)
                        .padding(16)
                        .cardSurface()

                    Text(footerText)
                        .font(.footnote)
                        .foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 18)
            }
        }
        .background(Theme.background.ignoresSafeArea())
    }

    private var periodPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("挑战周期")
                .foregroundStyle(Theme.ink)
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
        .cardSurface()
    }

    private var goalRow: some View {
        HStack {
            Text("有效打卡")
                .foregroundStyle(Theme.ink)
            Spacer()
            Button {
                changeGoal(-1)
            } label: {
                Image(systemName: "minus")
                    .foregroundStyle(Theme.ink)
                    .frame(width: 32, height: 32)
                    .background(Theme.background)
                    .clipShape(Circle())
            }
            .accessibilityLabel("减少次数")
            Text("\(store.currentGoal) 次")
                .foregroundStyle(Theme.green)
                .font(.headline)
            Button {
                changeGoal(1)
            } label: {
                Image(systemName: "plus")
                    .foregroundStyle(Theme.ink)
                    .frame(width: 32, height: 32)
                    .background(Theme.background)
                    .clipShape(Circle())
            }
            .accessibilityLabel("增加次数")
        }
        .padding(16)
        .cardSurface()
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
            return "奖励在今日页修改，保存后立即生效。未完成挑战，则本周奖励不可领取。点 GO 开始训练，满 1 分钟后自动记录时长。"
        }
        return "奖励在今日页修改，保存后立即生效。未完成挑战，则本月奖励不可领取。点 GO 开始训练，满 1 分钟后自动记录时长。"
    }

    private func changePeriod(_ period: ChallengePeriod) {
        var next = store.settings
        next.period = period
        store.updateSettings(next)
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
}
