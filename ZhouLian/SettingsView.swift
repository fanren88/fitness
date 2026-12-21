import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: AppStore
    @State private var rewardText = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                settingsRow("挑战周期", value: "每周")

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
                    Text("\(store.settings.weeklyGoal) 次")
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

                VStack(alignment: .leading, spacing: 8) {
                    Text("成功奖励")
                    TextField("吃一顿火锅", text: $rewardText)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit(saveReward)
                    Button("保存奖励") { saveReward() }
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.green)
                }
                .padding(16)
                .background(Theme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Theme.line, lineWidth: 1)
                )

                Toggle("打卡提醒", isOn: reminderBinding)
                    .padding(16)
                    .background(Theme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(Theme.line, lineWidth: 1)
                    )

                Text("未完成挑战，则本周奖励不可领取。时长会按每次打卡的开始和结束时间累计。")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(18)
        }
        .onAppear { rewardText = store.settings.rewardText }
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

    private func settingsRow(_ title: String, value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).foregroundStyle(Theme.muted)
        }
        .padding(16)
        .background(Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Theme.line, lineWidth: 1)
        )
    }

    private func changeGoal(_ delta: Int) {
        var next = store.settings
        next.weeklyGoal += delta
        store.updateSettings(next)
    }

    private func saveReward() {
        var next = store.settings
        next.rewardText = rewardText
        store.updateSettings(next)
        rewardText = store.settings.rewardText
    }
}
