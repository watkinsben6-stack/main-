// App/IAmAffirmationsApp.swift
// Entry point. Configures SwiftData container, global appearance,
// and rehydrates the App Blocking shield state on launch.

import SwiftUI
import SwiftData

@main
struct IAmAffirmationsApp: App {

    // ── SwiftData ─────────────────────────────────────────────────────────────
    private let container: ModelContainer = {
        let schema = Schema([RitualSession.self, IdentityProfile.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("SwiftData container failed: \(error)")
        }
    }()

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Scene
    // ─────────────────────────────────────────────────────────────────────────

    var body: some Scene {
        WindowGroup {
            ContentView()
                .modelContainer(container)
                .preferredColorScheme(.dark)
                .onAppear(perform: configureAppearance)
                .task { await onLaunch() }
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Launch Tasks
    // ─────────────────────────────────────────────────────────────────────────

    @MainActor
    private func onLaunch() async {
        // 1. Pre-load affirmations from JSON
        _ = AffirmationService.shared.all

        // 2. Rehydrate shield (apply or lift based on today's ritual status)
        AppBlockingManager.shared.rehydrate()
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Global UIKit Appearance
    // ─────────────────────────────────────────────────────────────────────────

    private func configureAppearance() {
        // Navigation bar
        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithOpaqueBackground()
        navAppearance.backgroundColor = UIColor(white: 0.04, alpha: 1)
        navAppearance.titleTextAttributes = [
            .foregroundColor: UIColor.white,
            .font: UIFont.systemFont(ofSize: 13, weight: .semibold)
        ]
        navAppearance.shadowColor = UIColor(white: 0.15, alpha: 1)
        UINavigationBar.appearance().standardAppearance    = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance  = navAppearance
        UINavigationBar.appearance().compactAppearance     = navAppearance

        // TextField tint (caret colour)
        UITextField.appearance().tintColor = .white

        // TextEditor tint
        UITextView.appearance().tintColor = .white
    }
}
