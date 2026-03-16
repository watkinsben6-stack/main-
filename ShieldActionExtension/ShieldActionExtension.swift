// ShieldActionExtension/ShieldActionExtension.swift
// Handles button taps on the shield overlay.
// "Open I Am" → deep-links back into the main app so the user can complete the ritual.
// Build target: ShieldActionExtension
// Principal class: ShieldActionExtension

import ManagedSettings
import DeviceActivity

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - Extension
// ─────────────────────────────────────────────────────────────────────────────

class ShieldActionExtension: ShieldActionDataSource {

    override func handle(
        action: ShieldAction,
        for application: Application,
        completionHandler: @escaping (ShieldActionResponse) -> Void
    ) {
        handleAction(action, completionHandler: completionHandler)
    }

    override func handle(
        action: ShieldAction,
        for webDomain: WebDomain,
        completionHandler: @escaping (ShieldActionResponse) -> Void
    ) {
        handleAction(action, completionHandler: completionHandler)
    }

    override func handle(
        action: ShieldAction,
        for category: ActivityCategory,
        completionHandler: @escaping (ShieldActionResponse) -> Void
    ) {
        handleAction(action, completionHandler: completionHandler)
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Core Handler
    // ─────────────────────────────────────────────────────────────────────────

    private func handleAction(
        _ action: ShieldAction,
        completionHandler: @escaping (ShieldActionResponse) -> Void
    ) {
        switch action {
        case .primaryButtonPressed:
            // Deep-link into the main app's MindGate view
            // The URL scheme "iamaffirmations://mindgate" is registered in
            // the main app's Info.plist under CFBundleURLTypes.
            completionHandler(.defer)

        case .secondaryButtonPressed:
            // "Remind me later" – close the shield temporarily (close = .close)
            completionHandler(.close)

        @unknown default:
            completionHandler(.close)
        }
    }
}
