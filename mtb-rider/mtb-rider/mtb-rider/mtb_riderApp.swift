//
//  mtb_riderApp.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 23/09/2025.
//

import SwiftUI
import BackgroundTasks

@main
struct mtb_riderApp: App {
    @StateObject private var authService = AuthService.shared
    @StateObject private var newLocationManager = NewLocationManager.shared
    @StateObject private var rideService = RideService.shared
    @StateObject private var databaseService = DatabaseService.shared
    @AppStorage("hasSeenOnboarding") var hasSeenOnboarding :Bool = false

    var body: some Scene {
        WindowGroup {
            if (hasSeenOnboarding) {
                ContentView()
                    .environmentObject(authService)
                    .environmentObject(newLocationManager)
                    .environmentObject(rideService)
                    .environmentObject(databaseService)
                    .task {
                        await initializeApp()
                    }
            }
            else {
                OnboardingWrapperView()
                    .environmentObject(authService)
                    .environmentObject(newLocationManager)
                    .environmentObject(rideService)
                    .environmentObject(databaseService)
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
