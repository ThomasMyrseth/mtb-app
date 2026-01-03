//
//  RefreshController.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 03/01/2026.
//

import Foundation
import Combine

@MainActor
final class RefreshController: ObservableObject {
    static let shared = RefreshController()

    @Published private(set) var isRefreshing = false

    func refreshAll() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        do {
            async let user  = APIService.shared.getCurrentUser(policy: .force)
            async let feed  = APIService.shared.fetchFeed(policy: .force)
            async let rides = APIService.shared.getMyRides(policy: .force)

            _ = try await (user, feed, rides)
        } catch {
            print("🔴 Global refresh failed:", error)
        }
    }
}
