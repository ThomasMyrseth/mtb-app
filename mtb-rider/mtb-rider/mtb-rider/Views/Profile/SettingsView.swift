import SwiftUI
import PhotosUI

struct SettingsView: View {
    @EnvironmentObject var authService: AuthService
    private var apiService: APIService = APIService.shared
    @EnvironmentObject var rideService: RideService
    @EnvironmentObject var newLocationManager: NewLocationManager
    @Environment(\.dismiss) private var dismiss

    @State private var showingSignOutAlert = false
    @State private var showingDeleteDataAlert = false
    @State private var showingClearCacheAlert = false
    @AppStorage("unitSystem") private var unitSystem: String = UnitSystem.metric.rawValue

    var body: some View {
        NavigationView {
            List {
                // Profile Section
                Section("Profile") {
                    if let user = authService.currentUser {
                        NavigationLink(destination: EditProfileView(user: user)) {
                            Label("Edit Profile", systemImage: "person.circle")
                        }
                    }

                    NavigationLink(destination: Text("Privacy Settings")) {
                        Label("Privacy", systemImage: "lock")
                    }
                }

                // App Settings
                Section("App Settings") {
                    NavigationLink(destination: Text("Notifications")) {
                        Label("Notifications", systemImage: "bell")
                    }

                    Picker(selection: $unitSystem, label: Label("Units & Preferences", systemImage: "ruler")) {
                        Text("Metric (km, m, km/h)")
                            .tag(UnitSystem.metric.rawValue)
                        Text("Imperial (mi, ft, mph)")
                            .tag(UnitSystem.imperial.rawValue)
                    }
                    .onChange(of: unitSystem) { newValue in
                        updateUnitPreference(newValue)
                    }

                    Button(action: requestLocationPermission) {
                        Label("Location Permissions", systemImage: "location")
                    }
                }

                // Data Section
                Section("Data") {
                    NavigationLink(destination: Text("Export Data")) {
                        Label("Export Ride Data", systemImage: "square.and.arrow.up")
                    }

                    Button(action: { showingDeleteDataAlert = true }) {
                        Label("Delete All Ride Data", systemImage: "trash")
                            .foregroundColor(.red)
                    }
                    
                    Button(action: { showingClearCacheAlert = true }) {
                        Label("Clear All Caches", systemImage: "arrow.clockwise")
                            .foregroundColor(.red)
                    }
                }

                // Support Section
                Section("Support") {
                    NavigationLink(destination: Text("Help & FAQ")) {
                        Label("Help & FAQ", systemImage: "questionmark.circle")
                    }

                    NavigationLink(destination: Text("Contact Support")) {
                        Label("Contact Support", systemImage: "envelope")
                    }

                    NavigationLink(destination: Text("About")) {
                        Label("About", systemImage: "info.circle")
                    }
                }

                // Account Section
                Section("Account") {
                    Button(action: { showingSignOutAlert = true }) {
                        Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                            .foregroundColor(.red)
                    }
                }

                // Debug Section (for testing only)
                #if DEBUG
                Section("Debug") {
                    Button(action: {
                        Task {
                            do {
                                try await DataSeeder.shared.seedPendingRide()
                                // Notification or alert to user
                            } catch {
                                print("❌ Failed to seed ride: \(error)")
                            }
                        }
                    }) {
                        Label("Seed Pending Ride", systemImage: "flask.fill")
                    }
                    
                    Button(action: {
                        Task {
                            do {
                                try await DataSeeder.shared.seedBikeparkRide()
                            }
                            catch {
                                print("failed to seed bikepark mode ride")
                            }
                        }
                    }) {
                        Label("Seed bikepark ride", systemImage: "flask.fill")
                    }

                    Button(action: {
                        Task {
                            do {
                                try await DataSeeder.shared.seedFullBikeparkDay()
                            } catch {
                                print("❌ Failed to seed full bikepark day: \(error)")
                            }
                        }
                    }) {
                        Label("Seed full bikepark day", systemImage: "mountain.2.fill")
                    }
                }
                #endif
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .alert("Sign Out", isPresented: $showingSignOutAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Sign Out", role: .destructive) {
                    signOut()
                }
            } message: {
                Text("Are you sure you want to sign out?")
            }
            .alert("Delete Data", isPresented: $showingDeleteDataAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Delete", role: .destructive) {
                    deleteAllData()
                }
            } message: {
                Text("This will permanently delete all your ride data. This action cannot be undone.")
            }
            .alert("Clear Caches", isPresented: $showingClearCacheAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Clear", role: .destructive) {
                    CacheManager.invalidateAllCaches()
                }
            } message: {
                Text("Are you sure you want to clear all caches? This action cannot be undone.")
            }
        }
    }

    private func signOut() {
        Task {
            do {
                try await authService.signOut()
                dismiss()
            } catch {
                print("❌ Sign out failed: \(error)")
            }
        }
    }

    private func deleteAllData() {
        Task {
            do {
                try await rideService.deleteAllRides()
                print("✅ All ride data deleted")
            } catch {
                print("❌ Failed to delete data: \(error)")
            }
        }
    }

    private func requestLocationPermission() {
        newLocationManager.requestAlwaysLocation()
    }

    private func updateUnitPreference(_ newSystem: String) {
        Task {
            if let user = authService.currentUser {
                do {
                    try await APIService.shared.updateProfile(
                        firstname: user.firstname,
                        lastname: user.lastname,
                        bio: user.bio ?? "",
                        nationality: user.nationality ?? "",
                        location: user.location ?? "",
                        unitSystem: newSystem,
                        profileImageURI: nil,
                        coverImageURI: nil
                    )
                    //kill all caches
                    CacheManager.invalidateAllCaches()
                    // Request a reload of user state to ensure frontend remains in sync
                    try? await apiService.getCurrentUser(policy: .force)
                } catch {
                    print("❌ Failed to sync unit preference to backend: \(error)")
                }
            }
        }
    }
}

struct EditProfileView: View {
        let user: User
        @EnvironmentObject var authService: AuthService
        @Environment(\.dismiss) private var dismiss
        
        @State private var firstName: String
        @State private var lastName: String
        @State private var bio: String
        @State private var location: String
        @State private var nationality: String
        @State private var imageURL: String
        @State private var isLoading = false
        @State private var selectedPhoto: UIImage?
        @State private var selectedImageURL: URL?
        @State private var selectedCoverPhoto: UIImage?
        @State private var selectedCoverImageURL: URL?
        @State private var showingProfileImagePicker = false
        @State private var showingCoverImagePicker = false
        
        init(user: User) {
            self.user = user
            self._firstName = State(initialValue: user.firstname)
            self._lastName = State(initialValue: user.lastname)
            self._bio = State(initialValue: user.bio ?? "")
            self._location = State(initialValue: user.location ?? "")
            self._nationality = State(initialValue: user.nationality ?? "")
            self._imageURL = State(initialValue: user.profileImageUrl ?? "")
        }
        
        var body: some View {
            NavigationView {
                Form {
                    Section("Personal Information") {
                        TextField("First Name", text: $firstName)
                        TextField("Last Name", text: $lastName)
                    }
                    
                    Section("Profile") {
                        TextField("Bio", text: $bio, axis: .vertical)
                            .lineLimit(3...6)
                        TextField("Home trail:", text: $location)
                    }
                    
                    Section("Nationality") {
                        Picker("Nationality", selection: $nationality) {
                            Text("Not specified").tag("")
                            ForEach(NSLocale.isoCountryCodes.sorted(by: {
                                (Locale.current as NSLocale).localizedString(forCountryCode: $0) ?? "" <
                                (Locale.current as NSLocale).localizedString(forCountryCode: $1) ?? ""
                            }), id: \.self) { code in
                                if let name = (Locale.current as NSLocale).localizedString(forCountryCode: code) {
                                    Text(name).tag(name)
                                }
                            }
                        }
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
                                AsyncImage(url: URL(string: user.profileImageUrl ?? "")) { image in
                                    image
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                } placeholder: {
                                    Circle()
                                        .fill(AppColors.accentPrimary.gradient)
                                        .overlay {
                                            Text(user.initials)
                                                .font(.title)
                                                .fontWeight(.bold)
                                                .foregroundColor(.white)
                                        }
                                }
                                .frame(width: 80, height: 80)
                                .clipShape(Circle())
                            }

                            VStack(alignment: .leading) {
                                Button("Change Photo") {
                                    showingProfileImagePicker = true
                                }
                                .buttonStyle(.bordered)
                                .sheet(isPresented: $showingProfileImagePicker) {
                                    ImagePicker(image: $selectedPhoto, allowEditing: .constant(true))
                                }

                                Button("Remove Photo") {
                                    selectedPhoto = nil
                                    selectedImageURL = nil
                                }
                                .foregroundColor(.red)
                                .font(.caption)
                            }

                            Spacer()
                        }
                        .padding(.vertical, 8)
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
                            } else if let coverUrl = user.coverImageUrl, let url = URL(string: coverUrl) {
                                AsyncImage(url: url) { image in
                                    image
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                } placeholder: {
                                    gradientBackground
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
                                Button("Change Cover Photo") {
                                    showingCoverImagePicker = true
                                }
                                .buttonStyle(.bordered)
                                .sheet(isPresented: $showingCoverImagePicker) {
                                    ImagePicker(image: $selectedCoverPhoto, allowEditing: .constant(true))
                                }

                                if selectedCoverImageURL != nil || user.coverImageUrl != nil {
                                    Button("Remove Cover") {
                                        selectedCoverPhoto = nil
                                        selectedCoverImageURL = nil
                                        // Note: We might want a way to explicitly remove the cover from the server
                                    }
                                    .foregroundColor(.red)
                                    .font(.caption)
                                }
                            }
                        }
                        .padding(.vertical, 8)
                    }
                }
                .navigationTitle("Edit Profile")
                .navigationBarTitleDisplayMode(.inline)
                .onChange(of: selectedPhoto) { newValue in
                    Task {
                        if let image = newValue, let data = image.jpegData(compressionQuality: 0.8) {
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
                        if let image = newValue, let data = image.jpegData(compressionQuality: 0.8) {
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
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Cancel") {
                            dismiss()
                        }
                    }
                    
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Save") {
                            saveProfile()
                        }
                        .disabled(isLoading)
                    }
                }
            }
        }
        
        private func saveProfile() {
            isLoading = true

            Task {
                do {
                    try await APIService.shared.updateProfile(
                        firstname: firstName,
                        lastname: lastName,
                        bio: bio,
                        nationality: nationality,
                        location: location,
                        unitSystem: UserDefaults.standard.string(forKey: "unitSystem") ?? "metric",
                        profileImageURI: selectedImageURL,
                        coverImageURI: selectedCoverImageURL
                    )
                    
                    Task {
                        try? await APIService.shared.getCurrentUser(policy: .force)
                    }
                    

                    await MainActor.run {
                        isLoading = false
                        dismiss()
                    }
                } catch {
                    print("❌ Failed to update profile: \(error)")
                    await MainActor.run {
                        isLoading = false
                    }
                }
            }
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
    }

struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView()
            .environmentObject(AuthService.shared)
            .environmentObject(RideService.shared)
            .environmentObject(NewLocationManager.shared)
    }
}
