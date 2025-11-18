//
//  SignInWithAppleView.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 18/11/2025.
//

import SwiftUI
import AuthenticationServices

struct AppleSignInButton: View {
    var onComplete: (String?, String?, String?, String?) -> Void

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

                        // Call your backend asynchronously
                        Task {
                            do {
                                let response = try await APIService.shared.appleSignin(
                                    identityToken: identityToken,
                                    appleUserId: userIdentifier,
                                    email: email ?? "",
                                    fullName: fullName ?? ""
                                )

                                // Pass continueUrl from backend
                                DispatchQueue.main.async {
                                    onComplete(userIdentifier, fullName, email, response.continue_url)
                                }
                            } catch {
                                print("Apple login error:", error)
                                DispatchQueue.main.async {
                                    onComplete(nil, nil, nil, nil)
                                }
                            }
                        }
                    }
                case .failure(let error):
                    print("Apple login failed:", error.localizedDescription)
                    onComplete(nil, nil, nil, nil)
                }
            }
        )
        .frame(height: 45)
        .cornerRadius(8)
    }
}
