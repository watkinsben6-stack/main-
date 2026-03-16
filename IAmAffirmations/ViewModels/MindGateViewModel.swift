// ViewModels/MindGateViewModel.swift
// MVVM ViewModel driving the MindGate overlay.
// Coordinates SpeechRecognitionService, AppBlockingManager, and SwiftData.

import Foundation
import SwiftUI
import SwiftData
import Combine

@MainActor
final class MindGateViewModel: ObservableObject {

    // ── Published UI State ────────────────────────────────────────────────────
    @Published private(set) var affirmation: Affirmation
    @Published var gratitudeText: String = ""
    @Published private(set) var isUnlockable: Bool = false
    @Published private(set) var isComplete: Bool    = false
    @Published private(set) var identityScore: Int  = 0
    @Published private(set) var currentStreak: Int  = 0

    // ── Children ──────────────────────────────────────────────────────────────
    let speechService    = SpeechRecognitionService()
    let blockingManager  = AppBlockingManager.shared

    // ── SwiftData ─────────────────────────────────────────────────────────────
    private var modelContext: ModelContext?

    // ── Combine ───────────────────────────────────────────────────────────────
    private var bag = Set<AnyCancellable>()

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Init
    // ─────────────────────────────────────────────────────────────────────────

    init() {
        affirmation = AffirmationService.shared.todaysAffirmation
        bindUnlockConditions()
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Binding unlock gate
    // ─────────────────────────────────────────────────────────────────────────

    private func bindUnlockConditions() {
        // Unlock is available when BOTH:
        //  • speech state == .verified
        //  • gratitudeText has > 3 words
        Publishers.CombineLatest(
            speechService.$state,
            $gratitudeText
        )
        .map { state, gratitude -> Bool in
            let speechOK   = state == .verified
            let wordCount  = gratitude
                .split(whereSeparator: \.isWhitespace)
                .filter { !$0.isEmpty }
                .count
            return speechOK && wordCount > 3
        }
        .receive(on: RunLoop.main)
        .assign(to: &$isUnlockable)
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - SwiftData Injection
    // ─────────────────────────────────────────────────────────────────────────

    func inject(modelContext: ModelContext) {
        self.modelContext = modelContext
        fetchProfile()
    }

    private func fetchProfile() {
        guard let ctx = modelContext else { return }
        let descriptor = FetchDescriptor<IdentityProfile>()
        if let profile = try? ctx.fetch(descriptor).first {
            identityScore  = profile.identityScore
            currentStreak  = profile.currentStreak
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Speech
    // ─────────────────────────────────────────────────────────────────────────

    func requestSpeechPermissions() async {
        _ = await speechService.requestPermissions()
    }

    func startListening() {
        speechService.startListening(target: affirmation.text)
    }

    func stopListening() {
        speechService.stopListening()
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Unlock
    // ─────────────────────────────────────────────────────────────────────────

    func completeRitual() {
        guard isUnlockable, !isComplete else { return }
        isComplete = true

        // 1. Remove the app shield
        blockingManager.removeShield()

        // 2. Persist ritual session + update streak
        persistSession()

        // 3. Haptic confirmation
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }

    private func persistSession() {
        guard let ctx = modelContext else { return }

        let stamp = DateFormatter.stampFormatter.string(from: .now)

        // Save the session
        let session = RitualSession(
            dateStamp:      stamp,
            affirmationText: affirmation.text,
            gratitudeText:  gratitudeText,
            speechVerified: speechService.state == .verified
        )
        ctx.insert(session)

        // Update or create the profile singleton
        let descriptor = FetchDescriptor<IdentityProfile>()
        let profile: IdentityProfile
        if let existing = try? ctx.fetch(descriptor).first {
            profile = existing
        } else {
            profile = IdentityProfile()
            ctx.insert(profile)
        }
        profile.recordCompletion(for: stamp)
        identityScore = profile.identityScore
        currentStreak = profile.currentStreak

        try? ctx.save()
    }
}
