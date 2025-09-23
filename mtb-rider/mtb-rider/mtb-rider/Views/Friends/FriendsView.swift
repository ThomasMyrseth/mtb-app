import SwiftUI

struct FriendsView: View {
    @State private var searchText = ""
    @State private var followers: [User] = []
    @State private var following: [User] = []
    @State private var isLoading = false

    var body: some View {
        NavigationView {
            VStack {
                SearchBar(text: $searchText)
                    .padding(.horizontal)

                SegmentedFriendsView(
                    followers: followers,
                    following: following,
                    isLoading: isLoading
                )
            }
            .navigationTitle("Friends")
            .onAppear {
                loadFriends()
            }
        }
    }

    private func loadFriends() {
        // Placeholder implementation
        isLoading = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            isLoading = false
        }
    }
}

struct SegmentedFriendsView: View {
    let followers: [User]
    let following: [User]
    let isLoading: Bool
    @State private var selectedSegment = 0

    var body: some View {
        VStack {
            Picker("Friends", selection: $selectedSegment) {
                Text("Following (\(following.count))").tag(0)
                Text("Followers (\(followers.count))").tag(1)
            }
            .pickerStyle(SegmentedPickerStyle())
            .padding()

            if isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    let users = selectedSegment == 0 ? following : followers
                    ForEach(users) { user in
                        UserRowView(user: user)
                    }
                }
            }
        }
    }
}

struct UserRowView: View {
    let user: User

    var body: some View {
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
                            .foregroundColor(.white)
                            .fontWeight(.semibold)
                    }
            }
            .frame(width: 50, height: 50)
            .clipShape(Circle())

            VStack(alignment: .leading) {
                Text(user.fullName)
                    .font(.headline)

                if let location = user.location {
                    Text(location)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            Button("Follow") {
                // Follow action
            }
            .buttonStyle(.bordered)
        }
        .padding(.vertical, 4)
    }
}

struct SearchBar: View {
    @Binding var text: String

    var body: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)

            TextField("Search friends...", text: $text)
                .textFieldStyle(PlainTextFieldStyle())
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(10)
    }
}

#Preview {
    FriendsView()
}