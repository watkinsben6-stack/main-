# Xcode Project Setup Guide – "I Am - Daily Affirmations"

## 1. Create the Xcode Project

1. Open Xcode 16+
2. **File → New → Project → iOS App**
   - Product Name: `IAmAffirmations`
   - Bundle ID: `com.yourteam.IAmAffirmations`
   - Interface: **SwiftUI**
   - Language: **Swift**
   - Storage: **SwiftData** ✓
3. Copy all files from this repo into the project

---

## 2. Replace Bundle ID Throughout

Search-and-replace `com.yourteam.IAmAffirmations` with your actual Team ID prefix, e.g. `com.acme.IAmAffirmations`.
Also update the App Group: `group.com.yourteam.IAmAffirmations` → `group.com.acme.IAmAffirmations`.

---

## 3. Add Capabilities (Main App Target)

In Xcode → Select main target → **Signing & Capabilities**:

| Capability | Notes |
|---|---|
| **Family Controls** | Requires Apple approval – see step 5 |
| **App Groups** | Add `group.com.yourteam.IAmAffirmations` |
| **Speech Recognition** | Auto-adds entitlement |
| **Background Modes** → Processing | For DeviceActivity callbacks |

---

## 4. Add Three App Extensions

**File → New → Target** for each:

### 4a. DeviceActivityMonitor Extension
- Template: **DeviceActivity Monitor Extension**
- Name: `DeviceActivityExtension`
- Copy `DeviceActivityExtension/DeviceActivityMonitorExtension.swift`
- Add Capabilities: **Family Controls**, **App Groups** (same group)
- In extension's Info.plist set `NSExtensionPrincipalClass` →
  `$(PRODUCT_MODULE_NAME).DeviceActivityMonitorExtension`

### 4b. ShieldConfiguration Extension
- Template: **Screen Time → Shield Configuration Extension**
- Name: `ShieldConfigurationExtension`
- Copy `ShieldConfigurationExtension/ShieldConfigurationExtension.swift`
- Add Capabilities: **Family Controls**, **App Groups**
- Principal class: `$(PRODUCT_MODULE_NAME).ShieldConfigurationExtension`

### 4c. ShieldAction Extension
- Template: **Screen Time → Shield Action Extension**
- Name: `ShieldActionExtension`
- Copy `ShieldActionExtension/ShieldActionExtension.swift`
- Add Capabilities: **Family Controls**, **App Groups**
- Principal class: `$(PRODUCT_MODULE_NAME).ShieldActionExtension`

---

## 5. Request Family Controls Entitlement

The `com.apple.developer.family-controls` entitlement requires **explicit Apple approval**:

1. Go to: https://developer.apple.com/contact/request/family-controls-distribution
2. Fill in the form (purpose: "parental/self-control app for habit formation")
3. Wait 5–10 business days for approval
4. Once approved, it appears in your provisioning profile automatically

> **For local development/testing:** You can test with a **Development** provisioning profile on a personal device without App Store approval.

---

## 6. Info.plist Keys (main target)

Add under **Target → Info → Custom iOS Target Properties**:

| Key | Value |
|---|---|
| `NSMicrophoneUsageDescription` | "IAmAffirmations uses your microphone to verify that you speak your daily affirmation aloud, completing the Mindful Gate ritual." |
| `NSSpeechRecognitionUsageDescription` | "IAmAffirmations uses speech recognition to confirm you've read your affirmation. No audio is stored or sent off-device." |
| `CFBundleURLTypes` → Item 0 → `CFBundleURLSchemes` → Item 0 | `iamaffirmations` *(for deep-link from Shield)* |

---

## 7. Framework Linking (main target)

In **Target → General → Frameworks, Libraries, and Embedded Content**, add:

- `FamilyControls.framework`
- `ManagedSettings.framework`
- `ManagedSettingsUI.framework`
- `DeviceActivity.framework`
- `Speech.framework`
- `AVFoundation.framework`

---

## 8. Build Settings

| Setting | Value |
|---|---|
| Minimum Deployment Target | **iOS 17.0** |
| Swift Language Version | **Swift 6** |

---

## 9. App Group Shared Defaults

In `AppBlockingManager.swift` and `DeviceActivityMonitorExtension.swift`,
the `UserDefaults(suiteName:)` string must **exactly match** the App Group
identifier registered in Xcode. Update both files when you change the bundle ID.

---

## 10. On-Device Speech Recognition

`SFSpeechRecognizer` with `requiresOnDeviceRecognition = false` uses Apple's
servers by default. For full offline support, set it to `true` – note that
on-device models must be downloaded by the OS first (happens automatically in iOS 17+).

---

## Common Build Errors & Fixes

| Error | Fix |
|---|---|
| `'FamilyControls' module not found` | Add framework to target (step 7) |
| `Entitlement com.apple.developer.family-controls not found` | Enable capability in Xcode (step 3) |
| `NSMicrophoneUsageDescription missing` | Add Info.plist key (step 6) |
| `SwiftData model not found in container` | Ensure all @Model types are in the Schema array in `IAmAffirmationsApp.swift` |
| `DeviceActivityMonitor principal class not set` | Set `NSExtensionPrincipalClass` in extension Info.plist (step 4a) |
