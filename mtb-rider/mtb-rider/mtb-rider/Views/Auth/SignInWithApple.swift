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

        if let credential = authorization.credential as? ASAuthorizationAppleIDCredential {

            let identityToken = credential.identityToken
            let userIdentifier = credential.user
            let fullName = credential.fullName?.givenName
            let email = credential.email

            self.appleUserID = userIdentifier

            //contact backend
            print("APPLE LOGIN SUCCESS")
            print("User ID:", userIdentifier)
            print("Name:", fullName ?? "Unknown")
            print("Email:", email ?? "Unknown")
            let continueUrl :String = APIService.shared.appleSingin(identityToken: identityToken, apple_user_id: userIdentifier, email: email, fullName: fullName)

            //callback function
            completion?(userIdentifier, fullName, email)
        }
    }

    func authorizationController(controller: ASAuthorizationController,
                                 didCompleteWithError error: Error) {
        print("Sign in with Apple error:", error.localizedDescription)
        completion?(nil, nil, nil)
    }
}

extension SignInWithAppleManager: ASAuthorizationControllerPresentationContextProviding {
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        return UIApplication.shared.windows.first!
    }
}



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



