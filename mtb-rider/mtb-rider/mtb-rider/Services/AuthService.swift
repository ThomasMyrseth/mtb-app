import Foundation
import Combine
import AuthenticationServices


class AuthService: ObservableObject {
    static let shared = AuthService()

    private let apiService = APIService.shared

    @Published var currentUser: User?
    @Published var isAuthenticated = false
    @Published var isLoading = false

    private var cancellables = Set<AnyCancellable>()

    private init() {
        // Listen for API service authentication changes
        setupAuthListener()

        // Check if user is already logged in
        checkCurrentUser()
    }

    // MARK: - Authentication Methods

    func signUp(email: String, password: String, firstName: String, lastName: String) async throws -> User {
        isLoading = true
        defer { isLoading = false }

        do {
            let response = try await apiService.register(
                email: email,
                password: password,
                firstName: firstName,
                lastName: lastName
            )

            let user = response.user

            await MainActor.run {
                self.currentUser = user
                self.isAuthenticated = true
            }

            return user

        } catch {
            print("❌ Sign up failed: \(error)")
            throw AuthError.signUpFailed
        }
    }

    func signIn(email: String, password: String) async throws -> User {
        isLoading = true
        defer { isLoading = false }

        do {
            let response = try await apiService.login(
                email: email,
                password: password
            )

            let user = response.user

            await MainActor.run {
                self.currentUser = user
                self.isAuthenticated = true
            }

            return user

        } catch {
            print("❌ Sign in failed: \(error)")
            throw AuthError.signInFailed
        }
    }

    func signOut() async throws {
        isLoading = true
        defer { isLoading = false }

        // Clear tokens and user data
        apiService.logout()

        await MainActor.run {
            self.currentUser = nil
            self.isAuthenticated = false
        }

        print("✅ User signed out successfully")
    }

    func OLDsignInWithApple(identityToken: String, appleUserId: String, email: String, fullName: String) async throws -> (User, Bool) {
        isLoading = true
        defer { isLoading = false }

        do {
            print("signing in with apple: identityToken: \(identityToken), userid: \(appleUserId), email: \(email), fullName: \(fullName)")
            let response = try await apiService.appleSignin(
                identityToken: identityToken,
                appleUserId: appleUserId,
                email: email,
                fullName: fullName
            )

            let user = response.user
            let isNewUser = response.is_new_user ?? false

            await MainActor.run {
                self.currentUser = user
                if (!isNewUser) {
                    self.isAuthenticated = true
                }
            }

            return (user, isNewUser)

        } catch {
            print("❌ Apple sign in failed: \(error)")
            throw AuthError.signInFailed
        }
    }

    func signInWithApple() {
        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = [.email, .fullName]

        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = self
        controller.presentationContextProvider = self
        controller.performRequests()
    }
    
    func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithAuthorization authorization: ASAuthorization
    ) {
        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
              let identityToken = credential.identityToken,
              let tokenString = String(data: identityToken, encoding: .utf8)
        else { return }

        // Send tokenString to Flask
    }


    // MARK: - Private Methods

    private func setupAuthListener() {
        // Listen for changes in API service authentication
        apiService.$accessToken
            .receive(on: DispatchQueue.main)
            .sink { [weak self] token in
                self?.isAuthenticated = (token != nil)
                if token == nil {
                    self?.currentUser = nil
                }
            }
            .store(in: &cancellables)
    }

    private func checkCurrentUser() {
        // If we have a token, try to fetch current user
        if apiService.isAuthenticated {
            Task {
                await validateAndRestoreUser()
            }
        } else {
            print("ℹ️ No tokens found, user needs to authenticate")
        }
    }

    private func validateAndRestoreUser() async {
        isLoading = true
        defer {
            Task { @MainActor in
                self.isLoading = false
            }
        }

        do {
            // Try to fetch current user with existing token
            let user = try await apiService.getCurrentUser()
            await MainActor.run {
                self.currentUser = user
                self.isAuthenticated = true
            }
            print("✅ Successfully restored user session")
        } catch APIError.unauthorized {
            print("⚠️ Access token expired, attempting refresh...")
            await attemptTokenRefresh()
        } catch {
            print("❌ Failed to fetch current user: \(error)")
            // Clear invalid tokens
            await MainActor.run {
                self.apiService.logout()
                self.currentUser = nil
                self.isAuthenticated = false
            }
        }
    }

    private func attemptTokenRefresh() async {
        // Check if we have a refresh token
        guard apiService.refreshToken != nil else {
            print("❌ No refresh token available, user needs to re-authenticate")
            await MainActor.run {
                self.apiService.logout()
                self.currentUser = nil
                self.isAuthenticated = false
            }
            return
        }

        do {
            // Try to refresh the token using the explicit refresh endpoint
            _ = try await apiService.refreshAccessToken()
            print("✅ Successfully refreshed access token")

            // Now try to get current user with the new token
            let user = try await apiService.getCurrentUser()
            await MainActor.run {
                self.currentUser = user
                self.isAuthenticated = true
            }
            print("✅ Successfully restored user session after token refresh")
        } catch {
            print("❌ Token refresh failed: \(error)")
            // Clear all tokens and require re-authentication
            await MainActor.run {
                self.apiService.logout()
                self.currentUser = nil
                self.isAuthenticated = false
            }
        }
    }

    // MARK: - Utility Methods

    func getCurrentUserId() -> UUID? {
        return currentUser?.id
    }

    var isLoggedIn: Bool {
        return isAuthenticated && currentUser != nil
    }
}

// MARK: - AuthError

enum AuthError: Error, LocalizedError {
    case signUpFailed
    case signInFailed
    case signOutFailed
    case invalidCredentials
    case userNotFound

    var errorDescription: String? {
        switch self {
        case .signUpFailed:
            return "Failed to create account. Please try again."
        case .signInFailed:
            return "Failed to sign in. Please check your credentials."
        case .signOutFailed:
            return "Failed to sign out. Please try again."
        case .invalidCredentials:
            return "Invalid email or password."
        case .userNotFound:
            return "User not found."
        }
    }
}

// MARK: - Authentication Views Helper

extension AuthService {
    func validateEmail(_ email: String) -> Bool {
        let emailRegex = #"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$"#
        return NSPredicate(format: "SELF MATCHES %@", emailRegex).evaluate(with: email)
    }

    func validatePassword(_ password: String) -> Bool {
        return password.count >= 6
    }

    func validateName(_ name: String) -> Bool {
        return !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
