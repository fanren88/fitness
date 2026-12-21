import Combine
import SwiftUI

struct WorkoutSessionView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var now = Date()
    @State private var tooShort = false
    @State private var frozenElapsedText: String?
    @State private var frozenStartText: String?
    @State private var frozenPaused = false

    private let timer = Timer.publish(every: 0.25, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 0) {
            Text(statusText)
                .font(.headline)
                .foregroundStyle(Theme.ink)
                .padding(.top, 28)

            Spacer()

            Text(frozenElapsedText ?? elapsedText)
                .font(.system(size: 64, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.ink)
                .monospacedDigit()
                .accessibilityLabel("已训练 \(frozenElapsedText ?? elapsedText)")

            Text("满 1 分钟后才会记入打卡")
                .font(.footnote)
                .foregroundStyle(Theme.muted)
                .padding(.top, 10)

            HStack(spacing: 28) {
                metric("开始", startText)
                metric("本周", "\(store.periodCompletedDays)/\(store.currentGoal)")
            }
            .padding(.top, 28)

            Spacer()

            Button(action: finish) {
                Text("结束")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 108, height: 108)
                    .background(Theme.green)
                    .clipShape(Circle())
            }
            .disabled(frozenElapsedText != nil)
            .accessibilityLabel("结束训练")
            .accessibilityIdentifier("finishWorkout")

            Button(isPaused ? "继续" : "暂停") {
                togglePause()
            }
            .font(.headline)
            .foregroundStyle(Theme.ink)
            .padding(.top, 18)
            .disabled(frozenElapsedText != nil)
            .accessibilityLabel(isPaused ? "继续训练" : "暂停训练")
            .accessibilityIdentifier("toggleWorkoutPause")

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background.ignoresSafeArea())
        .onReceive(timer) { date in
            now = date
        }
        .alert("未记录本次训练", isPresented: $tooShort) {
            Button("知道了") { dismiss() }
        } message: {
            Text("训练不足 1 分钟，可能是误点，所以没有记入。")
        }
        .interactiveDismissDisabled()
    }

    private var isPaused: Bool {
        frozenElapsedText != nil ? frozenPaused : (store.activeWorkout?.isPaused == true)
    }

    private var statusText: String {
        if frozenElapsedText != nil { return "训练已结束" }
        return isPaused ? "已暂停" : "训练进行中"
    }

    private var elapsedText: String {
        let total = Int(store.elapsedSeconds(at: now))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let seconds = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }

    private var startText: String {
        if let frozenStartText { return frozenStartText }
        guard let startedAt = store.activeWorkout?.startedAt else { return "—" }
        return DateRules.formatTime(startedAt)
    }

    private func metric(_ title: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(Theme.muted)
            Text(value)
                .font(.headline)
                .foregroundStyle(Theme.ink)
        }
        .frame(width: 88)
    }

    private func togglePause() {
        if store.activeWorkout?.isPaused == true {
            store.resumeWorkout()
        } else {
            store.pauseWorkout()
        }
        now = Date()
    }

    private func finish() {
        frozenPaused = store.activeWorkout?.isPaused == true
        frozenStartText = startText
        frozenElapsedText = elapsedText
        switch store.finishWorkout() {
        case .saved:
            dismiss()
        case .tooShort:
            tooShort = true
        case .missing:
            dismiss()
        }
    }
}
