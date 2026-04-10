import SwiftUI

struct LoginView: View {
    @EnvironmentObject var authService: AuthService
    
    @State private var email = ""
    @State private var password = ""
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var showContinueSignup :Bool = false
    @State private var goToFeed :Bool = false
    @State private var appleFirstName: String = ""
    @State private var appleLastName: String = ""
    @State private var appleEmail: String = ""
    
    func onCompleteAppleSignin(isNewUser: Bool?, error: Error?, firstName: String?, lastName: String?, email: String?) {
        if let error = error {
            print("Apple sign-in failed:", error)
            // show alert / toast / error UI here
            return
        }

        guard let isNewUser = isNewUser else {
            print("Unexpected state: isNewUser is nil without error")
            return
        }

        print("DEBUG LOGIN VIEW: onCompleteAppleSignin received firstName: \(String(describing: firstName)), lastName: \(String(describing: lastName))")

        if isNewUser {
            appleFirstName = firstName ?? ""
            appleLastName = lastName ?? ""
            appleEmail = email ?? ""
            print("DEBUG LOGIN VIEW: Set state appleFirstName: '\(appleFirstName)', appleLastName: '\(appleLastName)'")
            showContinueSignup = true
        } else {
            Task {
                await AuthService.shared.refreshUser()
            }
        }
    }
    
    var body: some View {
        ZStack {
            LinearGradient(
                gradient: Gradient(colors: [
                    AppColors.accentPrimary.opacity(0.8),
                    AppColors.accentSecondary.opacity(0.6)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: Spacing.xxxl) {
                    // App Logo/Title
                    VStack(spacing: Spacing.lg) {
                        Image(systemName: "bicycle")
                            .font(.system(size: 80))
                            .foregroundColor(.white)
                            .shadow(color: .black.opacity(0.2), radius: 10, x: 0, y: 5)
                        
                        Text("SINGLETRACK")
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
                        .padding(.horizontal, Spacing.xxxl)
                }
            }
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $showContinueSignup) {
            ContinueSignupWithAppleView(
                firstname: appleFirstName,
                lastname: appleLastName,
                email: appleEmail
            )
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
