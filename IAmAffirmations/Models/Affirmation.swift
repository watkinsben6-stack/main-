// Models/Affirmation.swift
// Lightweight value type decoded from affirmations.json

import Foundation

struct Affirmation: Codable, Identifiable, Hashable {
    let id: Int
    let text: String
    let author: String?
    let category: AffirmationCategory
}

enum AffirmationCategory: String, Codable, CaseIterable {
    case identity    = "identity"
    case resilience  = "resilience"
    case abundance   = "abundance"
    case purpose     = "purpose"
    case mindset     = "mindset"
}
