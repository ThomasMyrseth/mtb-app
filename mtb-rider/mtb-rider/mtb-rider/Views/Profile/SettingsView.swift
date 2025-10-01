import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var authService: AuthService
    @EnvironmentObject var rideService: RideService
    @EnvironmentObject var newLocationManager: NewLocationManager
    @Environment(\.dismiss) private var dismiss

    @State private var showingSignOutAlert = false
    @State private var showingDeleteDataAlert = false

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

                    NavigationLink(destination: Text("Units")) {
                        Label("Units & Preferences", systemImage: "ruler")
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
        _ = newLocationManager.requestAlwaysLocation()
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
        @State private var isLoading = false
        
        init(user: User) {
            self.user = user
            self._firstName = State(initialValue: user.firstname)
            self._lastName = State(initialValue: user.lastname)
            self._bio = State(initialValue: user.bio ?? "")
            self._location = State(initialValue: user.location ?? "")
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
                        TextField("Location", text: $location)
                    }
                    
                    Section("Profile Picture") {
                        HStack {
                            AsyncImage(url: URL(string: user.profileImageUrl ?? "")) { image in
                                image
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                            } placeholder: {
                                Circle()
                                    .fill(Color.blue.gradient)
                                    .overlay {
                                        Text(user.initials)
                                            .font(.title)
                                            .fontWeight(.bold)
                                            .foregroundColor(.white)
                                    }
                            }
                            .frame(width: 80, height: 80)
                            .clipShape(Circle())
                            
                            VStack(alignment: .leading) {
                                Button("Change Photo") {
                                    // Handle photo change
                                }
                                .buttonStyle(.bordered)
                                
                                Button("Remove Photo") {
                                    // Handle photo removal
                                }
                                .foregroundColor(.red)
                                .font(.caption)
                            }
                            
                            Spacer()
                        }
                        .padding(.vertical, 8)
                    }
                }
                .navigationTitle("Edit Profile")
                .navigationBarTitleDisplayMode(.inline)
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
            // TODO: Implement profile saving logic
            Task {
                // Add actual save implementation here
                await MainActor.run {
                    isLoading = false
                    dismiss()
                }
            }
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
