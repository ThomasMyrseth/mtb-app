//
//  mtb_riderApp.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 23/09/2025.
//

import SwiftUI
import BackgroundTasks
import UserNotifications
import FBSDKCoreKit
import AppTrackingTransparency

struct IdentifiableUUID: Identifiable {
    let id: UUID
}

extension ATTrackingManager.AuthorizationStatus {
    var debugDescription: String {
        switch self {
        case .notDetermined: return "notDetermined"
        case .restricted:    return "restricted"
        case .denied:        return "denied"
        case .authorized:    return "authorized"
        @unknown default:    return "unknown(\(rawValue))"
        }
    }
}

// MARK: - AppDelegate for Push Notifications
class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        print("📱 AppDelegate: didFinishLaunchingWithOptions")
        ApplicationDelegate.shared.application(
            application,
            didFinishLaunchingWithOptions: launchOptions
        )
        print("📘 FB SDK initialized — App ID: \(Settings.shared.appID ?? "nil")")
        return true
    }

    func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        PushNotificationManager.shared.handleDeviceToken(deviceToken)
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        PushNotificationManager.shared.handleRegistrationError(error)
    }
}

@main
struct mtb_riderApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var authService = AuthService.shared
    @StateObject private var newLocationManager = NewLocationManager.shared
    @StateObject private var rideService = RideService.shared
    @StateObject private var databaseService = DatabaseService.shared
    @StateObject private var networkMonitor = NetworkMonitor.shared
    @AppStorage("hasSeenOnboarding") var hasSeenOnboarding :Bool = false
    @State private var didInitializeApp = false
    @State private var pendingCompetitionId: IdentifiableUUID? = nil

    var body: some Scene {
        WindowGroup {
            Group {
                if hasSeenOnboarding {
                    ContentView()
                        .environmentObject(authService)
                        .environmentObject(newLocationManager)
                        .environmentObject(rideService)
                        .environmentObject(databaseService)
                        .environmentObject(networkMonitor)
                        .sheet(item: $pendingCompetitionId) { wrapper in
                            CompetitionView(competitionId: wrapper.id)
                        }
                        .onChange(of: networkMonitor.isConnected) { _, isConnected in
                            if isConnected {
                                Task {
                                    try? await rideService.uploadPendingRides()
                                }
                            }
                        }
                } else {
                    OnboardingWrapperView()
                        .environmentObject(authService)
                        .environmentObject(newLocationManager)
                        .environmentObject(rideService)
                        .environmentObject(databaseService)
                        .environmentObject(networkMonitor)
                }
            }
            .task {
                guard !didInitializeApp else { return }
                didInitializeApp = true

                await initializeApp()

                if networkMonitor.isConnected {
                    try? await rideService.uploadPendingRides()
                }
            }
            .onOpenURL { url in
                if let competitionId = Self.extractCompetitionId(from: url) {
                    pendingCompetitionId = IdentifiableUUID(id: competitionId)
                } else {
                    ApplicationDelegate.shared.application(
                        UIApplication.shared,
                        open: url,
                        sourceApplication: nil,
                        annotation: nil
                    )
                }
            }
        }
    }
    

    private func initializeApp() async {
        do {
            try await databaseService.initialize()
            print("✅ App initialized successfully")
        } catch {
            print("❌ App initialization failed: \(error)")
        }

        registerBackgroundTasks()
        PushNotificationManager.shared.requestPermission()
        await requestTrackingPermissionIfNeeded()
        APIService.shared.prewarmCache()
    }
    
    @MainActor
    private func requestTrackingPermissionIfNeeded() async {
        guard #available(iOS 14, *) else { return }

        let status = ATTrackingManager.trackingAuthorizationStatus
        print("🔍 ATT initial status: \(status.debugDescription)")
        let resolvedStatus: ATTrackingManager.AuthorizationStatus
        if status == .notDetermined {
            print("🔔 ATT: prompting user...")
            resolvedStatus = await ATTrackingManager.requestTrackingAuthorization()
            print("🔔 ATT: user responded — \(resolvedStatus.debugDescription)")
        } else {
            resolvedStatus = status
        }
        print("📘 ATT resolved — FB SDK will read tracking status automatically: \(resolvedStatus.debugDescription)")
    }

    private func registerBackgroundTasks() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: "com.thomasmyrseth.mtb-rider.location-sync", using: nil) { task in
            guard let refreshTask = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            handleLocationSyncTask(task: refreshTask)
        }
    }

    /// Parses mtb://competition/{uuid} and https://singletrackmtb.app/competition/{uuid}
    static func extractCompetitionId(from url: URL) -> UUID? {
        if url.scheme == "mtb", url.host == "competition",
           let uuidString = url.pathComponents.dropFirst().first {
            return UUID(uuidString: uuidString)
        }
        if url.host == "singletrackmtb.app",
           url.pathComponents.count >= 3,
           url.pathComponents[1] == "competition" {
            return UUID(uuidString: url.pathComponents[2])
        }
        return nil
    }

    private func handleLocationSyncTask(task: BGAppRefreshTask) {
        task.expirationHandler = {
            task.setTaskCompleted(success: false)
        }

        Task {
            // Sync any pending location data
            // This would sync local ride data to server
            task.setTaskCompleted(success: true)
        }
    }
}
