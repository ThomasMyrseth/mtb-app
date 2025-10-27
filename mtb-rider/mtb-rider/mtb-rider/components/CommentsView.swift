//
//  CommentsView.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 26/10/2025.
//

import SwiftUI

struct CommentsView: View {
    @Binding var post: Post
    @Binding var user: User
    @Binding var comments: [Comment]
    @State var myNewComment: String = ""

    var body: some View {
        VStack {
            List(comments.filter { $0.user != nil }, id: \.id) { comment in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        if let user = comment.user {
                            Text("\(user.firstname) \(user.lastname)")
                                .font(.caption.bold())
                        } else {
                            Text("Unknown user")
                                .font(.caption.bold())
                        }
                        Spacer()
                        Text("\(daysAgo(from: comment.createdAt)) days ago")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                    Text(comment.comment)
                        .font(.body)
                }
                .padding(.vertical, 4)
            }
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
