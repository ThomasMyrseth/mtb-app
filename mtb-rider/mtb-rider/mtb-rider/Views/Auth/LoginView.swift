import SwiftUI

struct LoginView: View {
    @EnvironmentObject var authService: AuthService
    
    @State private var email = ""
    @State private var password = ""
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var showContinueSignup :Bool = false
    @State private var goToFeed :Bool = false
    
    func onCompleteAppleSignin(isNewUser: Bool?, error: Error?) {
        if let error = error {
            print("Apple sign-in failed:", error)
            // show alert / toast / error UI here
            return
        }

        guard let isNewUser = isNewUser else {
            print("Unexpected state: isNewUser is nil without error")
            return
        }

        if isNewUser {
            showContinueSignup = true
        } else {
            AuthService.shared.isAuthenticated = true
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
                }
            }
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $showContinueSignup) {
            ContinueSignupWithAppleView()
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
}

#Preview {
    NavigationView {
        LoginView()
            .environmentObject(AuthService.shared)
    }
}
