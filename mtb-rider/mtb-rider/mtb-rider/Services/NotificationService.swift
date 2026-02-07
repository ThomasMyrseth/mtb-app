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

    /// Clears all caches app-wide (tiles, API responses, etc.)
    static func invalidateAllCaches() {
        // Clear tile caches
        RideTileOverlay.invalidateCache() // TODO: Invalidate cache on user reques
        TrailTileOverlay.invalidateCache() // TODO: Invalidate cache on user request
        
        

        // Clear all API response caches
        APIService.shared.invalidateCache()

        // Notify map views to reload their tile renderers
        NotificationCenter.default.post(name: .invalidateAllCaches, object: nil)

        print("✅ All caches invalidated")
    }
}
