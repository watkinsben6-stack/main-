// Views/ContentView.swift
// Root tab container. Two tabs: Dashboard + Shield Settings.

import SwiftUI

struct ContentView: View {

    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {

            // ── Tab 1: Dashboard / Streak ──────────────────────────────────────
            StreakDashboardView()
                .tabItem {
                    Label("Today", systemImage: "sun.horizon")
                }
                .tag(0)

            // ── Tab 2: App Shield Settings ────────────────────────────────────
            NavigationStack {
                AppSelectionView()
                    .navigationTitle("The Shield")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbarBackground(Color.black, for: .navigationBar)
                    .toolbarColorScheme(.dark, for: .navigationBar)
            }
            .tabItem {
                Label("Shield", systemImage: "shield")
            }
            .tag(1)
        }
        .tint(.white)
        // Force dark tab bar with custom look
        .onAppear {
            let appearance = UITabBarAppearance()
            appearance.configureWithOpaqueBackground()
            appearance.backgroundColor = UIColor(white: 0.04, alpha: 1)
            appearance.stackedLayoutAppearance.normal.iconColor    = UIColor(white: 0.35, alpha: 1)
            appearance.stackedLayoutAppearance.normal.titleTextAttributes = [
                .foregroundColor: UIColor(white: 0.35, alpha: 1)
            ]
            appearance.stackedLayoutAppearance.selected.iconColor    = .white
            appearance.stackedLayoutAppearance.selected.titleTextAttributes = [
                .foregroundColor: UIColor.white
            ]
            UITabBar.appearance().standardAppearance = appearance
            UITabBar.appearance().scrollEdgeAppearance = appearance
        }
    }
}

#Preview {
    ContentView()
}
