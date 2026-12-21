import SwiftUI

struct CheckInSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var start = Date()
    @State private var end = Date()
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                DatePicker("开始时间", selection: $start, displayedComponents: .hourAndMinute)
                DatePicker("结束时间", selection: $end, displayedComponents: .hourAndMinute)

                HStack {
                    Text("本次时长")
                        .foregroundStyle(Theme.muted)
                    Spacer()
                    Text(durationText)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Theme.green)
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(Color(red: 0.60, green: 0.23, blue: 0.18))
                }

                Button("完成打卡") {
                    save()
                }
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityLabel("完成打卡")

                Spacer()
            }
            .padding(20)
            .background(Theme.background)
            .navigationTitle(store.todaySession == nil ? "今日打卡" : "修改今日记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
            .onAppear(perform: loadExisting)
        }
        .presentationDetents([.medium, .large])
    }

    private var durationMinutes: Int {
        if let session = store.todaySession,
           DateRules.formatTime(session.start) == DateRules.formatTime(start),
           DateRules.formatTime(session.end) == DateRules.formatTime(end) {
            return session.durationMinutes
        }
        let startAt = DateRules.combine(day: store.now, time: start)
        let endAt = DateRules.combine(day: store.now, time: end)
        return max(0, Int(endAt.timeIntervalSince(startAt) / 60))
    }

    private var durationText: String {
        durationMinutes > 0 ? "\(durationMinutes) 分钟" : "—"
    }

    private func loadExisting() {
        if let session = store.todaySession {
            start = session.start
            end = session.end
        } else {
            let calendar = DateRules.calendar
            end = store.now
            start = calendar.date(byAdding: .hour, value: -1, to: end) ?? end
        }
    }

    private func save() {
        if let error = store.saveCheckIn(start: start, end: end) {
            errorMessage = error
            return
        }
        dismiss()
    }
}
