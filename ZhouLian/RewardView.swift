import SwiftUI

struct RewardView: View {
    @EnvironmentObject private var store: AppStore
    @State private var justClaimed = false

    var body: some View {
        VStack(spacing: 0) {
            PageHeader(leading: "奖励")

            ScrollView {
                VStack(spacing: 18) {
                    VStack(spacing: 8) {
                        Text(statusTitle)
                            .font(.footnote)
                            .foregroundStyle(Theme.muted)
                        Text("\(store.periodCompletedDays)/\(store.currentGoal)")
                            .font(.system(size: 48, weight: .semibold))
                            .foregroundStyle(Theme.ink)
                        Text(statusDetail)
                            .font(.footnote)
                            .foregroundStyle(Theme.muted)
                        Text("\(store.settings.period.currentTitle)已训练 \(store.periodMinutes) 分钟")
                            .font(.footnote)
                            .foregroundStyle(Theme.muted)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(20)
                    .cardSurface()

                    VStack(spacing: 8) {
                        Text("完成后可领取")
                            .font(.footnote)
                            .foregroundStyle(Theme.muted)
                        Text(store.currentRewardText)
                            .font(.largeTitle.weight(.semibold))
                            .foregroundStyle(Theme.ink)
                            .multilineTextAlignment(.center)
                        Text("奖励在今日页修改")
                            .font(.footnote)
                            .foregroundStyle(Theme.muted)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)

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
                .padding(.horizontal, 16)
                .padding(.bottom, 18)
            }
        }
        .background(Theme.background.ignoresSafeArea())
        .onChange(of: store.settings.period) { _, _ in
            justClaimed = false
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
