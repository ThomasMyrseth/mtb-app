//
//  CommentsView.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 26/10/2025.
//

import SwiftUI

struct CommentsView: View {
    @Binding var post: Post
    let currentUser: User
    @State var myNewComment: String = ""

    var body: some View {
        VStack(spacing: Spacing.sm) {
            ForEach($post.comments) { $comment in
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    HStack(spacing: Spacing.xs) {
                        Text("\(comment.userName)")
                            .font(.caption.bold())
                        Spacer()
                        Text("\(daysAgo(from: comment.createdAt)) days ago")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                    Text(comment.comment)
                        .font(.body)
                }
                .padding(.vertical, Spacing.xs)
            }

            HStack(spacing: Spacing.sm) {
                TextField("New Comment", text: $myNewComment)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                Button(action: addComment) {
                    Text("Send")
                }
                .disabled(myNewComment.trimmingCharacters(in: .whitespaces).isEmpty)
                .foregroundColor(.primary)
            }
            .padding(Spacing.lg)
        }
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
        guard !commentText.isEmpty else { print("comment is empty!"); return }

        // Create the new comment
        let new = Comment(
            id: UUID(),
            createdAt: Date(),
            userId: currentUser.id,
            rideId: UUID(uuidString: post.id)!,
            comment: commentText,
            userName: currentUser.firstname + " " + currentUser.lastname,
        )

        // Update the local UI immediately
        var updatedPost = post
        updatedPost.comments.append(new)
        post = updatedPost   //trigger rerender by updating the root post, not a subcompoentnt
        myNewComment = ""

        // Send to backend asynchronously
        Task {
            do {
                try await APIService.shared.addComment(postId: post.id, comment: commentText, userName: new.userName)
            } catch {
                print("❌ Failed to send comment:", error)
            }
        }
    }
}
