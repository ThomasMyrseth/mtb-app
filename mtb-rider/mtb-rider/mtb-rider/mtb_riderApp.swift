//
//  mtb_riderApp.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 23/09/2025.
//

import SwiftUI
import BackgroundTasks
import UserNotifications

// MARK: - AppDelegate for Push Notifications
class AppDelegate: NSObject, UIApplicationDelegate {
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

    var body: some Scene {
        WindowGroup {
            if (hasSeenOnboarding) {
                ContentView()
                    .environmentObject(authService)
                    .environmentObject(newLocationManager)
                    .environmentObject(rideService)
                    .environmentObject(databaseService)
                    .environmentObject(networkMonitor)
                    .task {
                        await initializeApp()
                        if networkMonitor.isConnected {
                            try? await rideService.uploadPendingRides()
                        }
                    }
                    .onChange(of: networkMonitor.isConnected) { _, isConnected in
                        if isConnected {
                            Task {
                                try? await rideService.uploadPendingRides()
                            }
                        }
                    }
            }
            else {
                OnboardingWrapperView()
                    .environmentObject(authService)
                    .environmentObject(newLocationManager)
                    .environmentObject(rideService)
                    .environmentObject(databaseService)
                    .environmentObject(networkMonitor)
            }
        }
    }

    private func initializeApp() async {
        // Initialize database
        do {
            try await databaseService.initialize()
            print("✅ App initialized successfully")
        } catch {
            print("❌ App initialization failed: \(error)")
        }

        // Register background tasks
        registerBackgroundTasks()

        // Request push notification permission & register for remote notifications
        PushNotificationManager.shared.requestPermission()
        
        // Prewarm API cache
        APIService.shared.prewarmCache()
    }

    private func registerBackgroundTasks() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: "com.thomasmyrseth.mtb-rider.location-sync", using: nil) { task in
            handleLocationSyncTask(task: task as! BGAppRefreshTask)
        }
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

