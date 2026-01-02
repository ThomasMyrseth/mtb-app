//
//  Supabase.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 02/01/2026.
//

let supabase = SupabaseClient(
    supabaseURL: URL(string: SUPABASE_URL)!,
    supabaseKey: SUPABASE_ANON_KEY
)

try await supabase.auth.setSession(
    accessToken: response.accessToken,
    refreshToken: response.refreshToken
)

let session = try await supabase.auth.session

if session != nil {
    // User already logged in
} else {
    // Show login
}

try await supabase.auth.signOut()
