// Views/StreakDashboardView.swift
// Home / Dashboard tab showing the Identity Score, streak calendar,
// and quick access to the Mindful Gate and App Settings.

import SwiftUI
import SwiftData

struct StreakDashboardView: View {

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \RitualSession.completedAt, order: .reverse)
    private var sessions: [RitualSession]

    @Query private var profiles: [IdentityProfile]
    private var profile: IdentityProfile? { profiles.first }

    @State private var showMindGate    = false
    @State private var appeared        = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    Spacer().frame(height: 60)
                    heroSection
                    statsRow
                    Divider().background(Color(white: 0.12)).padding(.vertical, 28)
                    recentSessionsList
                    Spacer().frame(height: 80)
                }
                .padding(.horizontal, 24)
            }
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 20)

            // Bottom CTA
            VStack {
                Spacer()
                beginRitualButton
                    .padding(.horizontal, 24)
                    .padding(.bottom, 32)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.85)) {
                appeared = true
            }
        }
        .fullScreenCover(isPresented: $showMindGate) {
            MindGateView()
                .onDisappear { showMindGate = false }
        }
    }

    // ── Hero ──────────────────────────────────────────────────────────────────

    private var heroSection: some View {
        VStack(spacing: 8) {
            Text("IDENTITY SCORE")
                .font(.system(size: 9, weight: .semibold, design: .monospaced))
                .foregroundStyle(Color(white: 0.30))
                .kerning(5)

            Text("\(profile?.identityScore ?? 0)")
                .font(.system(size: 80, weight: .bold, design: .monospaced))
                .foregroundStyle(.white)
                .contentTransition(.numericText())
                .animation(.spring(duration: 0.5), value: profile?.identityScore)

            Text("days completed")
                .font(.system(size: 13, weight: .regular))
                .foregroundStyle(Color(white: 0.35))
        }
        .padding(.bottom, 36)
    }

    // ── Stats Row ─────────────────────────────────────────────────────────────

    private var statsRow: some View {
        HStack(spacing: 0) {
            statCell(
                value: "\(profile?.currentStreak ?? 0)",
                label: "STREAK",
                icon: "flame"
            )
            Divider()
                .background(Color(white: 0.12))
                .frame(height: 50)
            statCell(
                value: "\(profile?.longestStreak ?? 0)",
                label: "BEST",
                icon: "trophy"
            )
            Divider()
                .background(Color(white: 0.12))
                .frame(height: 50)
            statCell(
                value: completedTodayText,
                label: "TODAY",
                icon: completedToday ? "checkmark.circle.fill" : "circle"
            )
        }
        .padding(.vertical, 20)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(white: 0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color(white: 0.12), lineWidth: 0.5)
                )
        )
    }

    private func statCell(value: String, label: String, icon: String) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .light))
                .foregroundStyle(Color(white: 0.40))
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .monospaced))
                .foregroundStyle(.white)
            Text(label)
                .font(.system(size: 8, weight: .semibold, design: .monospaced))
                .foregroundStyle(Color(white: 0.28))
                .kerning(2.5)
        }
        .frame(maxWidth: .infinity)
    }

    private var completedToday: Bool {
        let stamp = DateFormatter.stampFormatter.string(from: .now)
        return sessions.first?.dateStamp == stamp
    }

    private var completedTodayText: String {
        completedToday ? "Done" : "—"
    }

    // ── Recent Sessions ───────────────────────────────────────────────────────

    @ViewBuilder
    private var recentSessionsList: some View {
        if sessions.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "moon.stars")
                    .font(.system(size: 28, weight: .ultraLight))
                    .foregroundStyle(Color(white: 0.25))
                Text("No rituals completed yet.\nBegin your first session below.")
                    .font(.system(size: 13))
                    .foregroundStyle(Color(white: 0.32))
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }
            .padding(.top, 12)
        } else {
            VStack(alignment: .leading, spacing: 12) {
                Text("RECENT RITUALS")
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color(white: 0.28))
                    .kerning(4)

                ForEach(sessions.prefix(7)) { session in
                    sessionRow(session)
                }
            }
        }
    }

    private func sessionRow(_ session: RitualSession) -> some View {
        HStack(spacing: 14) {
            // Date column
            VStack(alignment: .leading, spacing: 2) {
                Text(formattedDate(session.completedAt))
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color(white: 0.55))
                Text(formattedTime(session.completedAt))
                    .font(.system(size: 10, weight: .regular, design: .monospaced))
                    .foregroundStyle(Color(white: 0.28))
            }
            .frame(width: 72, alignment: .leading)

            // Divider dot
            Circle()
                .fill(session.speechVerified ? Color.green : Color(white: 0.25))
                .frame(width: 5, height: 5)

            // Affirmation snippet
            Text(session.affirmationText)
                .font(.system(size: 12, weight: .regular))
                .foregroundStyle(Color(white: 0.42))
                .lineLimit(2)
                .multilineTextAlignment(.leading)

            Spacer()
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 14)
        .background(Color(white: 0.05))
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .stroke(Color(white: 0.10), lineWidth: 0.5)
        )
    }

    // ── Begin Ritual CTA ──────────────────────────────────────────────────────

    private var beginRitualButton: some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
            showMindGate = true
        }) {
            HStack(spacing: 12) {
                Image(systemName: "sun.horizon")
                    .font(.system(size: 15, weight: .semibold))
                Text(completedToday ? "RITUAL COMPLETE  ✓" : "BEGIN MORNING RITUAL")
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .kerning(2)
            }
            .foregroundStyle(completedToday ? Color(white: 0.40) : .black)
            .frame(maxWidth: .infinity)
            .frame(height: 58)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(completedToday ? Color(white: 0.10) : Color.white)
            )
        }
        .buttonStyle(.plain)
        .disabled(completedToday)
        .animation(.easeInOut(duration: 0.3), value: completedToday)
    }

    // ── Date Helpers ──────────────────────────────────────────────────────────

    private func formattedDate(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "MMM d"
        return f.string(from: date)
    }

    private func formattedTime(_ date: Date) -> String {
        let f = DateFormatter()
        f.timeStyle = .short
        return f.string(from: date)
    }
}

#Preview {
    StreakDashboardView()
        .modelContainer(for: [RitualSession.self, IdentityProfile.self], inMemory: true)
}
