//
//  File.swift
//  mtb-watch Watch App
//
//  Created by Thomas Myrseth on 19/09/2025.
//

import Foundation

struct Workout {
    var isActive: Bool = false
    var duration: Int = 0
    var calories: Int = 0
    var heartRate: Int = 0
    
    var status: String {
        isActive ? "Active" : "Paused"
    }
    
    var durationText: String {
        let minutes = duration / 60
        let seconds = duration % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}
