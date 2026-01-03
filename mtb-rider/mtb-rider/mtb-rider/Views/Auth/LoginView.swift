import SwiftUI

struct LoginView: View {
    @EnvironmentObject var authService: AuthService
    @Binding var showingSignUp: Bool
    
    @State private var email = ""
    @State private var password = ""
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var continueSignup :Bool = false
    @State private var showContinueSignup = false
    @State private var goToFeed :Bool = false
    
    func onCompleteAppleSignin(isNewUser: Bool) {
        if isNewUser {
            print("New Apple user - showing profile completion")
            showContinueSignup = true
        } else {
            print("Returning Apple user - authentication complete")
            // No need to set anything - AuthService already handled it
        }
    }
    
    var body: some View {
        ZStack {
            // Gradient background matching OnboardingView
            LinearGradient(
                gradient: Gradient(colors: [Color.purple.opacity(0.8), Color.blue.opacity(0.6)]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 30) {
                    // App Logo/Title
                    VStack(spacing: 16) {
                        Image(systemName: "bicycle")
                            .font(.system(size: 80))
                            .foregroundColor(.white)
                            .shadow(color: .black.opacity(0.2), radius: 10, x: 0, y: 5)
                        
                        Text("MTB Rider")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                        
                        Text("Track your mountain biking adventures")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.9))
                    }
                    .padding(.top, 60)
                    
                    // Sign in with Apple
                    AppleSignInButton(onComplete: onCompleteAppleSignin)
                        .padding(.horizontal, 30)
                    
                    Spacer(minLength: 40)
                    
                    // Sign Up Link
                    VStack(spacing: 10) {
                        Text("Don't have an account?")
                            .foregroundColor(.white.opacity(0.9))
                        
                        Button("Sign Up") {
                            showingSignUp = false
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding(.horizontal, 30)
                        .padding(.vertical, 12)
                        .background(Color.white.opacity(0.2))
                        .cornerRadius(10)
                    }
                    .padding(.bottom, 30)
                }
            }
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $showContinueSignup) {
            if continueSignup {
                ContinueSignupWithAppleView()
            }
        }
        .alert("Error", isPresented: $showingAlert) {
            Button("OK") { }
        } message: {
            Text(alertMessage)
        }
        
        //go to the feed if gotToFeed=true
        .navigationDestination(isPresented: $goToFeed) {
            FeedView()
        }
    }

    private var isFormValid: Bool {
        authService.validateEmail(email) && authService.validatePassword(password)
    }

    private func signIn() {
        Task {
            do {
                let _ = try await authService.signIn(email: email, password: password)
            } catch {
                await MainActor.run {
                    alertMessage = error.localizedDescription
                    showingAlert = true
                }
            }
        }
    }
}

#Preview {
    NavigationView {
        LoginView(showingSignUp: .constant(true))
            .environmentObject(AuthService.shared)
    }
}
