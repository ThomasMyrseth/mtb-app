//
//  SignInWithApple.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 18/11/2025.
//

import Foundation
import AuthenticationServices
import SwiftUI
import Combine

class SignInWithAppleManager: NSObject, ObservableObject {
    
    static let shared = SignInWithAppleManager()
    private override init() {}

    @Published var appleUserID: String?
    // Updated completion to include continueUrl
    var completion: ((String?, String?, String?) -> Void)?

    func startSignInWithAppleFlow(completion: @escaping (String?, String?, String?) -> Void) {
        self.completion = completion

        let provider = ASAuthorizationAppleIDProvider()
        let request = provider.createRequest()
        request.requestedScopes = [.fullName, .email]

        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = self
        controller.presentationContextProvider = self
        controller.performRequests()
    }
}

extension SignInWithAppleManager: ASAuthorizationControllerDelegate {

    func authorizationController(controller: ASAuthorizationController,
                                 didCompleteWithAuthorization authorization: ASAuthorization) {

        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
              let identityTokenData = credential.identityToken,
              let identityToken = String(data: identityTokenData, encoding: .utf8) else {
            // Failed to get token
            DispatchQueue.main.async {
                self.completion?(nil, nil, nil)
            }
            return
        }

        let userIdentifier = credential.user
        let fullName = credential.fullName?.givenName ?? ""
        let email = credential.email ?? ""

        self.appleUserID = userIdentifier

        
        DispatchQueue.main.async {
            self.completion?(userIdentifier, fullName, email)
        }
    }

    func authorizationController(controller: ASAuthorizationController,
                                 didCompleteWithError error: Error) {
        print("Sign in with Apple error:", error.localizedDescription)
        DispatchQueue.main.async {
            self.completion?(nil, nil, nil)
        }
    }
}

extension SignInWithAppleManager: ASAuthorizationControllerPresentationContextProviding {
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        // iOS 15+ safe way
        return UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.windows.first { $0.isKeyWindow } ?? UIWindow()
    }
}

// Optional: check Apple credential state
func checkAppleCredentialState(userID: String) {
    let provider = ASAuthorizationAppleIDProvider()
    provider.getCredentialState(forUserID: userID) { state, error in
        switch state {
        case .authorized:
            print("Apple credential still valid")
        case .revoked:
            print("Apple credential revoked")
        case .notFound:
            print("Apple credential not found")
        default:
            break
        }
    }
}
