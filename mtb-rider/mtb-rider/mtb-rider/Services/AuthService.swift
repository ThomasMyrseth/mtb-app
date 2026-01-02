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
    
    func signInWithApple(identityToken: String, email: String) async throws -> (User?, Bool) {
        isLoading = true
        defer { isLoading = false }

        do {
            // Use native Supabase Apple Sign In
            _ = try await SupabaseManager.shared.signInWithApple(identityToken: identityToken)

            // Try to fetch user profile to determine if new user
            do {
                let user = try await apiService.getCurrentUser()

                // Check if profile is complete (has all required fields)
                let isProfileComplete = !user.firstname.isEmpty &&
                                       !user.lastname.isEmpty &&
                !user.bio!.isEmpty

                if isProfileComplete {
                    // Returning user with complete profile
                    await MainActor.run {
                        self.currentUser = user
                        self.isAuthenticated = true
                    }
                    return (user, false)
                } else {
                    // New user or incomplete profile
                    return (nil, true)
                }
            } catch {
                // If getCurrentUser fails, treat as new user needing profile completion
                print("⚠️ Could not fetch user profile, treating as new user: \(error)")
                return (nil, true)
            }

        } catch {
            print("❌ Apple sign in failed: \(error)")
            throw AuthError.signInFailed
        }
    }


    // MARK: - Private Methods

    private func checkCurrentUser() {
        Task {
            // Check if Supabase has a valid session by checking for access token
            if await SupabaseManager.shared.session != nil {
                await validateAndRestoreUser()
            } else {
                print("ℹ️ No session found, user needs to authenticate")
            }
        }
    }

    private func validateAndRestoreUser() async {
        isLoading = true
        defer { Task { @MainActor in self.isLoading = false } }

        do {
            // Supabase automatically refreshes if needed
            let user = try await apiService.getCurrentUser()
            await MainActor.run {
                self.currentUser = user
                self.isAuthenticated = true
            }
            print("✅ Successfully restored user session")
        } catch {
            print("❌ Failed to fetch current user: \(error)")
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
