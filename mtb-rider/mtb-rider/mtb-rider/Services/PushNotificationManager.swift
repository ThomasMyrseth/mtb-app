import Foundation
import UserNotifications
import UIKit
import Combine

enum NotificationAction: Equatable {
    case trailReviewReady(rideId: String, trailIds: [String])
    case trailsNeedMapping(rideId: String)
    case newPost(userId: String, rideId: String)
}

class PushNotificationManager: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    static let shared = PushNotificationManager()

    @Published var deviceToken: String?
    @Published var pendingNotificationAction: NotificationAction?

    private override init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
    }

    func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            if let error = error {
                print("❌ Push notification permission error: \(error)")
                return
            }
            if granted {
                DispatchQueue.main.async {
                    UIApplication.shared.registerForRemoteNotifications()
                }
            }
        }
    }

    func handleDeviceToken(_ deviceToken: Data) {
        let token = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
        self.deviceToken = token
        Task {
            do {
                try await APIService.shared.registerPushToken(token)
                print("✅ Push token registered with server")
            } catch {
                print("❌ Failed to register push token: \(error)")
            }
        }
    }

    func handleRegistrationError(_ error: Error) {
        print("❌ Failed to register for remote notifications: \(error)")
    }

    // MARK: - UNUserNotificationCenterDelegate

    // Show notification banner even when app is in foreground
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .badge])
    }

    // Handle tap on notification
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo
        handleNotificationPayload(userInfo)
        completionHandler()
    }

    private func handleNotificationPayload(_ userInfo: [AnyHashable: Any]) {
        guard let type = userInfo["type"] as? String else { return }

        switch type {
        case "trail_review_ready":
            guard let rideId = userInfo["ride_id"] as? String else { return }
            let trailIds = (userInfo["trail_ids"] as? [Any])?.compactMap { $0 as? String } ?? []
            DispatchQueue.main.async {
                self.pendingNotificationAction = .trailReviewReady(rideId: rideId, trailIds: trailIds)
            }
        case "trails_need_mapping":
            guard let rideId = userInfo["ride_id"] as? String else { return }
            DispatchQueue.main.async {
                self.pendingNotificationAction = .trailsNeedMapping(rideId: rideId)
            }
        case "post":
            guard let userId = userInfo["user_id"] as? String,
                  let rideId = userInfo["ride_id"] as? String else { return }
            DispatchQueue.main.async {
                self.pendingNotificationAction = .newPost(userId: userId, rideId: rideId)
            }
        default:
            break
        }
    }
}
