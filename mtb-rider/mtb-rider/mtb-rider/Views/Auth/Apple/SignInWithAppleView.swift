//
//  SignInWithAppleView.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 18/11/2025.
//

import SwiftUI
import AuthenticationServices
internal import Auth

struct AppleSignInButton: View {
    @Environment(\.colorScheme) var colorScheme
    @EnvironmentObject var authService: AuthService

    var onComplete: (_ isNewUser: Bool?, _ error: Error?, _ firstName: String?, _ lastName: String?, _ email: String?) -> Void

    var body: some View {
            SignInWithAppleButton(
                onRequest: { request in
                    request.requestedScopes = [.fullName, .email]
                },
                onCompletion: { result in
                    switch result {
                    case .success(let authorization):
                        if let credential = authorization.credential as? ASAuthorizationAppleIDCredential {
                            
                            // Extract Apple-provided name (only sent on very first sign in)
                            let userIdentifier = credential.user
                            let fullName = credential.fullName
                            let email = credential.email
                            
                            // Use the fullName to get the first and last names
                            let givenName = fullName?.givenName
                            let familyName = fullName?.familyName

                            // You must store this information securely (e.g., in your backend database or user defaults)
                            // because it will not be provided in subsequent logins.
                            print("User Identifier: \(userIdentifier)")
                            print("Given Name: \(givenName ?? "N/A")")
                            print("Family Name: \(familyName ?? "N/A")")
                            print("Email: \(email ?? "N/A")")
                            
                            
                            
                            let extractedFirstName = credential.fullName?.givenName
                            let extractedLastName = credential.fullName?.familyName
                            
                            print("DEBUG APPLE SIGN IN: extractedFirstName = \(String(describing: extractedFirstName))")
                            print("DEBUG APPLE SIGN IN: extractedLastName = \(String(describing: extractedLastName))")

                            
                            //send data to supabase and create user, then to backedn
                            guard let identityToken = credential.identityToken,
                                  let idTokenString = String(data: identityToken, encoding: .utf8)
                            else {
                                print("Failed to get identity token")
                                return
                            }
                            
                            //send to supabase and let supabase set session + accestoken + refresh
                            Task {
                                do {
                                    let session = try await SupabaseManager.shared.signInWithApple(identityToken: idTokenString)

                                    await MainActor.run {
                                        let userId = session.user.id
                                        print("logging in user with id: \(userId)")
                                        //check if this is a new user
                                        Task {
                                            do {
                                                let userId = session.user.id

                                                // Check if user exists
                                                let response = try await APIService.shared.fetchUser(
                                                    id: userId.uuidString
                                                )

                                                let isNewUser = (response == nil)

                                                await MainActor.run {
                                                    onComplete(isNewUser, nil, extractedFirstName, extractedLastName, email)
                                                }

                                            } catch {
                                                await MainActor.run {
                                                    onComplete(false, error, nil, nil, nil)
                                                }
                                            }
                                        }
                                    }
                                } catch {
                                    print("Supabase sign-in failed:", error)
                                    await MainActor.run {
                                        onComplete(nil, NSError(domain: "AppleAuth", code: 0, userInfo: [NSLocalizedDescriptionKey: "Supabase signIn failed with error: \(error)"]), nil, nil, nil)
                                    }
                                }
                            }
                        } else {
                            onComplete(nil, NSError(domain: "AppleAuth", code: 0, userInfo: [NSLocalizedDescriptionKey: "Unknown error while signing in with supabase"]), nil, nil, nil)
                        }

                    case .failure(let error):
                        print("Apple login failed:", error.localizedDescription)
                        onComplete(nil, NSError(domain: "AppleAuth", code: 0, userInfo: [NSLocalizedDescriptionKey: "apple login failed with error: \(error.localizedDescription)"]), nil, nil, nil)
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
