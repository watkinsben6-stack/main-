// Services/AppBlockingManager.swift
// Orchestrates Family Controls, ManagedSettings, and DeviceActivity to
// shield selected apps until the morning ritual is complete.
//
// ┌─ HOW THE SHIELD WORKS ───────────────────────────────────────────────────┐
// │  1. User picks apps via FamilyActivityPicker → selection stored in       │
// │     ManagedSettingsStore (persistent across launches).                   │
// │  2. A DeviceActivitySchedule runs 05:00 – 23:59 every day.              │
// │  3. On .intervalDidStart the DeviceActivityMonitor extension calls       │
// │     AppBlockingManager.applyShield() via shared UserDefaults.            │
// │  4. After ritual completion, MindGateViewModel calls removeShield().     │
// └─────────────────────────────────────────────────────────────────────────┘

import Foundation
import FamilyControls
import ManagedSettings
import DeviceActivity
import Combine

// Keys stored in the shared App Group UserDefaults
private enum DefaultsKey {
    static let ritualCompletedToday = "ritualCompletedToday"   // Bool
    static let completedStamp       = "completedStamp"         // String yyyy-MM-dd
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - AppBlockingManager
// ─────────────────────────────────────────────────────────────────────────────

@MainActor
final class AppBlockingManager: ObservableObject {

    static let shared = AppBlockingManager()

    // ── Published ─────────────────────────────────────────────────────────────
    @Published private(set) var authorizationStatus: AuthorizationStatus = .notDetermined
    @Published var activitySelection = FamilyActivitySelection()
    @Published private(set) var isShielded = false

    // ── Private ───────────────────────────────────────────────────────────────
    private let store    = ManagedSettingsStore()
    private let center   = DeviceActivityCenter()
    private let defaults = UserDefaults(suiteName: "group.com.yourteam.IAmAffirmations")!

    // Activity name used with DeviceActivityCenter
    private let activityName = DeviceActivityName("com.yourteam.IAmAffirmations.morningBlock")

    private init() {
        authorizationStatus = AuthorizationCenter.shared.authorizationStatus
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Authorization
    // ─────────────────────────────────────────────────────────────────────────

    func requestAuthorization() async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            authorizationStatus = AuthorizationCenter.shared.authorizationStatus
        } catch {
            print("[AppBlockingManager] Authorization error: \(error)")
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Schedule
    // ─────────────────────────────────────────────────────────────────────────

    /// Start a daily DeviceActivity schedule that fires at 05:00 every day.
    /// The monitor extension handles .intervalDidStart by calling applyShield().
    func scheduleDaily() {
        // Only schedule if the ritual hasn't been completed today
        let todayStamp = DateFormatter.stampFormatter.string(from: .now)
        let done = defaults.bool(forKey: DefaultsKey.ritualCompletedToday)
        let stamp = defaults.string(forKey: DefaultsKey.completedStamp) ?? ""

        if done && stamp == todayStamp {
            // Already done – don't re-shield
            return
        }

        var wakeComponents = DateComponents()
        wakeComponents.hour   = 5
        wakeComponents.minute = 0

        var endComponents = DateComponents()
        endComponents.hour   = 23
        endComponents.minute = 59

        let schedule = DeviceActivitySchedule(
            intervalStart: wakeComponents,
            intervalEnd:   endComponents,
            repeats:       true
        )

        do {
            try center.startMonitoring(activityName, during: schedule)
            print("[AppBlockingManager] Monitoring scheduled.")
        } catch {
            print("[AppBlockingManager] Schedule error: \(error)")
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Shield
    // ─────────────────────────────────────────────────────────────────────────

    /// Applies the shield. Called by the DeviceActivityMonitor extension
    /// (and defensively from the main app on launch if ritual not done).
    func applyShield() {
        store.shield.applications         = activitySelection.applicationTokens.isEmpty ? nil : activitySelection.applicationTokens
        store.shield.applicationCategories = activitySelection.categoryTokens.isEmpty   ? nil : ShieldSettings.ActivityCategoryPolicy.specific(activitySelection.categoryTokens)
        isShielded = true
        print("[AppBlockingManager] Shield APPLIED.")
    }

    /// Removes the shield. Called after the ritual is complete.
    func removeShield() {
        store.shield.applications          = nil
        store.shield.applicationCategories = nil
        isShielded = false

        // Persist "done today"
        let stamp = DateFormatter.stampFormatter.string(from: .now)
        defaults.set(true,  forKey: DefaultsKey.ritualCompletedToday)
        defaults.set(stamp, forKey: DefaultsKey.completedStamp)
        defaults.synchronize()

        // Stop today's monitoring to avoid re-shielding mid-day
        center.stopMonitoring([activityName])
        print("[AppBlockingManager] Shield REMOVED. Ritual complete for \(stamp).")
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - State Rehydration
    // ─────────────────────────────────────────────────────────────────────────

    /// Call on app launch to restore correct shield state.
    func rehydrate() {
        let todayStamp = DateFormatter.stampFormatter.string(from: .now)
        let done  = defaults.bool(forKey: DefaultsKey.ritualCompletedToday)
        let stamp = defaults.string(forKey: DefaultsKey.completedStamp) ?? ""

        if done && stamp == todayStamp {
            // Ritual already done – make sure shield is off
            removeShield()
        } else {
            // New day or first launch – apply shield if apps selected
            if !activitySelection.applicationTokens.isEmpty ||
               !activitySelection.categoryTokens.isEmpty {
                applyShield()
            }
        }
    }
}
