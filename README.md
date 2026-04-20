# QRBrick 🔒

> **Take back your focus.** A premium QR-based app blocker — lock your distracting apps behind a physical QR code that you have to go get.

[![Flutter](https://img.shields.io/badge/Flutter-3.x-blue?logo=flutter)](https://flutter.dev)
[![iOS](https://img.shields.io/badge/iOS-16%2B-black?logo=apple)](https://developer.apple.com)
[![Android](https://img.shields.io/badge/Android-12%2B-green?logo=android)](https://developer.android.com)

---

## How It Works

1. **Create a vault** — name it, pick an icon and color
2. **Select apps** — choose which apps to block (Instagram, TikTok, games, etc.)
3. **Generate your QR key** — a cryptographic QR code unique to your device
4. **Print it** — put it somewhere inconvenient (your car, your office, a friend's house)
5. **Lock** — apps are blocked via Screen Time (iOS) or overlay service (Android)
6. **Unlock requires scanning** — you have to physically go get the printed QR

The friction is the feature.

---

## Screenshots

> Add screenshots here after building

---

## Technical Architecture

### QR Cryptography
```
QR Payload: "qrbrick:v1:<sha256hex>"
Hash:       SHA-256(deviceUUID + ":" + vaultUUID + ":" + randomSalt)
Comparison: constant-time XOR to prevent timing attacks
```

The QR code is **device-specific** — it encodes a hash of your device ID, vault ID, and a random salt. Screenshots of your QR won't work on another device.

### iOS Blocking (FamilyControls + ManagedSettings)
- Uses `.individual` Screen Time authorization — **no Apple entitlement approval needed**
- `FamilyActivityPicker` presented as native modal for app selection
- `ManagedSettingsStore` with per-vault named instances (supports multiple vaults simultaneously)
- `DeviceActivityMonitor` extension for schedule-based blocking
- App Groups shared UserDefaults for cross-process communication

### Android Blocking (UsageStats + Overlay)
- `UsageStatsManager` polled every ~1 second via foreground service
- `TYPE_APPLICATION_OVERLAY` blocking screen shown over blocked apps
- `BroadcastReceiver` restores blocking state after device reboot
- `AccessibilityService` available as fallback option

### State Management
- **Riverpod** for reactive UI state
- **Hive** for offline-first persistent storage
- All vault data is stored locally — no cloud, no account required

---

## Project Structure

```
lib/
├── main.dart                    # Entry: Hive init, runApp
├── app.dart                     # MaterialApp with theme + routing
├── config/
│   ├── theme.dart               # QRBrickTheme: glassmorphism dark/light
│   ├── routes.dart              # Named routes with custom transitions
│   └── constants.dart           # App constants
├── models/                      # Hive data models (with hand-written adapters)
│   ├── vault.dart + vault.g.dart
│   ├── schedule.dart + schedule.g.dart
│   └── stats_entry.dart + stats_entry.g.dart
├── services/                    # Business logic layer
│   ├── storage_service.dart     # Hive initialization
│   ├── device_service.dart      # Stable device UUID
│   ├── vault_service.dart       # Vault CRUD + QR verification
│   ├── qr_service.dart          # QR rendering
│   ├── blocking_service.dart    # Platform-agnostic blocking
│   ├── stats_service.dart       # Usage statistics
│   ├── schedule_service.dart    # Schedule management
│   └── permission_service.dart  # Permission orchestration
├── providers/                   # Riverpod providers
│   ├── vault_provider.dart
│   ├── theme_provider.dart
│   ├── blocking_provider.dart
│   └── scanner_provider.dart
├── platform/
│   └── blocking_channel.dart    # MethodChannel definitions
├── screens/                     # 8 screens
│   ├── onboarding/
│   ├── home/
│   ├── vault_detail/
│   ├── app_picker/
│   ├── qr_generator/
│   ├── scanner/
│   ├── stats/
│   └── settings/
└── widgets/                     # Reusable components
    ├── glass_card.dart          # BackdropFilter glassmorphism
    ├── vault_card.dart
    ├── app_tile.dart
    ├── animated_qr.dart
    ├── glass_app_bar.dart
    └── lock_button.dart

ios/
├── Runner/
│   ├── AppDelegate.swift         # MethodChannel dispatch
│   ├── ScreenTimeManager.swift   # FamilyControls core
│   ├── FamilyActivityPickerBridge.swift
│   ├── Runner.entitlements       # FamilyControls + AppGroup
│   └── Info.plist
└── ScreenTimeMonitor/            # DeviceActivityMonitor extension
    ├── ScreenTimeMonitor.swift
    ├── Info.plist
    └── ScreenTimeMonitor.entitlements

android/app/src/main/
├── AndroidManifest.xml
└── kotlin/com/qrbrick/qrbrick/
    ├── MainActivity.kt
    ├── BlockingService.kt        # Foreground polling service
    ├── OverlayManager.kt         # Blocking overlay
    ├── BootReceiver.kt
    └── AppBlockerAccessibilityService.kt
```

---

## Getting Started

### Prerequisites

- Flutter 3.x (`flutter doctor` should show no critical errors)
- Xcode 15+ (for iOS)
- Android Studio (for Android)
- A physical iOS device running iOS 16+ (Screen Time API doesn't work on simulator)

### Setup

1. **Clone the repo**
   ```bash
   git clone https://github.com/blandline/app-blocker.git
   cd app-blocker
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Add fonts** (Inter font family)
   - Download [Inter](https://rsms.me/inter/) font files
   - Place in `assets/fonts/`:
     - `Inter-Regular.ttf`, `Inter-Medium.ttf`, `Inter-SemiBold.ttf`, `Inter-Bold.ttf`

4. **iOS — Required Xcode Steps** *(critical)*
   ```
   Open ios/Runner.xcworkspace in Xcode
   
   ① Runner target → Signing & Capabilities:
      + Add "Family Controls" capability
      + Add "App Groups" → create "group.com.qrbrick.shared"
   
   ② File → New → Target → DeviceActivityMonitor Extension
      Name: ScreenTimeMonitor
      + Add same App Group to extension target
      + Add FamilyControls capability to extension
      + Set deployment target: iOS 16.0
      Replace generated Swift file with ios/ScreenTimeMonitor/ScreenTimeMonitor.swift
   
   ③ Set minimum deployment target to iOS 16.0 for Runner target
   ```

5. **Android — No manual steps** — all configuration is in the manifest

6. **Run**
   ```bash
   # iOS (physical device required for Screen Time)
   flutter run --release

   # Android
   flutter run
   ```

---

## Key Features

| Feature | iOS | Android |
|---|---|---|
| App blocking | ✅ FamilyControls | ✅ UsageStats + Overlay |
| App picker | ✅ Native FamilyActivityPicker | ✅ Flutter grid |
| Schedule-based locking | ✅ DeviceActivityCenter | 🟡 AlarmManager (planned) |
| Persists across reboot | ✅ ManagedSettings | ✅ BootReceiver |
| Persists after app kill | ✅ ManagedSettings | ✅ Foreground service |
| QR generation | ✅ | ✅ |
| PDF print/share | ✅ | ✅ |
| Statistics | ✅ | ✅ |
| Strict Mode | ✅ | ✅ |
| Dark/light theme | ✅ | ✅ |

---

## Testing

```bash
# Unit tests
flutter test test/unit/

# Widget tests
flutter test test/widget/

# All tests
flutter test
```

### Manual Testing Checklist

**Core flow:**
- [ ] Create vault → pick apps → generate QR → print/save
- [ ] Lock vault → apps blocked
- [ ] Navigate to scanner → scan printed QR → vault unlocks → apps available
- [ ] Wrong QR shows error with haptic feedback

**Edge cases:**
- [ ] Force-quit app while vault locked → reopen → still locked
- [ ] Device reboot while vault locked → blocking restored (Android)
- [ ] Multiple vaults locked simultaneously
- [ ] Strict mode: 3 failed attempts → lockout message
- [ ] Emergency unlock flow

---

## Security Notes

- QR codes are **device-bound** — the hash includes your device UUID
- Hashes use **constant-time comparison** to prevent timing attacks  
- Strict mode PINs are stored as **SHA-256 hashes**, never plaintext
- All data is **local-only** — no network requests, no accounts
- A screenshot of your QR code works on the **same device only** — that's intentional

---

## App Store / Play Store Submission

### iOS

**Required for App Store:**
- Screen Time usage description in review notes
- Explain `.individual` authorization (self-management, not parental control)
- Note: no Apple entitlement approval needed for `.individual` auth
- Privacy nutrition labels: Camera (used), no data collected/transmitted

### Android

**Required for Play Store:**
- `QUERY_ALL_PACKAGES` justification (app picker functionality)
- `foregroundServiceType: specialUse` justification in manifest property
- Data safety form: no data collected or shared
- Consider providing a demo video showing legitimate use case

---

## Dependencies

| Package | Purpose |
|---|---|
| `flutter_riverpod` | State management |
| `hive` + `hive_flutter` | Offline storage |
| `qr_flutter` | QR code rendering |
| `mobile_scanner` | QR code scanning |
| `device_info_plus` | Stable device UUID |
| `permission_handler` | Camera permission |
| `crypto` | SHA-256 hashing |
| `uuid` | Vault ID generation |
| `google_fonts` | Inter typography |
| `fl_chart` | Pie + bar charts |
| `pdf` + `printing` | QR code PDF |
| `share_plus` | Share QR image |
| `local_auth` | Biometric for strict mode |
| `lottie` | Scanner animations |

---

## Contributing

1. Fork the repo
2. Create a feature branch: `git checkout -b feature/my-feature`
3. Commit your changes: `git commit -m 'Add my feature'`
4. Push to the branch: `git push origin feature/my-feature`
5. Open a Pull Request

---

## License

MIT License — see [LICENSE](LICENSE) for details.

---

*Built with Flutter • Offline-first • No accounts required*
