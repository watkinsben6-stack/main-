// ShieldConfigurationExtension/ShieldConfigurationExtension.swift
// Customises the shield overlay that appears over blocked apps.
// Build target: ShieldConfigurationExtension
// Principal class: ShieldConfigurationExtension

import ManagedSettings
import ManagedSettingsUI
import UIKit

// ─────────────────────────────────────────────────────────────────────────────
// MARK: - Extension
// ─────────────────────────────────────────────────────────────────────────────

class ShieldConfigurationExtension: ShieldConfigurationDataSource {

    override func configuration(
        shielding application: Application
    ) -> ShieldConfiguration {
        makeConfig(
            title: "Mindful Gate",
            subtitle: "Complete your morning ritual in I Am to unlock this app.",
            primaryButton: "Open I Am",
            primaryIcon: nil
        )
    }

    override func configuration(
        shielding application: Application,
        in category: ActivityCategory
    ) -> ShieldConfiguration {
        makeConfig(
            title: "Mindful Gate",
            subtitle: "Complete your morning ritual in I Am to unlock this category.",
            primaryButton: "Open I Am",
            primaryIcon: nil
        )
    }

    override func configuration(
        shielding webDomain: WebDomain
    ) -> ShieldConfiguration {
        makeConfig(
            title: "Mindful Gate",
            subtitle: "Complete your morning ritual in I Am to browse freely.",
            primaryButton: "Open I Am",
            primaryIcon: nil
        )
    }

    // ─────────────────────────────────────────────────────────────────────────
    // MARK: - Factory
    // ─────────────────────────────────────────────────────────────────────────

    private func makeConfig(
        title: String,
        subtitle: String,
        primaryButton: String,
        primaryIcon: UIImage?
    ) -> ShieldConfiguration {

        // ── Colors ──────────────────────────────────────────────────────────
        let background = ShieldConfiguration.Background.color(
            UIColor(white: 0.05, alpha: 1)
        )

        // ── Title label ──────────────────────────────────────────────────────
        let titleLabel = ShieldConfiguration.Label(
            text: title,
            color: .white
        )

        // ── Subtitle label ───────────────────────────────────────────────────
        let subtitleLabel = ShieldConfiguration.Label(
            text: subtitle,
            color: UIColor(white: 0.50, alpha: 1)
        )

        // ── Primary button ───────────────────────────────────────────────────
        let primaryBtn = ShieldConfiguration.Label(
            text: primaryButton,
            color: .black
        )

        // ── Secondary button (dismiss) ────────────────────────────────────────
        let secondaryBtn = ShieldConfiguration.Label(
            text: "Remind me later",
            color: UIColor(white: 0.40, alpha: 1)
        )

        return ShieldConfiguration(
            backgroundBlurStyle: .systemUltraThinMaterialDark,
            backgroundColor: background,
            icon: primaryIcon,
            title: titleLabel,
            subtitle: subtitleLabel,
            primaryButtonLabel: primaryBtn,
            primaryButtonBackgroundColor: .white,
            secondaryButtonLabel: secondaryBtn
        )
    }
}
