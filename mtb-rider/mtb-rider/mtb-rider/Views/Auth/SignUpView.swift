import SwiftUI

struct SignUpView: View {
    @EnvironmentObject var authService: AuthService
    @Binding var showingLogin: Bool

    @State private var firstName = ""
    @State private var lastName = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var showingAlert = false
    @State private var alertMessage = ""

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
                            .font(.system(size: 60))
                            .foregroundColor(.white)
                            .shadow(color: .black.opacity(0.2), radius: 10, x: 0, y: 5)

                        Text("Join MTB Rider")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .foregroundColor(.white)

                        Text("Start tracking your rides today")
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.9))
                    }
                    .padding(.top, 40)

                    // Sign Up Form with card style
                    VStack(spacing: 20) {
                        HStack(spacing: 15) {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("First Name")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white.opacity(0.9))

                                TextField("First name", text: $firstName)
                                    .padding()
                                    .background(Color.white.opacity(0.9))
                                    .cornerRadius(12)
                                    .autocapitalization(.words)
                            }

                            VStack(alignment: .leading, spacing: 8) {
                                Text("Last Name")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white.opacity(0.9))

                                TextField("Last name", text: $lastName)
                                    .padding()
                                    .background(Color.white.opacity(0.9))
                                    .cornerRadius(12)
                                    .autocapitalization(.words)
                            }
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Email")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.white.opacity(0.9))

                            TextField("Enter your email", text: $email)
                                .padding()
                                .background(Color.white.opacity(0.9))
                                .cornerRadius(12)
                                .autocapitalization(.none)
                                .keyboardType(.emailAddress)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Password")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.white.opacity(0.9))

                            SecureField("Create a password", text: $password)
                                .padding()
                                .background(Color.white.opacity(0.9))
                                .cornerRadius(12)

                            Text("Password must be at least 6 characters")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.8))
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Confirm Password")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.white.opacity(0.9))

                            SecureField("Confirm your password", text: $confirmPassword)
                                .padding()
                                .background(Color.white.opacity(0.9))
                                .cornerRadius(12)
                        }

                        // Validation Messages
                        if !passwordsMatch && !confirmPassword.isEmpty {
                            HStack {
                                Image(systemName: "exclamationmark.triangle.fill")
                                Text("Passwords do not match")
                            }
                            .foregroundColor(.yellow)
                            .font(.caption)
                            .fontWeight(.semibold)
                        }

                        // Sign Up Button
                        Button(action: signUp) {
                            HStack {
                                if authService.isLoading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .purple))
                                        .scaleEffect(0.8)
                                } else {
                                    Text("Create Account")
                                        .font(.title3)
                                        .fontWeight(.bold)
                                }
                            }
                            .foregroundColor(.purple)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .background(Color.white)
                            .cornerRadius(16)
                            .shadow(color: .black.opacity(0.2), radius: 10, x: 0, y: 5)
                        }
                        .disabled(authService.isLoading || !isFormValid)
                        .opacity((authService.isLoading || !isFormValid) ? 0.6 : 1.0)
                    }
                    .padding(.horizontal, 30)

                    Spacer(minLength: 20)

                    // Login Link
                    VStack(spacing: 10) {
                        Text("Already have an account?")
                            .foregroundColor(.white.opacity(0.9))

                        Button("Sign In") {
                            showingLogin = true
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
        .alert("Error", isPresented: $showingAlert) {
            Button("OK") { }
        } message: {
            Text(alertMessage)
        }
    }

    private var isFormValid: Bool {
        authService.validateName(firstName) &&
        authService.validateName(lastName) &&
        authService.validateEmail(email) &&
        authService.validatePassword(password) &&
        passwordsMatch
    }

    private var passwordsMatch: Bool {
        password == confirmPassword
    }

    private func signUp() {
        Task {
            do {
                let _ = try await authService.signUp(
                    email: email,
                    password: password,
                    firstName: firstName,
                    lastName: lastName
                )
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
        SignUpView(showingLogin: .constant(false))
            .environmentObject(AuthService.shared)
    }
}