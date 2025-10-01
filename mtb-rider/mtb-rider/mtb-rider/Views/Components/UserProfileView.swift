import SwiftUI

struct UserProfileView: View {
    let user: User
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Profile Header
                    VStack(spacing: 16) {
                        AsyncImage(url: URL(string: user.profileImageUrl ?? "")) { image in
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Circle()
                                .fill(Color.blue.gradient)
                                .overlay {
                                    Text(user.initials)
                                        .font(.largeTitle)
                                        .fontWeight(.bold)
                                        .foregroundColor(.white)
                                }
                        }
                        .frame(width: 120, height: 120)
                        .clipShape(Circle())

                        VStack(spacing: 8) {
                            Text(user.fullName)
                                .font(.title)
                                .fontWeight(.bold)

                            if let location = user.location {
                                Label(location, systemImage: "location")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }

                            if let bio = user.bio {
                                Text(bio)
                                    .font(.body)
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal)
                            }
                        }

                        Button("Follow") {
                            // Follow user action
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding()

                    // Recent Rides
                    Text("Recent Rides")
                        .font(.title2)
                        .fontWeight(.bold)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal)

                    // Placeholder for rides
                    Text("No public rides")
                        .foregroundColor(.secondary)
                        .padding()

                    Spacer()
                }
            }
            .navigationTitle(user.fullName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    UserProfileView(user: User.sample)
}