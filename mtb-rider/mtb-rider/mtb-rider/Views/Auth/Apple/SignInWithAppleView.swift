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
    var onComplete: (String?, String?, Bool) -> Void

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

                        let userIdentifier = credential.user
                        let fullName = credential.fullName?.givenName
                        let email = credential.email

                        // Call through AuthService instead of APIService directly
                        Task {
                            do {
                                let (user, isNewUser) = try await authService.signInWithApple(
                                    identityToken: identityToken,
                                    appleUserId: userIdentifier,
                                    email: email ?? "",
                                    fullName: fullName ?? ""
                                )

                                DispatchQueue.main.async {
                                    onComplete(userIdentifier, fullName, isNewUser)
                                }
                            } catch {
                                print("Apple login error:", error)
                                DispatchQueue.main.async {
                                    onComplete(nil, nil, false)
                                }
                            }
                        }
                    }
                case .failure(let error):
                    print("Apple login failed:", error.localizedDescription)
                    onComplete(nil, nil, false)
                }
            }
        )
        .frame(height: 45)
        .cornerRadius(8)
    }
}
