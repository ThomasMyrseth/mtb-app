//
//  SignInWithAppleView.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 18/11/2025.
//

import SwiftUI
import AuthenticationServices

struct AppleSignInButton: View {
    @EnvironmentObject var authService: AuthService
    var onComplete: (Bool) -> Void

    var body: some View {
        SignInWithAppleButton(
            onRequest: { request in
                request.requestedScopes = [.fullName, .email]
            },
            onCompletion: { result in
                switch result {
                case .success(let auth):
                    if let credential = auth.credential as? ASAuthorizationAppleIDCredential,
                       let identityTokenData = credential.identityToken,
                       let identityToken = String(data: identityTokenData, encoding: .utf8) {

                        let email = credential.email

                        // Call through AuthService
                        Task {
                            do {
                                let (_, isNewUser) = try await authService.signInWithApple(
                                    identityToken: identityToken,
                                    email: email ?? ""
                                )

                                DispatchQueue.main.async {
                                    onComplete(isNewUser)
                                }
                            } catch {
                                print("Apple login error:", error)
                                DispatchQueue.main.async {
                                    onComplete(false)
                                }
                            }
                        }
                    }
                case .failure(let error):
                    print("Apple login failed:", error.localizedDescription)
                    onComplete(false)
                }
            }
        )
        .frame(height: 45)
        .cornerRadius(8)
    }
}
