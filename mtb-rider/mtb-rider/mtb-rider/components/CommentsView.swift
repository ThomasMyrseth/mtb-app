//
//  CommentsView.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 26/10/2025.
//

import SwiftUI

struct CommentsView: View {
    @State let post: Post //to be passed in from parent
    @State let user: User //to be passed in from parent
    @State var comments: [Comment] //to be passed in from parent
    @State var myNewComment: String = ""

    var body: some View {
        VStack {
            List(filteredComments, id: \.id) { comment in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("\(comment.user?.firstname ?? "") \(comment.user?.lastname ?? "")")
                            .font(.caption.bold())
                        Spacer()
                        Text("\(daysAgo(from: comment.date)) days ago")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                    Text(comment.comment)
                        .font(.body)
                }
                .padding(.vertical, 4)
            }

            HStack {
                TextField("New Comment", text: $myNewComment)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                Button(action: addComment) {
                    Text("Send")
                }
                .disabled(myNewComment.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding()
        }
    }

    // MARK: - Filter out comments that lack user data
    var filteredComments: [Comment] {
        comments.filter { $0.user != nil }
    }

    // MARK: - Helper for date delta in days
    func daysAgo(from date: Date) -> Int {
        let components = Calendar.current.dateComponents([.day], from: date, to: Date())
        return components.day ?? 0
    }

    // MARK: - Add new comment
    func addComment() {
        // Store the text locally before clearing it
        let commentText = myNewComment.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !commentText.isEmpty else { return }

        // Create the new comment
        let new = Comment(
            id: UUID(),
            createdAt: Date(),
            userId: user.id,
            rideId: UUID(uuidString: post.ride.id) ?? UUID(),
            comment: commentText,
            user: user,
        )

        // Update the local UI immediately
        comments.append(new)
        myNewComment = ""

        // Send to backend asynchronously
        Task {
            do {
                try await APIService.shared.addComment(postId: post.id, comment: commentText)
            } catch {
                print("❌ Failed to send comment:", error)
            }
        }
    }
}
