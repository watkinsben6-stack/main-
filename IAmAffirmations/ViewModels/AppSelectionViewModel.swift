// ViewModels/AppSelectionViewModel.swift
// Drives the App Selection sheet where users choose which apps to shield.

import Foundation
import SwiftUI
import FamilyControls
import Combine

@MainActor
final class AppSelectionViewModel: ObservableObject {

    @Published var isPickerPresented  = false
    @Published private(set) var isAuthorized = false
    @Published var scheduleEnabled    = false {
        didSet { if scheduleEnabled { activateSchedule() } }
    }

    private let manager = AppBlockingManager.shared
    private var bag     = Set<AnyCancellable>()

    init() {
        // Mirror authorization status from the manager
        manager.$authorizationStatus
            .map { $0 == .approved }
            .assign(to: &$isAuthorized)
    }

    // ── Authorization ─────────────────────────────────────────────────────────

    func authorize() async {
        await manager.requestAuthorization()
    }

    // ── Picker ────────────────────────────────────────────────────────────────

    func showPicker() {
        guard isAuthorized else { return }
        isPickerPresented = true
    }

    // ── Selection passthrough ─────────────────────────────────────────────────

    var selection: Binding<FamilyActivitySelection> {
        Binding(
            get:  { self.manager.activitySelection },
            set:  { self.manager.activitySelection = $0 }
        )
    }

    var hasSelection: Bool {
        !manager.activitySelection.applicationTokens.isEmpty ||
        !manager.activitySelection.categoryTokens.isEmpty
    }

    var selectedCount: Int {
        manager.activitySelection.applicationTokens.count +
        manager.activitySelection.categoryTokens.count
    }

    // ── Schedule Activation ───────────────────────────────────────────────────

    private func activateSchedule() {
        manager.scheduleDaily()
        manager.applyShield()
    }

    func clearAll() {
        manager.activitySelection = FamilyActivitySelection()
        manager.removeShield()
        scheduleEnabled = false
    }
}
