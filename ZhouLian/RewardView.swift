import SwiftUI

struct RewardView: View {
    @EnvironmentObject private var store: AppStore
    @State private var justClaimed = false
    @State private var rewardDraft = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 8) {
                    Text(statusTitle)
                        .font(.footnote)
                        .foregroundStyle(Theme.muted)
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("\(store.periodCompletedDays)")
                            .font(.system(size: 44, weight: .semibold))
                            .foregroundStyle(Theme.green)
                        Text("/ \(store.currentGoal) 天")
                            .foregroundStyle(Theme.muted)
                    }
                    Text(statusDetail)
                        .font(.footnote)
                        .foregroundStyle(Theme.muted)
                    Text("\(store.settings.period.currentTitle)已训练 \(DateRules.formatDuration(store.periodMinutes))")
                        .font(.footnote)
                        .foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity)
                .padding(18)
                .background(Theme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Theme.line, lineWidth: 1)
                )

                Text("你的奖励")
                    .foregroundStyle(Theme.gold)
                    .font(.headline)
                Text(store.currentRewardText)
                    .font(.largeTitle.weight(.semibold))
                    .foregroundStyle(Theme.green)
                    .multilineTextAlignment(.center)

                VStack(alignment: .leading, spacing: 8) {
                    Text("修改\(store.settings.period.currentTitle)奖励")
                        .font(.footnote)
                        .foregroundStyle(Theme.muted)
                    TextField("吃一顿火锅", text: $rewardDraft)
                        .textFieldStyle(.roundedBorder)
                    Button("保存\(store.settings.period.currentTitle)奖励") {
                        store.setReward(rewardDraft, for: store.now)
                        rewardDraft = store.currentRewardText
                    }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.green)
                    .accessibilityLabel("保存\(store.settings.period.currentTitle)奖励")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(Theme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Theme.line, lineWidth: 1)
                )

                Button(buttonTitle) {
                    if store.claimReward() {
                        justClaimed = true
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!canClaim)
                .opacity(canClaim ? 1 : 0.45)
                .accessibilityLabel(buttonTitle)

                Text(nextPeriodHint)
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
            }
            .padding(18)
        }
        .onAppear { rewardDraft = store.currentRewardText }
        .onChange(of: store.settings.period) { _, _ in
            justClaimed = false
            rewardDraft = store.currentRewardText
        }
    }

    private var claimed: Bool {
        ChallengeEngine.hasClaimed(on: store.now, claims: store.claims, period: store.settings.period) || justClaimed
    }

    private var canClaim: Bool {
        ChallengeEngine.canClaimReward(
            on: store.now,
            sessions: store.sessions,
            goal: store.currentGoal,
            claims: store.claims,
            period: store.settings.period
        )
    }

    private var statusTitle: String {
        let name = store.settings.period.currentTitle
        if claimed { return "\(name)奖励已领取" }
        switch store.periodStatus {
        case .inProgress: return "\(name)挑战进行中"
        case .succeeded: return "\(name)挑战已达标"
        case .failed: return "\(name)挑战未完成"
        }
    }

    private var statusDetail: String {
        if claimed { return "奖励已经记入本期完成记录" }
        if canClaim { return "今天可以领取奖励" }
        if store.periodStatus == .succeeded {
            return store.settings.period == .weekly ? "周日达标后可领取" : "月末达标后可领取"
        }
        if store.periodStatus == .failed { return "未完成挑战，本期奖励不可领取" }
        return store.settings.period == .weekly ? "周日达标后可领取" : "月末达标后可领取"
    }

    private var buttonTitle: String {
        if claimed { return "已领取" }
        if canClaim { return "领取奖励" }
        return "尚未达标"
    }

    private var nextPeriodHint: String {
        store.settings.period == .weekly ? "下周一开启新挑战" : "下月1日开启新挑战"
    }
}
