// ios/Runner/ScreenTimeManager.swift
// Core iOS Screen Time integration using FamilyControls + ManagedSettings.
// Handles authorization, app picker, blocking, and scheduling.

import Foundation
import Flutter
import FamilyControls
import ManagedSettings
import DeviceActivity
import SwiftUI

@available(iOS 16.0, *)
class ScreenTimeManager: NSObject {
    static let shared = ScreenTimeManager()

    private let authCenter = AuthorizationCenter.shared
    private let activityCenter = DeviceActivityCenter()

    // App Group shared UserDefaults — accessible from the extension too
    private let sharedDefaults = UserDefaults(suiteName: "group.com.qrbrick.shared")!

    // Per-vault named ManagedSettingsStore instances
    // Critical: DO NOT use the default store — it only supports one consumer
    private var settingsStores: [String: ManagedSettingsStore] = [:]

    private func store(for vaultId: String) -> ManagedSettingsStore {
        if let existing = settingsStores[vaultId] { return existing }
        let store = ManagedSettingsStore(named: .init(rawValue: vaultId))
        settingsStores[vaultId] = store
        return store
    }

    // ─── Authorization ────────────────────────────────────────────────

    func requestAuthorization(result: @escaping FlutterResult) {
        Task { @MainActor in
            do {
                // .individual: user controls their own device — no Apple entitlement needed
                try await authCenter.requestAuthorization(for: .individual)
                result("authorized")
            } catch {
                result("denied")
            }
        }
    }

    var isAuthorized: Bool {
        return authCenter.authorizationStatus == .approved
    }

    var isAnyVaultLocked: Bool {
        let keys = sharedDefaults.dictionaryRepresentation().keys
        return keys.contains { key in
            key.hasPrefix("vault_locked_") &&
            (sharedDefaults.bool(forKey: key) == true)
        }
    }

    // ─── App Picker ───────────────────────────────────────────────────

    func presentActivityPicker(
        vaultId: String,
        from viewController: UIViewController,
        result: @escaping FlutterResult
    ) {
        // Load existing selection for this vault (if editing)
        var existingSelection = FamilyActivitySelection()
        if let data = sharedDefaults.data(forKey: "vault_selection_\(vaultId)") {
            existingSelection = (try? JSONDecoder().decode(FamilyActivitySelection.self, from: data))
                ?? FamilyActivitySelection()
        }

        let pickerView = ActivityPickerView(
            initialSelection: existingSelection,
            vaultId: vaultId
        ) { [weak self] selection in
            self?.saveSelection(selection, vaultId: vaultId, result: result)
            viewController.dismiss(animated: true)
        } onCancel: {
            viewController.dismiss(animated: true)
            result(FlutterError(code: "CANCELLED", message: "User cancelled", details: nil))
        }

        let hostingController = UIHostingController(rootView: pickerView)
        hostingController.modalPresentationStyle = .fullScreen
        viewController.present(hostingController, animated: true)
    }

    private func saveSelection(
        _ selection: FamilyActivitySelection,
        vaultId: String,
        result: @escaping FlutterResult
    ) {
        // Encode and store in App Group shared defaults
        // The DeviceActivityMonitor extension reads from here too
        if let data = try? JSONEncoder().encode(selection) {
            sharedDefaults.set(data, forKey: "vault_selection_\(vaultId)")
        }

        // Return metadata to Flutter (actual tokens are opaque — can't cross channel)
        let appCount = selection.applicationTokens.count
        let categoryCount = selection.categoryTokens.count
        let webCount = selection.webDomainTokens.count

        result([
            "appCount": appCount,
            "categoryCount": categoryCount,
            "webDomainCount": webCount,
            "labels": [] as [String] // Labels not extractable from tokens
        ])
    }

    func getSelectionInfo(vaultId: String) -> [String: Any]? {
        guard sharedDefaults.data(forKey: "vault_selection_\(vaultId)") != nil else {
            return nil
        }
        // We stored counts at save time; retrieve from a parallel key
        let appCount = sharedDefaults.integer(forKey: "vault_app_count_\(vaultId)")
        let catCount = sharedDefaults.integer(forKey: "vault_cat_count_\(vaultId)")
        return [
            "appCount": appCount,
            "categoryCount": catCount
        ]
    }

    // ─── Blocking ─────────────────────────────────────────────────────

    func applyBlocking(vaultId: String, result: @escaping FlutterResult) {
        guard let data = sharedDefaults.data(forKey: "vault_selection_\(vaultId)"),
              let selection = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) else {
            result(false)
            return
        }

        let vaultStore = store(for: vaultId)

        // Apply shields using the per-vault named store
        vaultStore.shield.applications = selection.applicationTokens.isEmpty
            ? nil
            : selection.applicationTokens
        if !selection.categoryTokens.isEmpty {
            vaultStore.shield.applicationCategories = .specific(selection.categoryTokens)
        }
        if !selection.webDomainTokens.isEmpty {
            vaultStore.shield.webDomains = selection.webDomainTokens
        }

        // Record locked state for extension and boot recovery
        sharedDefaults.set(true, forKey: "vault_locked_\(vaultId)")

        result(true)
    }

    func removeBlocking(vaultId: String, result: @escaping FlutterResult) {
        let vaultStore = store(for: vaultId)
        vaultStore.clearAllSettings()
        sharedDefaults.set(false, forKey: "vault_locked_\(vaultId)")

        // Also stop any scheduled monitoring for this vault
        activityCenter.stopMonitoring([DeviceActivityName(rawValue: vaultId)])

        result(true)
    }

    func removeAllBlocking(result: @escaping FlutterResult) {
        // Collect all vault IDs that are locked
        let lockedVaultIds = sharedDefaults.dictionaryRepresentation()
            .filter { $0.key.hasPrefix("vault_locked_") && $0.value as? Bool == true }
            .map { $0.key.replacingOccurrences(of: "vault_locked_", with: "") }

        for vaultId in lockedVaultIds {
            store(for: vaultId).clearAllSettings()
            sharedDefaults.set(false, forKey: "vault_locked_\(vaultId)")
        }

        // Stop all activity monitoring
        activityCenter.stopMonitoring(
            lockedVaultIds.map { DeviceActivityName(rawValue: $0) }
        )

        result(true)
    }

    // ─── Scheduling ───────────────────────────────────────────────────

    func applySchedule(
        scheduleId: String,
        vaultId: String,
        daysOfWeek: [Int],
        lockHour: Int,
        lockMinute: Int,
        unlockHour: Int,
        unlockMinute: Int,
        result: @escaping FlutterResult
    ) {
        // Store schedule association in shared defaults (for extension)
        sharedDefaults.set(vaultId, forKey: "schedule_vault_\(scheduleId)")

        let lockTime = DateComponents(hour: lockHour, minute: lockMinute)
        let unlockTime = DateComponents(hour: unlockHour, minute: unlockMinute)

        let schedule = DeviceActivitySchedule(
            intervalStart: lockTime,
            intervalEnd: unlockTime,
            repeats: true
        )

        do {
            let activityName = DeviceActivityName(rawValue: scheduleId)
            try activityCenter.startMonitoring(activityName, during: schedule)
            result(true)
        } catch {
            result(FlutterError(
                code: "SCHEDULE_FAILED",
                message: error.localizedDescription,
                details: nil
            ))
        }
    }

    func removeSchedule(scheduleId: String, result: @escaping FlutterResult) {
        activityCenter.stopMonitoring([DeviceActivityName(rawValue: scheduleId)])
        sharedDefaults.removeObject(forKey: "schedule_vault_\(scheduleId)")
        result(true)
    }
}
