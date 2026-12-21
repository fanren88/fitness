import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.scenePhase) private var scenePhase
    @State private var page: AppPage = .challenge
    @State private var showingCheckIn = false
    @State private var showingWorkout = false

    var body: some View {
        TabView(selection: $page) {
            ChallengeView(showingCheckIn: $showingCheckIn, showingWorkout: $showingWorkout)
                .tabItem {
                    Label(AppPage.challenge.title, systemImage: page == .challenge ? "circle.circle.fill" : "circle.circle")
                }
                .tag(AppPage.challenge)

            CalendarView()
                .tabItem {
                    Label(AppPage.calendar.title, systemImage: "calendar")
                }
                .tag(AppPage.calendar)

            RewardView()
                .tabItem {
                    Label(AppPage.reward.title, systemImage: "gift")
                }
                .tag(AppPage.reward)

            SettingsView()
                .tabItem {
                    Label(AppPage.settings.title, systemImage: "gearshape")
                }
                .tag(AppPage.settings)
        }
        .tint(Theme.green)
        .sheet(isPresented: $showingCheckIn) {
            CheckInSheet()
                .environmentObject(store)
        }
        .fullScreenCover(isPresented: $showingWorkout) {
            WorkoutSessionView()
                .environmentObject(store)
        }
        .onAppear {
            store.refreshClock()
            showingWorkout = store.isWorkoutActive
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                store.refreshClock()
                if store.isWorkoutActive {
                    showingWorkout = true
                }
            }
        }
    }
}
