import SwiftUI

struct LoginView: View {
    @EnvironmentObject var authService: AuthService
    @Binding var showingSignUp: Bool

    @State private var email = ""
    @State private var password = ""
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var continueUrl :String? = nil
    
    
    func onCompleteAppleSignin(user :String?, fullname :String?, email :String?, continueUrl :String?) {
        self.continueUrl = continueUrl
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 30) {
                // App Logo/Title
                VStack(spacing: 16) {
                    Image(systemName: "bicycle")
                        .font(.system(size: 80))
                        .foregroundColor(.blue)

                    Text("MTB Rider")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)

                    Text("Track your mountain biking adventures")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.top, 40)

                // Login Form
                VStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Email")
                            .font(.headline)
                            .foregroundColor(.primary)

                        TextField("Enter your email", text: $email)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .autocapitalization(.none)
                            .keyboardType(.emailAddress)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Password")
                            .font(.headline)
                            .foregroundColor(.primary)

                        SecureField("Enter your password", text: $password)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                    }

                    // Login Button
                    Button(action: signIn) {
                        HStack {
                            if authService.isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    .scaleEffect(0.8)
                            } else {
                                Text("Sign In")
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                    }
                    .disabled(authService.isLoading || !isFormValid)

                }
                .padding(.horizontal, 20)
                
                
                //log in with apple
                AppleSignInButton(onComplete: onCompleteAppleSignin)
                //TODO: handle the next screenene

                Spacer(minLength: 40)

                // Sign Up Link
                VStack(spacing: 10) {
                    Text("Don't have an account?")
                        .foregroundColor(.secondary)

                    Button("Sign Up") {
                        showingSignUp = false
                    }
                    .foregroundColor(.blue)
                    .fontWeight(.semibold)
                }
            }
        }
        .navigationBarHidden(true)
        .alert("Error", isPresented: $showingAlert) {
            Button("OK") { }
        } message: {
            Text(alertMessage)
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
