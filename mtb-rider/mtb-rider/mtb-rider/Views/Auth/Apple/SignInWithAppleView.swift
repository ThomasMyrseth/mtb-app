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

    @AppStorage("firstname") var firstname: String = ""
    @AppStorage("lastname") var lastname: String = ""
    @AppStorage("email") var email: String = ""
    @AppStorage("userId") var userId: String = ""

    var onComplete: (Bool) -> Void

    var body: some View {
        // Optionally hide button if already signed in
        if userId.isEmpty {
            SignInWithAppleButton(
                onRequest: { request in
                    request.requestedScopes = [.fullName, .email]
                },
                onCompletion: { async result in
                    switch result {
                    case .success(let authorization):
                        if let credential = authorization.credential as? ASAuthorizationAppleIDCredential {

                            let userId = credential.user
                            let email = credential.email
                            let firstname = credential.fullName?.givenName
                            let lastname = credential.fullName?.familyName

                            self.userId = userId
                            self.email = email ?? ""
                            self.firstname = firstname ?? ""
                            self.lastname = lastname ?? ""
                            
                            //send data to supabase and create user, then to backedn
                            guard let identityToken = credential.identityToken,
                                  let idTokenString = String(data: identityToken, encoding: .utf8)
                            else {
                                print("Failed to get identity token")
                                onComplete(false)
                                return
                            }
                            
                            //send to supabase and let supabase set session + accestoken + refresh
                            let _ = await SupabaseManager.shared.signInWithApple(identityToken: idTokenString)

                            onComplete(true)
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
}
