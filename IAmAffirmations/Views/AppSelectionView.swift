// Views/AppSelectionView.swift
// The App Discovery/Selection screen where the user picks which apps the
// Mindful Gate will shield each morning.
// Uses FamilyActivityPicker for native system-style app selection.

import SwiftUI
import FamilyControls

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - AppSelectionView
// ─────────────────────────────────────────────────────────────────────────────

struct AppSelectionView: View {

    @StateObject private var vm = AppSelectionViewModel()
    @State private var showClearConfirm = false
    @State private var appeared = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    pageHeader
                    authorizationBanner
                    selectionCard
                    scheduleToggle
                    selectedCountBadge
                    explanationFooter
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 60)
            }
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 30)
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $vm.isPickerPresented) {
            FamilyActivityPicker(selection: vm.selection)
                .preferredColorScheme(.dark)
        }
        .confirmationDialog(
            "Remove Shield?",
            isPresented: $showClearConfirm,
            titleVisibility: .visible
        ) {
            Button("Remove all blocked apps", role: .destructive) { vm.clearAll() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("All selected apps will be unblocked and the morning schedule will be cleared.")
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.82).delay(0.05)) {
                appeared = true
            }
            Task { await vm.authorize() }
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Sections
    // ─────────────────────────────────────────────────────────────────────────

    private var pageHeader: some View {
        VStack(spacing: 10) {
            Spacer().frame(height: 28)

            Text("THE SHIELD")
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundStyle(Color(white: 0.35))
                .kerning(6)

            Text("Choose Your\nDistractions")
                .font(.system(size: 32, weight: .bold, design: .serif))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)

            Text("These apps will be shielded every morning\nuntil you complete your ritual.")
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(Color(white: 0.40))
                .multilineTextAlignment(.center)
                .lineSpacing(4)

            Spacer().frame(height: 28)
        }
    }

    // ── Authorization Banner ──────────────────────────────────────────────────

    @ViewBuilder
    private var authorizationBanner: some View {
        if !vm.isAuthorized {
            GlassCard {
                VStack(spacing: 16) {
                    Image(systemName: "lock.shield")
                        .font(.system(size: 32, weight: .light))
                        .foregroundStyle(Color(white: 0.60))

                    Text("Screen Time Access Required")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)

                    Text("I Am uses Apple's Screen Time API to shield apps. Your data never leaves your device.")
                        .font(.system(size: 13))
                        .foregroundStyle(Color(white: 0.45))
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)

                    Button(action: {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        Task { await vm.authorize() }
                    }) {
                        Label("Enable Family Controls", systemImage: "checkmark.shield")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(Color.white)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
                .padding(24)
            }
            .padding(.bottom, 20)
        }
    }

    // ── Selection Card ────────────────────────────────────────────────────────

    private var selectionCard: some View {
        GlassCard {
            VStack(spacing: 20) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Blocked Apps & Categories")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                        Text(vm.hasSelection
                             ? "\(vm.selectedCount) item\(vm.selectedCount == 1 ? "" : "s") selected"
                             : "None selected")
                            .font(.system(size: 12, weight: .regular))
                            .foregroundStyle(Color(white: 0.40))
                    }
                    Spacer()
                    // Status dot
                    Circle()
                        .fill(vm.hasSelection ? Color.green : Color(white: 0.25))
                        .frame(width: 8, height: 8)
                        .animation(.easeInOut, value: vm.hasSelection)
                }

                Divider()
                    .background(Color(white: 0.15))

                Button(action: {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    vm.showPicker()
                }) {
                    HStack(spacing: 10) {
                        Image(systemName: "square.grid.3x2")
                            .font(.system(size: 14))
                        Text(vm.hasSelection ? "Edit Selection" : "Choose Apps")
                            .font(.system(size: 14, weight: .semibold))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Color(white: 0.35))
                    }
                    .foregroundStyle(vm.isAuthorized ? .white : Color(white: 0.35))
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .padding(.horizontal, 16)
                    .background(Color(white: 0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(Color(white: 0.16), lineWidth: 0.5)
                    )
                }
                .buttonStyle(.plain)
                .disabled(!vm.isAuthorized)

                if vm.hasSelection {
                    Button(action: { showClearConfirm = true }) {
                        Text("Clear all")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.red.opacity(0.6))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(20)
        }
        .padding(.bottom, 20)
    }

    // ── Schedule Toggle ───────────────────────────────────────────────────────

    private var scheduleToggle: some View {
        GlassCard {
            VStack(spacing: 14) {
                HStack(spacing: 14) {
                    Image(systemName: "clock.badge.checkmark")
                        .font(.system(size: 22, weight: .light))
                        .foregroundStyle(Color(white: 0.55))
                        .frame(width: 32)

                    VStack(alignment: .leading, spacing: 3) {
                        Text("Morning Shield")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                        Text("Activate shield daily at 5:00 AM")
                            .font(.system(size: 12))
                            .foregroundStyle(Color(white: 0.40))
                    }

                    Spacer()

                    Toggle("", isOn: $vm.scheduleEnabled)
                        .tint(Color.white)
                        .labelsHidden()
                        .disabled(!vm.hasSelection)
                }

                if vm.scheduleEnabled {
                    HStack(spacing: 8) {
                        Image(systemName: "info.circle")
                            .font(.system(size: 11))
                            .foregroundStyle(Color(white: 0.35))
                        Text("Shield applies 5:00 AM – 11:59 PM. Complete your ritual to unlock.")
                            .font(.system(size: 11))
                            .foregroundStyle(Color(white: 0.35))
                            .lineSpacing(2)
                    }
                    .padding(.top, 4)
                }
            }
            .padding(20)
        }
        .padding(.bottom, 20)
    }

    // ── Selected Count Badge ──────────────────────────────────────────────────

    @ViewBuilder
    private var selectedCountBadge: some View {
        if vm.hasSelection {
            HStack(spacing: 10) {
                Image(systemName: "shield.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(Color(white: 0.50))
                Text("\(vm.selectedCount) app\(vm.selectedCount == 1 ? "" : "s") will be shielded each morning")
                    .font(.system(size: 12, weight: .regular, design: .monospaced))
                    .foregroundStyle(Color(white: 0.40))
            }
            .padding(.bottom, 20)
        }
    }

    // ── Explanation Footer ────────────────────────────────────────────────────

    private var explanationFooter: some View {
        VStack(alignment: .leading, spacing: 16) {
            explanationRow(
                icon: "iphone.gen3",
                title: "Stays on Device",
                body: "App selections are stored locally using Apple's Screen Time API. Nothing is sent to our servers."
            )
            explanationRow(
                icon: "checkmark.circle",
                title: "Ritual Unlocks All",
                body: "One morning ritual—speak your affirmation, share gratitude—and all shields drop instantly."
            )
            explanationRow(
                icon: "arrow.clockwise",
                title: "Resets Every Morning",
                body: "The shield reactivates automatically at 5:00 AM so your ritual stays fresh daily."
            )
        }
        .padding(.top, 8)
    }

    private func explanationRow(icon: String, title: String, body: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .light))
                .foregroundStyle(Color(white: 0.45))
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(white: 0.70))
                Text(body)
                    .font(.system(size: 12))
                    .foregroundStyle(Color(white: 0.38))
                    .lineSpacing(3)
            }
        }
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - GlassCard (Reusable glassmorphism container)
// ─────────────────────────────────────────────────────────────────────────────

struct GlassCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(.ultraThinMaterial)
                .environment(\.colorScheme, .dark)

            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color(white: 0.18), lineWidth: 0.5)

            content
        }
    }
}

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - Preview
// ─────────────────────────────────────────────────────────────────────────────

#Preview {
    NavigationStack {
        AppSelectionView()
    }
}
