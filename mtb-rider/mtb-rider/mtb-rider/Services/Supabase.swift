//
//  Supabase.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 02/01/2026.
//

import Foundation
import Supabase

final class SupabaseManager {
    static let shared = SupabaseManager()

    let client: SupabaseClient

    private init() {
        client = SupabaseClient(
            supabaseURL: URL(string: "https://qcjodpeyjaeaivvjbujv.supabase.co")!,
            supabaseKey: "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InFjam9kcGV5amFlYWl2dmpidWp2Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTA2Nzc1MzUsImV4cCI6MjA2NjI1MzUzNX0.u-IMtxg9DwUUY4CihK1VGUaPFfA4MRuehEd8LUEHBYs"
        )
    }

    // Set session after login/signup
    func setSession(accessToken: String, refreshToken: String) async throws {
        try await client.auth.setSession(
            accessToken: accessToken,
            refreshToken: refreshToken
        )
    }

    // Get current session
    var session: Session? {
        get async {
            try? await client.auth.session
        }
    }

    // Sign out
    func signOut() async throws {
        try await client.auth.signOut()
    }

    // Get access token (auto-refreshed by Supabase)
    func getAccessToken() async -> String? {
        await session?.accessToken
    }

    // Sign in with Apple using native Supabase integration
    func signInWithApple(identityToken: String) async throws -> Session {
        let session = try await client.auth.signInWithIdToken(
            credentials: .init(
                provider: .apple,
                idToken: identityToken
            )
        )
        
        //set the session in the client keychain
        let _ = KeychainHelper.save("token", for: session.accessToken) //automatically deletes existing token
        let _ = KeychainHelper.save("refreshToken", for: session.refreshToken)
        
        
        return session
    }
}
