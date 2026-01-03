//
//  SignInWithAppleView.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 18/11/2025.
//

import SwiftUI
import AuthenticationServices

struct AppleSignInButton: View {
    @Environment(\.colorScheme) var colorScheme
    @EnvironmentObject var authService: AuthService

    var onComplete: (Bool) -> Void

    var body: some View {
            SignInWithAppleButton(
                onRequest: { request in
                    request.requestedScopes = [.fullName, .email]
                },
                onCompletion: { result in
                    switch result {
                    case .success(let authorization):
                        if let credential = authorization.credential as? ASAuthorizationAppleIDCredential {
                            
                            //send data to supabase and create user, then to backedn
                            guard let identityToken = credential.identityToken,
                                  let idTokenString = String(data: identityToken, encoding: .utf8)
                            else {
                                print("Failed to get identity token")
                                onComplete(false)
                                return
                            }
                            
                            //send to supabase and let supabase set session + accestoken + refresh
                            Task {
                                do {
                                    let _ = try await SupabaseManager.shared.signInWithApple(identityToken: idTokenString)

                                    await MainActor.run {
                                        onComplete(true)
                                    }
                                } catch {
                                    print("Supabase sign-in failed:", error)
                                    await MainActor.run {
                                        onComplete(false)
                                    }
                                }
                            }
                        } else {
                            onComplete(false)
                        }

                    case .failure(let error):
                        print("Apple login failed:", error.localizedDescription)
                        onComplete(false)
                    }
                }
            )
            .signInWithAppleButtonStyle(
                colorScheme == .dark ? .white : .black
            )
            .frame(height: 45)
            .cornerRadius(8)
        }
}
