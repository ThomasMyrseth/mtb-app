//
//  searchUserModel.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 04/01/2026.
//

import Combine
import Foundation

@MainActor
final class UserSearchViewModel: ObservableObject {
    @Published var query: String = ""
    @Published var results: [UserSearchResult] = []
    @Published var isLoading = false

    private var searchTask: Task<Void, Never>?

    func onQueryChange() {
        searchTask?.cancel()

        searchTask = Task {
            try? await Task.sleep(nanoseconds: 300_000_000) // 300ms to not make a ddos
            await search()
        }
    }

    func search() async {
        guard query.count >= 2 else {
            results = []
            return
        }

        do {
            results = try await APIService.shared.searchUsers(query: query)
        } catch {
            results = []
        }
    }
    
    func getSelectedUser(userId: UUID) async -> User? {
        let userIdString = userId.uuidString
    
        do {
            let response = try await APIService.shared.fetchUser(id: userIdString)
            return response
        } catch {
            print("Could not open the profile")
            return nil
        }
    }
}
