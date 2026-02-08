//
//  TileLoadingManager.swift
//  mtb-rider
//
//  Created by Antigravity on 07/02/2026.
//

import Foundation
import Combine

/// Shared manager that tracks the number of active tile requests across all overlays.
@MainActor
class TileLoadingManager: ObservableObject {
    static let shared = TileLoadingManager()
    
    @Published private(set) var isLoading: Bool = false
    
    private var activeRequestCount: Int = 0 {
        didSet {
            let loading = activeRequestCount > 0
            if loading != isLoading {
                isLoading = loading
                NotificationCenter.default.post(
                    name: .tileLoadingStatusChanged,
                    object: nil,
                    userInfo: ["isLoading": loading]
                )
            }
        }
    }
    
    func increment() {
        activeRequestCount += 1
    }
    
    func decrement() {
        activeRequestCount = max(0, activeRequestCount - 1)
    }
}
