// Models/RitualSession.swift
// SwiftData persistence layer for the "Identity" streak system.

import Foundation
import SwiftData

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - RitualSession  (one row per calendar day the ritual was completed)
// ─────────────────────────────────────────────────────────────────────────────

@Model
final class RitualSession {
    /// Canonical day stamp: yyyy-MM-dd (used for deduplication)
    var dateStamp: String

    /// The affirmation text spoken during this session
    var affirmationText: String

    /// The gratitude response typed by the user
    var gratitudeText: String

    /// Whether speech verification passed
    var speechVerified: Bool

    /// Wall-clock time the ritual was completed
    var completedAt: Date

    init(
        dateStamp: String,
        affirmationText: String,
        gratitudeText: String,
        speechVerified: Bool,
        completedAt: Date = .now
    ) {
        self.dateStamp = dateStamp
        self.affirmationText = affirmationText
        self.gratitudeText = gratitudeText
        self.speechVerified = speechVerified
        self.completedAt = completedAt
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - IdentityProfile  (singleton row – the user's running score)
// ─────────────────────────────────────────────────────────────────────────────

@Model
final class IdentityProfile {
    /// Running total of completed days (the "Identity Score")
    var identityScore: Int

    /// Current consecutive-day streak
    var currentStreak: Int

    /// All-time best streak
    var longestStreak: Int

    /// Date stamp of the last completed ritual (yyyy-MM-dd)
    var lastCompletedStamp: String

    init() {
        identityScore = 0
        currentStreak = 0
        longestStreak = 0
        lastCompletedStamp = ""
    }

    // ── Streak Logic ──────────────────────────────────────────────────────────

    /// Call this after persisting a new RitualSession.
    func recordCompletion(for dateStamp: String) {
        let today = dateStamp
        guard today != lastCompletedStamp else { return } // already done today

        let wasYesterday = isYesterday(stamp: lastCompletedStamp, relativeTo: today)
        currentStreak = wasYesterday ? currentStreak + 1 : 1
        longestStreak = max(longestStreak, currentStreak)
        identityScore += 1
        lastCompletedStamp = today
    }

    private func isYesterday(stamp: String, relativeTo today: String) -> Bool {
        let fmt = DateFormatter.stampFormatter
        guard
            let prev = fmt.date(from: stamp),
            let todayDate = fmt.date(from: today)
        else { return false }
        let diff = Calendar.current.dateComponents([.day], from: prev, to: todayDate)
        return diff.day == 1
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - Helpers
// ─────────────────────────────────────────────────────────────────────────────

extension DateFormatter {
    static let stampFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        return f
    }()
}
