import Foundation

struct User: Codable, Identifiable, Equatable {
    let id: String
    let createdAt: Date
    let firstname: String
    let lastname: String
    let email: String
    let nationality: String?
    let profileImageUrl: String?
    let bio: String?
    let location: String?

    enum CodingKeys: String, CodingKey {
        case id
        case createdAt = "created_at"
        case firstname
        case lastname
        case email
        case nationality
        case profileImageUrl = "profile_image_url"
        case bio
        case location
    }

    var fullName: String {
        "\(firstname) \(lastname)"
    }

    var initials: String {
        let firstInitial = firstname.first?.uppercased() ?? ""
        let lastInitial = lastname.first?.uppercased() ?? ""
        return "\(firstInitial)\(lastInitial)"
    }
}

extension User {
    static let sample = User(
        id: UUID().uuidString,
        createdAt: Date(),
        firstname: "John",
        lastname: "Doe",
        email: "john.doe@example.com",
        nationality: "US",
        profileImageUrl: nil,
        bio: "Mountain biking enthusiast",
        location: "San Francisco, CA"
    )
}