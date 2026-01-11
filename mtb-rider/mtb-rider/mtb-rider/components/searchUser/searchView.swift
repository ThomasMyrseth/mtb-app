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
                HStack(spacing: Spacing.sm) {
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
                .padding(Spacing.lg)
                .background(.ultraThinMaterial)
                .cornerRadius(Spacing.radiusLarge)
                .matchedGeometryEffect(id: "searchBar", in: namespace)
                .padding(.horizontal, Spacing.lg)
                .padding(.top, Spacing.sm)

                ScrollView {
                    LazyVStack(spacing: Spacing.sm) {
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
                    .padding(.horizontal, Spacing.lg)
                    .padding(.top, Spacing.sm)
                }
                .shadow(radius: Spacing.shadowRadius)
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
        HStack(spacing: Spacing.sm) {
            Image(systemName: "magnifyingglass")
            Text("Search users")
                .foregroundColor(.secondary)
            Spacer()
        }
        .padding(Spacing.lg)
        .background(.ultraThinMaterial)
        .cornerRadius(Spacing.radiusLarge)
        .matchedGeometryEffect(id: "searchBar", in: namespace)
        .onTapGesture(perform: onTap)
    }
}

private let columns = [
    GridItem(.adaptive(minimum: 90), spacing: Spacing.sm)
]

struct UserPill: View {
    let user: UserSearchResult
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            Text(user.fullName)
                .font(.subheadline)
                .lineLimit(1)
                .padding(.horizontal, Spacing.md)
                .frame(maxWidth: .infinity)
                .padding(.vertical, Spacing.sm)
                .background(
                    Capsule()
                        .fill(.ultraThinMaterial)
                )
        }
        .buttonStyle(.plain)
    }
}
