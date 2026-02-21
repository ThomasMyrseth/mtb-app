//
//  ContinueSignupWithAppleView.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 18/11/2025.
//

import SwiftUI
import PhotosUI

struct ContinueSignupWithAppleView: View {

    @State private var firstname: String = ""
    @State private var lastname: String = ""
    @State private var nationality: String = ""
    @State private var location: String = ""
    @State private var bio: String = ""
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var selectedImageURL: URL?
    @State private var selectedCoverPhoto: PhotosPickerItem?
    @State private var selectedCoverImageURL: URL?

    @State private var isLoading: Bool = false
    @State private var error: Error?
    @State private var showValidationError: Bool = false
    @State private var validationMessage: String = ""

    var body: some View {
        NavigationView {
            if isLoading {
                VStack(spacing: Spacing.sm) {
                    ProgressView()
                    Text("Setting up your profile...")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .padding(.top, Spacing.sm)
                }
            } else if let error = error {
                VStack(spacing: Spacing.lg) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 50))
                        .foregroundColor(.red)

                    Text("Oops! Something went wrong")
                        .font(.headline)

                    Text(error.localizedDescription)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, Spacing.lg)

                    Button("Try Again") {
                        self.error = nil
                    }
                    .buttonStyle(.bordered)
                }
                .padding(Spacing.lg)
            } else {
                Form {
                    Section("Personal Information") {
                        TextField("First Name", text: $firstname)
                            .textContentType(.givenName)

                        TextField("Last Name", text: $lastname)
                            .textContentType(.familyName)
                    }

                    Section("Profile") {
                        TextField("Bio", text: $bio, axis: .vertical)
                            .lineLimit(3...6)

                        TextField("Home trail", text: $location)
                            .textContentType(.location)
                    }

                    Section("Nationality") {
                        Picker("Country", selection: $nationality) {
                            Text("Select your country").tag("")
                            ForEach(NSLocale.isoCountryCodes.sorted(by: {
                                (Locale.current as NSLocale).localizedString(forCountryCode: $0) ?? "" <
                                (Locale.current as NSLocale).localizedString(forCountryCode: $1) ?? ""
                            }), id: \.self) { code in
                                if let name = (Locale.current as NSLocale).localizedString(forCountryCode: code) {
                                    HStack(spacing: Spacing.xs) {
                                        Text(countryFlag(for: name))
                                        Text(name)
                                    }.tag(name)
                                }
                            }
                        }
                        .pickerStyle(.navigationLink)
                    }

                    Section("Profile Picture") {
                        HStack(spacing: Spacing.md) {
                            if let selectedImageURL = selectedImageURL {
                                AsyncImage(url: selectedImageURL) { image in
                                    image
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                } placeholder: {
                                    ProgressView()
                                }
                                .frame(width: 80, height: 80)
                                .clipShape(Circle())
                            } else {
                                Circle()
                                    .fill(AppColors.accentPrimary.gradient)
                                    .frame(width: 80, height: 80)
                                    .overlay {
                                        Image(systemName: "person.fill")
                                            .font(.largeTitle)
                                            .foregroundColor(.white)
                                    }
                            }

                            VStack(alignment: .leading, spacing: Spacing.sm) {
                                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                                    Text("Choose Photo")
                                }
                                .buttonStyle(.bordered)

                                if selectedImageURL != nil {
                                    Button("Remove Photo") {
                                        selectedPhoto = nil
                                        selectedImageURL = nil
                                    }
                                    .foregroundColor(.red)
                                    .font(.caption)
                                }
                            }

                            Spacer()
                        }
                        .padding(.vertical, Spacing.sm)
                    }

                    Section("Cover Photo") {
                        VStack(alignment: .leading, spacing: Spacing.md) {
                            if let selectedCoverImageURL = selectedCoverImageURL {
                                AsyncImage(url: selectedCoverImageURL) { image in
                                    image
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                } placeholder: {
                                    ProgressView()
                                }
                                .frame(height: 120)
                                .frame(maxWidth: .infinity)
                                .clipped()
                                .cornerRadius(Spacing.radiusMedium)
                            } else {
                                gradientBackground
                                    .frame(height: 120)
                                    .frame(maxWidth: .infinity)
                                    .cornerRadius(Spacing.radiusMedium)
                            }

                            HStack {
                                PhotosPicker(selection: $selectedCoverPhoto, matching: .images) {
                                    Text("Choose Cover Photo")
                                }
                                .buttonStyle(.bordered)

                                if selectedCoverImageURL != nil {
                                    Button("Remove Cover") {
                                        selectedCoverPhoto = nil
                                        selectedCoverImageURL = nil
                                    }
                                    .foregroundColor(.red)
                                    .font(.caption)
                                }
                            }
                        }
                        .padding(.vertical, Spacing.sm)
                    }

                    Section {
                        Button(action: completeSignup) {
                            HStack {
                                Spacer()
                                Text("Complete Signup")
                                    .fontWeight(.semibold)
                                Spacer()
                            }
                        }
                        .disabled(firstname.isEmpty || lastname.isEmpty || bio.isEmpty || nationality.isEmpty || location.isEmpty)
                    }
                }
                .navigationTitle("Complete Your Profile")
                .navigationBarTitleDisplayMode(.large)
                .onChange(of: selectedPhoto) { newValue in
                    Task {
                        if let data = try? await newValue?.loadTransferable(type: Data.self) {
                            // Save to temporary file
                            let tempURL = FileManager.default.temporaryDirectory
                                .appendingPathComponent(UUID().uuidString)
                                .appendingPathExtension("jpg")

                            try? data.write(to: tempURL)
                            await MainActor.run {
                                selectedImageURL = tempURL
                            }
                        }
                    }
                }
                .onChange(of: selectedCoverPhoto) { newValue in
                    Task {
                        if let data = try? await newValue?.loadTransferable(type: Data.self) {
                            // Save to temporary file
                            let tempURL = FileManager.default.temporaryDirectory
                                .appendingPathComponent(UUID().uuidString)
                                .appendingPathExtension("jpg")

                            try? data.write(to: tempURL)
                            await MainActor.run {
                                selectedCoverImageURL = tempURL
                            }
                        }
                    }
                }
                .alert("Validation Error", isPresented: $showValidationError) {
                    Button("OK") { }
                } message: {
                    Text(validationMessage)
                }
            }
        }
    }

    private func completeSignup() {
        // Validate all required fields
        guard !firstname.isEmpty else {
            validationMessage = "First name is required"
            showValidationError = true
            return
        }

        guard !lastname.isEmpty else {
            validationMessage = "Last name is required"
            showValidationError = true
            return
        }

        guard !bio.isEmpty else {
            validationMessage = "Bio is required"
            showValidationError = true
            return
        }

        guard !nationality.isEmpty else {
            validationMessage = "Nationality is required"
            showValidationError = true
            return
        }

        guard !location.isEmpty else {
            validationMessage = "Home trail location is required"
            showValidationError = true
            return
        }

        isLoading = true

        Task {
            do {
                try await APIService.shared.updateProfile(
                    firstname: firstname,
                    lastname: lastname,
                    bio: bio,
                    nationality: nationality,
                    location: location,
                    unitSystem: UserDefaults.standard.string(forKey: "unitSystem"),
                    profileImageURI: selectedImageURL,
                    coverImageURI: selectedCoverImageURL
                )

                // Fetch the complete user profile now
                _ = try await APIService.shared.getCurrentUser()

                await MainActor.run {
                    isLoading = false
                    // Now set authenticated with complete profile
                    AuthService.shared.isAuthenticated = true
                }
            } catch {
                await MainActor.run {
                    self.error = error
                    isLoading = false
                }
            }
        }
    }
}

private func countryFlag(for countryName: String) -> String {
    // Find the country code for the given country name
    let countryCodes = NSLocale.isoCountryCodes

    for code in countryCodes {
        if let name = (Locale.current as NSLocale).localizedString(forCountryCode: code),
           name.lowercased() == countryName.lowercased() {
            // Convert country code to flag emoji
            let base: UInt32 = 127397
            var flag = ""
            for scalar in code.unicodeScalars {
                if let flagScalar = UnicodeScalar(base + scalar.value) {
                    flag.append(String(flagScalar))
                }
            }
            return flag
        }
    }

    return "🇦🇶" // Default globe emoji if country not found
}

private var gradientBackground: some View {
    LinearGradient(
        gradient: Gradient(colors: [
            AppColors.accentPrimary.opacity(0.6),
            AppColors.accentSecondary.opacity(0.6)
        ]),
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

