//
//  PushNotificationManager.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 22/02/2026.
//

import Foundation
import UserNotifications
import UIKit
import Combine

class PushNotificationManager: NSObject,ObservableObject {
    static let shared = PushNotificationManager()

    @Published var deviceToken: String?

    private override init() {
        super.init()
    }

    /// Request notification permission and register for remote notifications
    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            if let error = error {
                print("❌ Push notification permission error: \(error)")
                return
            }

            if granted {
                print("✅ Push notification permission granted")
                DispatchQueue.main.async {
                    UIApplication.shared.registerForRemoteNotifications()
                }
            } else {
                print("⚠️ Push notification permission denied")
            }
        }
    }

    /// Called from AppDelegate when APNs returns a device token
    func handleDeviceToken(_ deviceToken: Data) {
        let token = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
        self.deviceToken = token
        print("🔔 APNs device token: \(token)")

        // Send to server
        Task {
            do {
                try await APIService.shared.registerPushToken(token)
                print("✅ Push token registered with server")
            } catch {
                print("❌ Failed to register push token: \(error)")
            }
        }
    }

    /// Called from AppDelegate when registration fails
    func handleRegistrationError(_ error: Error) {
        print("❌ Failed to register for remote notifications: \(error)")
    }
}
