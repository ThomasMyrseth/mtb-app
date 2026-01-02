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

    @State private var isLoading: Bool = false
    @State private var error: Error?
    @State private var showValidationError: Bool = false
    @State private var validationMessage: String = ""

    var body: some View {
        NavigationView {
            if isLoading {
                VStack {
                    ProgressView()
                    Text("Setting up your profile...")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .padding(.top, 8)
                }
            } else if let error = error {
                VStack(spacing: 16) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 50))
                        .foregroundColor(.red)

                    Text("Oops! Something went wrong")
                        .font(.headline)

                    Text(error.localizedDescription)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)

                    Button("Try Again") {
                        self.error = nil
                    }
                    .buttonStyle(.bordered)
                }
                .padding()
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
                                    HStack {
                                        Text(countryFlag(for: name))
                                        Text(name)
                                    }.tag(name)
                                }
                            }
                        }
                        .pickerStyle(.navigationLink)
                    }

                    Section("Profile Picture") {
                        HStack {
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
                                    .fill(Color.blue.gradient)
                                    .frame(width: 80, height: 80)
                                    .overlay {
                                        Image(systemName: "person.fill")
                                            .font(.largeTitle)
                                            .foregroundColor(.white)
                                    }
                            }

                            VStack(alignment: .leading, spacing: 8) {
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
                        .padding(.vertical, 8)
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
                        .disabled(firstname.isEmpty || lastname.isEmpty || bio.isEmpty || nationality.isEmpty || location.isEmpty || selectedImageURL == nil)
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

        guard selectedImageURL != nil else {
            validationMessage = "Profile picture is required"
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
                    imageURI: selectedImageURL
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

