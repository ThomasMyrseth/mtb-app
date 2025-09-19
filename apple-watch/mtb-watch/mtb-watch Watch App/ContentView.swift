//
//  ContentView.swift
//  mtb-watch Watch App
//
//  Created by Thomas Myrseth on 11/09/2025.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var tabManager = TabManager()
    
    var body: some View {
        TabView(selection: $tabManager.selectedTab) {
            
            WorkoutView()
                .tag(AppTab.workout)
            
            SettingsView()
                .tag(AppTab.settings)
        }
        .tabViewStyle(.page)
        .ignoresSafeArea()
    }
}

#Preview {
    ContentView()
}
