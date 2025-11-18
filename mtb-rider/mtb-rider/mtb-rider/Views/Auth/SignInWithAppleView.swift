//
//  SignInWithAppleView.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 18/11/2025.
//

import SwiftUI
import AuthenticationServices

struct AppleSignInButton: View {
    var onComplete: (String?, String?, String?) -> Void

    var body: some View {
        SignInWithAppleButton(
            onRequest: { request in
                request.requestedScopes = [.fullName, .email]
            },
            onCompletion: { result in
                switch result {
                case .success(let auth):
                    if let credential = auth.credential as? ASAuthorizationAppleIDCredential {
                        onComplete(
                            credential.user,
                            credential.fullName?.givenName,
                            credential.email
                        )
                    }
                case .failure(let error):
                    print("Apple login failed:", error.localizedDescription)
                    onComplete(nil, nil, nil)
                }
            }
        )
        .frame(height: 45)
        .cornerRadius(8)
    }
}
