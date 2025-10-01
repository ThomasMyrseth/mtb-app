//
//  mtb_watchApp.swift
//  mtb-watch Watch App
//
//  Created by Thomas Myrseth on 11/09/2025.
//

import SwiftUI

@main
struct mtb_watch_Watch_AppApp: App {
    @StateObject private var locationManager = LocationManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(locationManager)
        }
    }
}
