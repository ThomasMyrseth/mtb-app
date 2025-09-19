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
    var status: String {
        isActive ? "Active" : "Paused"
    }
}
