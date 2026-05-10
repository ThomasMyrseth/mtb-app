//
//  NotificationService.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 03/02/2026.
//

import Foundation

extension Notification.Name {
    static let invalidateAllCaches = Notification.Name("invalidateAllCaches")
    static let tileLoadingStatusChanged = Notification.Name("tileLoadingStatusChanged")
}

/// Central cache manager that coordinates clearing all app caches
enum CacheManager {

    /// Clears all caches app-wide (API responses, etc.)
    static func invalidateAllCaches() {
        // Clear API response caches
        APIService.shared.invalidateCache()
        // MapLibre vector tiles are cached server-side; no client-side tile cache to clear.
        // The server's MVT cache is invalidated automatically on ride/trail mutation.
        NotificationCenter.default.post(name: .invalidateAllCaches, object: nil)

        print("✅ All caches invalidated")
    }
}
