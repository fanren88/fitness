import SwiftUI

struct RewardView: View {
    @EnvironmentObject private var store: AppStore
    @State private var justClaimed = false

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 8) {
                    Text(statusTitle)
                        .font(.footnote)
                        .foregroundStyle(Theme.muted)
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("\(store.weekCompletedDays)")
                            .font(.system(size: 44, weight: .semibold))
                            .foregroundStyle(Theme.green)
                        Text("/ \(store.settings.weeklyGoal) 天")
                            .foregroundStyle(Theme.muted)
                    }
                    Text(statusDetail)
                        .font(.footnote)
                        .foregroundStyle(Theme.muted)
                    Text("本周已训练 \(DateRules.formatDuration(store.weekMinutes))")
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
                Text(store.settings.rewardText)
                    .font(.largeTitle.weight(.semibold))
                    .foregroundStyle(Theme.green)
                    .multilineTextAlignment(.center)

                Button(buttonTitle) {
                    if store.claimReward() {
                        justClaimed = true
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!canClaim)
                .opacity(canClaim ? 1 : 0.45)
                .accessibilityLabel(buttonTitle)

                Text("下周一开启新挑战")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
            }
            .padding(18)
        }
    }

    private var claimed: Bool {
        ChallengeEngine.hasClaimed(on: store.now, claims: store.claims) || justClaimed
    }

    private var canClaim: Bool {
        ChallengeEngine.canClaimReward(
            on: store.now,
            sessions: store.sessions,
            goal: store.settings.weeklyGoal,
            claims: store.claims
        )
    }

    private var statusTitle: String {
        if claimed { return "本周奖励已领取" }
        switch store.weekStatus {
        case .inProgress: return "本周挑战进行中"
        case .succeeded: return "本周挑战已达标"
        case .failed: return "本周挑战未完成"
        }
    }

    private var statusDetail: String {
        if claimed { return "奖励已经记入本周完成记录" }
        if canClaim { return "今天可以领取奖励" }
        if store.weekStatus == .succeeded { return "周日达标后可领取" }
        if store.weekStatus == .failed { return "未完成挑战，本周奖励不可领取" }
        return "周日达标后可领取"
    }

    private var buttonTitle: String {
        if claimed { return "已领取" }
        if canClaim { return "领取奖励" }
        return "尚未达标"
    }
}
