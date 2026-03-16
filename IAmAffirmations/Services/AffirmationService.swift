// Services/AffirmationService.swift
// Loads affirmations from the bundled JSON and vends a deterministic-but-varied
// daily affirmation so the user sees a different one each calendar day.

import Foundation

final class AffirmationService {

    static let shared = AffirmationService()
    private init() { load() }

    private(set) var all: [Affirmation] = []

    // ── Loading ───────────────────────────────────────────────────────────────

    private func load() {
        guard
            let url  = Bundle.main.url(forResource: "affirmations", withExtension: "json"),
            let data = try? Data(contentsOf: url)
        else {
            assertionFailure("affirmations.json missing from bundle.")
            return
        }
        all = (try? JSONDecoder().decode([Affirmation].self, from: data)) ?? []
    }

    // ── Daily Affirmation ─────────────────────────────────────────────────────
    // Uses the day-of-year so the same affirmation is shown all day,
    // but rotates the full 50-item list over time.

    var todaysAffirmation: Affirmation {
        guard !all.isEmpty else {
            return Affirmation(
                id: 0,
                text: "I am capable of extraordinary things.",
                author: nil,
                category: .identity
            )
        }
        let dayOfYear = Calendar.current.ordinality(of: .day, in: .year, for: .now) ?? 1
        let index = (dayOfYear - 1) % all.count
        return all[index]
    }

    // ── Category Filtering ────────────────────────────────────────────────────

    func affirmations(for category: AffirmationCategory) -> [Affirmation] {
        all.filter { $0.category == category }
    }
}
