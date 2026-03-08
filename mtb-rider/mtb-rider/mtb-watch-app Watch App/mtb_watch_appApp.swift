//
//  mtb_riderApp.swift
//  mtb-rider Watch App
//

import SwiftUI

@main
struct mtb_rider_Watch_AppApp: App {
    @StateObject private var workoutManager = WorkoutManager()

    init() {
        // Force early initialization of WCSession
        _ = WatchConnectivityManager.shared
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(workoutManager)
        }
    }
}
