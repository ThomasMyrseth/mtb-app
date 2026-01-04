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

    var body: some View {
        VStack(spacing: 0) {

            HStack {
                Image(systemName: "magnifyingglass")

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
            .background(Color.black.opacity(0.3))
            .matchedGeometryEffect(id: "searchBar", in: namespace)

            Divider()

            List(viewModel.results) { user in
                Button {
                    // handle selection
                    withAnimation {
                        isPresented = false
                    }
                } label: {
                    Text(user.fullName)
                }
            }
        }
        .ignoresSafeArea()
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
