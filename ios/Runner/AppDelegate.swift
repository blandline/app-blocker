// ios/Runner/AppDelegate.swift
// Registers the QRBrick blocking MethodChannel and dispatches to ScreenTimeManager.

import UIKit
import Flutter

@main
@objc class AppDelegate: FlutterAppDelegate {

    private var screenTimeManager: Any? // Uses @available lazily
    private var channel: FlutterMethodChannel?

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {

        GeneratedPluginRegistrant.register(with: self)

        let controller = window?.rootViewController as! FlutterViewController
        channel = FlutterMethodChannel(
            name: "com.qrbrick/blocking",
            binaryMessenger: controller.binaryMessenger
        )

        channel?.setMethodCallHandler { [weak self] (call, result) in
            self?.handleMethodCall(call, result: result)
        }

        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    private func handleMethodCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        if #available(iOS 16.0, *) {
            let manager = ScreenTimeManager.shared
            let args = call.arguments as? [String: Any]

            switch call.method {
            case "requestScreenTimeAuth":
                manager.requestAuthorization(result: result)

            case "isScreenTimeAuthorized":
                result(manager.isAuthorized)

            case "openAppPicker":
                guard let vaultId = args?["vaultId"] as? String else {
                    result(FlutterError(code: "INVALID_ARGS", message: "vaultId required", details: nil))
                    return
                }
                guard let vc = window?.rootViewController else {
                    result(FlutterError(code: "NO_VC", message: "No view controller", details: nil))
                    return
                }
                manager.presentActivityPicker(vaultId: vaultId, from: vc, result: result)

            case "getSelectionInfo":
                guard let vaultId = args?["vaultId"] as? String else {
                    result(FlutterError(code: "INVALID_ARGS", message: "vaultId required", details: nil))
                    return
                }
                result(manager.getSelectionInfo(vaultId: vaultId))

            case "applyBlocking":
                guard let vaultId = args?["vaultId"] as? String else {
                    result(FlutterError(code: "INVALID_ARGS", message: "vaultId required", details: nil))
                    return
                }
                manager.applyBlocking(vaultId: vaultId, result: result)

            case "removeBlocking":
                guard let vaultId = args?["vaultId"] as? String else {
                    result(FlutterError(code: "INVALID_ARGS", message: "vaultId required", details: nil))
                    return
                }
                manager.removeBlocking(vaultId: vaultId, result: result)

            case "removeAllBlocking":
                manager.removeAllBlocking(result: result)

            case "applySchedule":
                guard let scheduleId = args?["scheduleId"] as? String,
                      let vaultId = args?["vaultId"] as? String,
                      let days = args?["daysOfWeek"] as? [Int],
                      let lockHour = args?["lockHour"] as? Int,
                      let lockMinute = args?["lockMinute"] as? Int,
                      let unlockHour = args?["unlockHour"] as? Int,
                      let unlockMinute = args?["unlockMinute"] as? Int else {
                    result(FlutterError(code: "INVALID_ARGS", message: "Missing schedule args", details: nil))
                    return
                }
                manager.applySchedule(
                    scheduleId: scheduleId,
                    vaultId: vaultId,
                    daysOfWeek: days,
                    lockHour: lockHour,
                    lockMinute: lockMinute,
                    unlockHour: unlockHour,
                    unlockMinute: unlockMinute,
                    result: result
                )

            case "removeSchedule":
                guard let scheduleId = args?["scheduleId"] as? String else {
                    result(FlutterError(code: "INVALID_ARGS", message: "scheduleId required", details: nil))
                    return
                }
                manager.removeSchedule(scheduleId: scheduleId, result: result)

            case "getPlatformCapabilities":
                result([
                    "hasScreenTime": true,
                    "iosVersion": ProcessInfo.processInfo.operatingSystemVersion.majorVersion,
                    "hasUsageStats": false,
                    "hasOverlay": false
                ])

            case "isBlockingActive":
                result(manager.isAnyVaultLocked)

            default:
                result(FlutterMethodNotImplemented)
            }

        } else {
            // iOS < 16: Screen Time not available
            switch call.method {
            case "getPlatformCapabilities":
                result([
                    "hasScreenTime": false,
                    "iosVersion": ProcessInfo.processInfo.operatingSystemVersion.majorVersion,
                    "hasUsageStats": false,
                    "hasOverlay": false
                ])
            case "requestScreenTimeAuth":
                result("not_available")
            case "isScreenTimeAuthorized":
                result(false)
            case "isBlockingActive":
                result(false)
            default:
                result(FlutterMethodNotImplemented)
            }
        }
    }
}
