// ios/ScreenTimeMonitor/ScreenTimeMonitor.swift
// DeviceActivityMonitor App Extension.
// Runs in a separate process — NO Flutter, NO MethodChannel.
// Communicates with main app via App Groups shared UserDefaults.
//
// IMPORTANT: Add this as a DeviceActivityMonitor Extension target in Xcode.
// Extension must have:
//   - Same App Group (group.com.qrbrick.shared)
//   - FamilyControls capability
//   - Deployment target: iOS 16.0
//   - Memory limit: ~6MB — keep this file lean.

import DeviceActivity
import ManagedSettings
import FamilyControls

@available(iOS 16.0, *)
class ScreenTimeMonitor: DeviceActivityMonitor {

    private let sharedDefaults = UserDefaults(suiteName: "group.com.qrbrick.shared")!

    // Called when a monitored DeviceActivity interval starts (lock time).
    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)

        let scheduleId = activity.rawValue
        // Look up which vault this schedule belongs to
        let vaultId = sharedDefaults.string(forKey: "schedule_vault_\(scheduleId)") ?? scheduleId

        applyShields(for: vaultId)
        sharedDefaults.set(true, forKey: "vault_locked_\(vaultId)")
    }

    // Called when a monitored interval ends (unlock time).
    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)

        let scheduleId = activity.rawValue
        let vaultId = sharedDefaults.string(forKey: "schedule_vault_\(scheduleId)") ?? scheduleId

        removeShields(for: vaultId)
        sharedDefaults.set(false, forKey: "vault_locked_\(vaultId)")
    }

    // Called when a device activity event threshold is reached (not used in basic flow).
    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
        // Future: could trigger notifications
    }

    // ─── Helpers ──────────────────────────────────────────────────────

    private func applyShields(for vaultId: String) {
        guard let data = sharedDefaults.data(forKey: "vault_selection_\(vaultId)"),
              let selection = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) else {
            return
        }

        let store = ManagedSettingsStore(named: .init(rawValue: vaultId))

        if !selection.applicationTokens.isEmpty {
            store.shield.applications = selection.applicationTokens
        }
        if !selection.categoryTokens.isEmpty {
            store.shield.applicationCategories = .specific(selection.categoryTokens)
        }
        if !selection.webDomainTokens.isEmpty {
            store.shield.webDomains = selection.webDomainTokens
        }
    }

    private func removeShields(for vaultId: String) {
        let store = ManagedSettingsStore(named: .init(rawValue: vaultId))
        store.clearAllSettings()
    }
}
