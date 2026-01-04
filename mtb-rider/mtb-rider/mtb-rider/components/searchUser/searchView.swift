//
//  searchView.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 04/01/2026.
//
import SwiftUI

struct SearchOverlayView: View {
    let namespace: Namespace.ID
    @Binding var isPresented: Bool

    @StateObject private var viewModel = UserSearchViewModel()
    @FocusState private var focused: Bool
    @Binding var selectedUser: User?

    func openProfileView(for user: User) {
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.3)
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation(.spring()) {
                        isPresented = false
                    }
                }

            VStack(spacing: 0) {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)

                    TextField("Search users", text: $viewModel.query)
                        .focused($focused)
                        .onChange(of: viewModel.query) {
                            viewModel.onQueryChange()
                        }

                    Button("Cancel") {
                        withAnimation(.spring()) {
                            isPresented = false
                        }
                    }
                }
                .padding()
                .background(.ultraThinMaterial)
                .cornerRadius(14)
                .matchedGeometryEffect(id: "searchBar", in: namespace)
                .padding(.horizontal)
                .padding(.top, 8)

                ScrollView {
                    LazyVStack(spacing: 8) {
                        ForEach(viewModel.results) { user in
                            UserPill(user: user) {
                                Task {
                                    do {
                                        let fullUser = await viewModel.getSelectedUser(userId: user.id)
                                        selectedUser = fullUser
                                        withAnimation(.spring()) {
                                            isPresented = false
                                        }
                                    } catch {
                                        print("❌ Failed to open profile")
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)
                }
                .shadow(radius: 8)
            }
        }
        .onAppear {
            focused = true
        }
    }
}
    



struct SearchBarView: View {
    let namespace: Namespace.ID
    let onTap: () -> Void

    var body: some View {
        HStack {
            Image(systemName: "magnifyingglass")
            Text("Search users")
                .foregroundColor(.secondary)
            Spacer()
        }
        .padding()
        .background(.ultraThinMaterial)
        .cornerRadius(14)
        .matchedGeometryEffect(id: "searchBar", in: namespace)
        .onTapGesture(perform: onTap)
    }
}

private let columns = [
    GridItem(.adaptive(minimum: 90), spacing: 8)
]

struct UserPill: View {
    let user: UserSearchResult
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            Text(user.fullName)
                .font(.subheadline)
                .lineLimit(1)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(.ultraThinMaterial)
                )
        }
        .buttonStyle(.plain)
    }
}
