// Views/MindGateView.swift
// The "Mindful Gate" – a full-screen, premium ritual overlay.
// Design language: deep black canvas · razor-thin lines · bold serif display type
// Follows Apple HIG 2026: depth layers, glassmorphism panels, intentional whitespace.

import SwiftUI
import SwiftData

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - MindGateView
// ─────────────────────────────────────────────────────────────────────────────

struct MindGateView: View {

    @Environment(\.modelContext) private var modelContext
    @StateObject private var vm = MindGateViewModel()

    // Entry animation
    @State private var hasAppeared   = false
    @State private var glowOpacity   = 0.0
    @State private var cardOffset: CGFloat = 60
    @State private var cardOpacity   = 0.0

    var body: some View {
        ZStack {
            // ── Background ────────────────────────────────────────────────────
            backgroundLayer

            // ── Content Card ──────────────────────────────────────────────────
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    headerSection
                    affirmationSection
                    speechSection
                    dividerLine
                    gratitudeSection
                    unlockButton
                    streakFooter
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 60)
            }
            .offset(y: cardOffset)
            .opacity(cardOpacity)

            // ── Completion Flash ──────────────────────────────────────────────
            if vm.isComplete {
                completionFlash
            }
        }
        .ignoresSafeArea()
        .onAppear(perform: onAppear)
        .onDisappear { vm.stopListening() }
        .task { await vm.requestSpeechPermissions() }
        .onAppear { vm.inject(modelContext: modelContext) }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Layers
    // ─────────────────────────────────────────────────────────────────────────

    private var backgroundLayer: some View {
        ZStack {
            Color.black
                .ignoresSafeArea()

            // Subtle radial glow from top-center
            RadialGradient(
                colors: [
                    Color.white.opacity(0.06),
                    Color.clear
                ],
                center: .init(x: 0.5, y: 0.15),
                startRadius: 0,
                endRadius: 340
            )
            .opacity(glowOpacity)
            .ignoresSafeArea()
        }
    }

    // ── Header ────────────────────────────────────────────────────────────────

    private var headerSection: some View {
        VStack(spacing: 6) {
            Spacer().frame(height: 72)   // top safe-area breathing room

            Text("I AM")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(Color(white: 0.45))
                .kerning(6)

            Rectangle()
                .fill(Color(white: 0.18))
                .frame(width: 1, height: 32)

            Text(greetingText)
                .font(.system(size: 13, weight: .regular, design: .default))
                .foregroundStyle(Color(white: 0.40))
                .kerning(1.5)

            Spacer().frame(height: 36)
        }
    }

    private var greetingText: String {
        let hour = Calendar.current.component(.hour, from: .now)
        switch hour {
        case 5..<12:  return "GOOD MORNING"
        case 12..<17: return "GOOD AFTERNOON"
        default:      return "GOOD EVENING"
        }
    }

    // ── Affirmation ───────────────────────────────────────────────────────────

    private var affirmationSection: some View {
        VStack(spacing: 24) {
            // Category chip
            Text(vm.affirmation.category.rawValue.uppercased())
                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                .foregroundStyle(Color(white: 0.30))
                .kerning(4)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .overlay(
                    RoundedRectangle(cornerRadius: 2)
                        .stroke(Color(white: 0.18), lineWidth: 0.5)
                )

            // The affirmation itself – large, bold, serif-ish system font
            Text(vm.affirmation.text)
                .font(.system(size: 28, weight: .bold, design: .serif))
                .foregroundStyle(Color.white)
                .lineSpacing(8)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Spacer().frame(height: 8)
        }
    }

    // ── Speech Section ────────────────────────────────────────────────────────

    private var speechSection: some View {
        VStack(spacing: 20) {
            // Live transcript (glassmorphism card)
            if vm.speechService.state == .listening || !vm.speechService.liveTranscript.isEmpty {
                transcriptCard
            }

            // Match progress arc
            if vm.speechService.matchScore > 0 {
                matchProgressView
            }

            // Record button
            micButton

            // State label
            speechStateLabel
        }
        .padding(.vertical, 32)
    }

    private var transcriptCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(.ultraThinMaterial)
                .environment(\.colorScheme, .dark)

            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color(white: 0.22), lineWidth: 0.5)

            Text(vm.speechService.liveTranscript.isEmpty
                 ? "Listening…"
                 : vm.speechService.liveTranscript)
                .font(.system(size: 15, weight: .regular, design: .default))
                .foregroundStyle(Color(white: 0.72))
                .multilineTextAlignment(.center)
                .padding(18)
        }
        .frame(minHeight: 72)
        .animation(.easeInOut(duration: 0.25), value: vm.speechService.liveTranscript)
    }

    private var matchProgressView: some View {
        let score = vm.speechService.matchScore
        let color: Color = score >= 0.75 ? .green : (score >= 0.4 ? .yellow : Color(white: 0.55))

        return VStack(spacing: 8) {
            // Arc
            ZStack {
                Circle()
                    .stroke(Color(white: 0.12), lineWidth: 3)
                    .frame(width: 54, height: 54)

                Circle()
                    .trim(from: 0, to: score)
                    .stroke(color, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .frame(width: 54, height: 54)
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 0.3), value: score)

                Text("\(Int(score * 100))%")
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundStyle(color)
            }

            Text("MATCH SCORE")
                .font(.system(size: 8, weight: .semibold, design: .monospaced))
                .foregroundStyle(Color(white: 0.35))
                .kerning(3)
        }
    }

    private var micButton: some View {
        let isListening = vm.speechService.state == .listening
        let isVerified  = vm.speechService.state == .verified

        return Button {
            if isListening {
                vm.stopListening()
            } else if !isVerified {
                vm.startListening()
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            }
        } label: {
            ZStack {
                // Outer ring (animated when listening)
                Circle()
                    .stroke(isListening ? Color.white.opacity(0.25) : Color(white: 0.15), lineWidth: 1)
                    .frame(width: 84, height: 84)
                    .scaleEffect(isListening ? 1.12 : 1.0)
                    .animation(
                        isListening
                            ? .easeInOut(duration: 1.0).repeatForever(autoreverses: true)
                            : .default,
                        value: isListening
                    )

                // Inner fill
                Circle()
                    .fill(isVerified
                          ? Color.green.opacity(0.15)
                          : (isListening ? Color.white.opacity(0.08) : Color(white: 0.08)))
                    .frame(width: 70, height: 70)
                    .overlay(
                        Circle().stroke(isVerified ? Color.green : Color(white: 0.22), lineWidth: 0.5)
                    )

                // Icon
                Image(systemName: isVerified
                      ? "checkmark"
                      : (isListening ? "stop.fill" : "mic"))
                    .font(.system(size: 22, weight: .light))
                    .foregroundStyle(isVerified ? .green : .white)
            }
        }
        .disabled(isVerified)
        .buttonStyle(.plain)
    }

    private var speechStateLabel: some View {
        Group {
            switch vm.speechService.state {
            case .idle:
                Text("Hold to speak your affirmation aloud")
                    .foregroundStyle(Color(white: 0.35))
            case .requesting:
                Text("Requesting permissions…")
                    .foregroundStyle(Color(white: 0.35))
            case .listening:
                Text("Listening… speak clearly")
                    .foregroundStyle(Color(white: 0.55))
            case .verified:
                Text("Verified  ✓")
                    .foregroundStyle(.green)
            case .failed(let msg):
                Text(msg)
                    .foregroundStyle(Color.red.opacity(0.8))
                    .multilineTextAlignment(.center)
            }
        }
        .font(.system(size: 12, weight: .regular, design: .default))
        .kerning(0.5)
        .animation(.easeInOut(duration: 0.3), value: vm.speechService.state)
    }

    // ── Divider ───────────────────────────────────────────────────────────────

    private var dividerLine: some View {
        HStack(spacing: 16) {
            Rectangle().fill(Color(white: 0.12)).frame(height: 0.5)
            Text("GRATITUDE")
                .font(.system(size: 8, weight: .semibold, design: .monospaced))
                .foregroundStyle(Color(white: 0.28))
                .kerning(4)
                .fixedSize()
            Rectangle().fill(Color(white: 0.12)).frame(height: 0.5)
        }
        .padding(.vertical, 8)
    }

    // ── Gratitude ─────────────────────────────────────────────────────────────

    private var gratitudeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("What are you grateful for right now?")
                .font(.system(size: 13, weight: .regular, design: .default))
                .foregroundStyle(Color(white: 0.40))
                .kerning(0.3)

            ZStack(alignment: .bottomTrailing) {
                // Glass text field
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(.ultraThinMaterial)
                        .environment(\.colorScheme, .dark)

                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(
                            vm.gratitudeWordCount > 3
                                ? Color.white.opacity(0.3)
                                : Color(white: 0.20),
                            lineWidth: 0.5
                        )
                        .animation(.easeInOut(duration: 0.2), value: vm.gratitudeWordCount)

                    TextField("", text: $vm.gratitudeText, axis: .vertical)
                        .font(.system(size: 16, weight: .regular, design: .default))
                        .foregroundStyle(Color.white)
                        .tint(Color.white)
                        .lineLimit(3...5)
                        .padding(16)
                }

                // Word count badge
                Text("\(vm.gratitudeWordCount) / 4+")
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .foregroundStyle(vm.gratitudeWordCount > 3
                                     ? Color.green.opacity(0.8)
                                     : Color(white: 0.30))
                    .padding(8)
            }
        }
        .padding(.vertical, 24)
    }

    // ── Unlock Button ─────────────────────────────────────────────────────────

    private var unlockButton: some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
            withAnimation(.spring(duration: 0.4)) {
                vm.completeRitual()
            }
        }) {
            HStack(spacing: 12) {
                Image(systemName: "lock.open")
                    .font(.system(size: 14, weight: .semibold))
                Text("UNLOCK MY DAY")
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .kerning(3)
            }
            .foregroundStyle(vm.isUnlockable ? .black : Color(white: 0.30))
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(vm.isUnlockable ? Color.white : Color(white: 0.10))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(vm.isUnlockable ? Color.clear : Color(white: 0.18), lineWidth: 0.5)
            )
        }
        .disabled(!vm.isUnlockable || vm.isComplete)
        .animation(.easeInOut(duration: 0.35), value: vm.isUnlockable)
        .padding(.vertical, 12)
    }

    // ── Streak Footer ─────────────────────────────────────────────────────────

    private var streakFooter: some View {
        HStack(spacing: 32) {
            streakStat(value: vm.currentStreak, label: "STREAK")
            Rectangle().fill(Color(white: 0.12)).frame(width: 0.5, height: 28)
            streakStat(value: vm.identityScore, label: "IDENTITY")
        }
        .padding(.top, 8)
        .padding(.bottom, 40)
    }

    private func streakStat(value: Int, label: String) -> some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.system(size: 26, weight: .bold, design: .monospaced))
                .foregroundStyle(Color.white)
            Text(label)
                .font(.system(size: 8, weight: .semibold, design: .monospaced))
                .foregroundStyle(Color(white: 0.30))
                .kerning(3)
        }
    }

    // ── Completion Flash ──────────────────────────────────────────────────────

    private var completionFlash: some View {
        Color.white
            .ignoresSafeArea()
            .opacity(0.9)
            .transition(.opacity)
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                    // Parent should dismiss this view
                }
            }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Appearance
    // ─────────────────────────────────────────────────────────────────────────

    private func onAppear() {
        guard !hasAppeared else { return }
        hasAppeared = true

        // Haptic
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()

        // Stagger animations
        withAnimation(.easeOut(duration: 0.8)) {
            glowOpacity = 1.0
        }
        withAnimation(.spring(response: 0.75, dampingFraction: 0.82).delay(0.1)) {
            cardOffset  = 0
            cardOpacity = 1.0
        }
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - ViewModel Word Count helper
// ─────────────────────────────────────────────────────────────────────────────

private extension MindGateViewModel {
    var gratitudeWordCount: Int {
        gratitudeText.split(whereSeparator: \.isWhitespace).filter { !$0.isEmpty }.count
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - Preview
// ─────────────────────────────────────────────────────────────────────────────

#Preview {
    MindGateView()
        .modelContainer(for: [RitualSession.self, IdentityProfile.self], inMemory: true)
}
