import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: AppStore
    @State private var page: AppPage = .challenge
    @State private var sidebarOpen = false
    @State private var showingCheckIn = false

    var body: some View {
        ZStack(alignment: .leading) {
            Theme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                header
                Group {
                    switch page {
                    case .challenge:
                        ChallengeView(showingCheckIn: $showingCheckIn)
                    case .calendar:
                        CalendarView()
                    case .reward:
                        RewardView()
                    case .settings:
                        SettingsView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }

            if sidebarOpen {
                HStack(spacing: 0) {
                    Color.clear.frame(width: 280)
                    Color.black.opacity(0.28)
                        .ignoresSafeArea()
                        .onTapGesture { sidebarOpen = false }
                        .accessibilityLabel("关闭菜单")
                }
            }

            SidebarView(page: $page, isOpen: $sidebarOpen)
                .offset(x: sidebarOpen ? 0 : -320)
                .animation(.easeInOut(duration: 0.22), value: sidebarOpen)
        }
        .gesture(edgeSwipe)
        .sheet(isPresented: $showingCheckIn) {
            CheckInSheet()
                .environmentObject(store)
        }
        .onAppear { store.refreshClock() }
    }

    private var header: some View {
        HStack {
            Button {
                sidebarOpen = true
            } label: {
                VStack(alignment: .leading, spacing: 5) {
                    Capsule().fill(Theme.ink).frame(width: 18, height: 2)
                    Capsule().fill(Theme.ink).frame(width: 12, height: 2)
                }
                .frame(width: 44, height: 44)
            }
            .accessibilityLabel("打开菜单")

            Spacer()
            Text(page.title)
                .font(.headline)
                .foregroundStyle(Theme.ink)
            Spacer()
            Color.clear.frame(width: 44, height: 44)
        }
        .padding(.horizontal, 12)
        .padding(.top, 4)
    }

    private var edgeSwipe: some Gesture {
        DragGesture(minimumDistance: 20)
            .onEnded { value in
                if value.startLocation.x < 28 && value.translation.width > 50 {
                    sidebarOpen = true
                } else if sidebarOpen && value.translation.width < -50 {
                    sidebarOpen = false
                }
            }
    }
}

struct SidebarView: View {
    @Binding var page: AppPage
    @Binding var isOpen: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("周练")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Theme.green)
                .padding(.bottom, 12)

            ForEach(AppPage.allCases) { item in
                Button {
                    page = item
                    isOpen = false
                } label: {
                    Text(item.title)
                        .font(.title3)
                        .foregroundStyle(page == item ? Theme.green : Theme.ink)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                        .background(page == item ? Theme.greenSoft : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .accessibilityLabel(item.title)
            }
            Spacer()
        }
        .padding(.top, 72)
        .padding(.horizontal, 18)
        .frame(width: 280)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Theme.surface)
        .ignoresSafeArea()
    }
}
