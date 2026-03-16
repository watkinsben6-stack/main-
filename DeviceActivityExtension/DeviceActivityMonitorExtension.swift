// DeviceActivityExtension/DeviceActivityMonitorExtension.swift
// Runs in a sandboxed extension process.
// Apple calls these callbacks at schedule boundaries – NOT in the main app.
//
// Build target: DeviceActivityMonitor extension
// Principal class: DeviceActivityMonitorExtension (set in extension's Info.plist)

import DeviceActivity
import ManagedSettings
import Foundation

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - Extension
// ─────────────────────────────────────────────────────────────────────────────

class DeviceActivityMonitorExtension: DeviceActivityMonitor {

    private let store    = ManagedSettingsStore()
    private let defaults = UserDefaults(suiteName: "group.com.yourteam.IAmAffirmations")!

    // ── Schedule started (e.g. 05:00 AM trigger) ──────────────────────────────
    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)

        // Only shield if the ritual hasn't been completed today
        let todayStamp = DateFormatter.stampFormatter.string(from: .now)
        let done  = defaults.bool(forKey: "ritualCompletedToday")
        let stamp = defaults.string(forKey: "completedStamp") ?? ""

        guard !(done && stamp == todayStamp) else {
            print("[DeviceActivityMonitor] Ritual already done today – no shield.")
            return
        }

        applyShield()
    }

    // ── Schedule ended (11:59 PM) ─────────────────────────────────────────────
    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        // Midnight: lift the shield so apps work overnight
        removeShield()

        // Reset today's completion flag so tomorrow's session starts fresh
        defaults.set(false, forKey: "ritualCompletedToday")
        defaults.synchronize()
    }

    // ── Event threshold hit (unused for MVP) ─────────────────────────────────
    override func eventDidReachThreshold(
        _ event: DeviceActivityEvent.Name,
        activity: DeviceActivityName
    ) {
        super.eventDidReachThreshold(event, activity: activity)
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Shield Helpers
    // ─────────────────────────────────────────────────────────────────────────

    private func applyShield() {
        // Read the saved token set from shared defaults
        // Tokens are stored by AppBlockingManager when the user picks apps.
        // NOTE: FamilyActivitySelection cannot be directly read in extensions;
        // instead the main app writes a flag + ManagedSettings persists tokens.
        // The simplest MVP approach: ManagedSettingsStore retains the shield
        // across app restarts automatically – we just need to re-enable it.
        store.shield.applications = store.shield.applications   // re-arm existing tokens
        print("[DeviceActivityMonitor] Shield APPLIED at \(Date())")
    }

    private func removeShield() {
        store.shield.applications          = nil
        store.shield.applicationCategories = nil
        print("[DeviceActivityMonitor] Shield REMOVED at \(Date())")
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - DateFormatter shared helper (duplicated; extensions can't share code)
// ─────────────────────────────────────────────────────────────────────────────

private extension DateFormatter {
    static let stampFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale     = Locale(identifier: "en_US_POSIX")
        f.timeZone   = .current
        return f
    }()
}
