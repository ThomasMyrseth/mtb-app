import Foundation

struct User: Codable, Identifiable, Equatable {
    let id: UUID
    let createdAt: Date
    let email: String
    let firstname: String
    let lastname: String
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
    
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        // ID
        let idString = try container.decode(String.self, forKey: .id)
        guard let uuid = UUID(uuidString: idString) else {
            throw DecodingError.dataCorruptedError(forKey: .id,
                                                   in: container,
                                                   debugDescription: "Invalid UUID string.")
        }
        self.id = uuid
        
        
        // createdAt
        let createdAtString = try container.decode(String.self, forKey: .createdAt)
        guard let createdAtDate = ISO8601DateFormatter().date(from: createdAtString) else {
            throw DecodingError.dataCorruptedError(forKey: .createdAt,
                                                   in: container,
                                                   debugDescription: "Invalid ISO8601 date string.")
        }
        self.createdAt = createdAtDate
        
        
        self.firstname = try container.decode(String.self, forKey: .firstname)
        self.lastname = try container.decode(String.self, forKey: .lastname)
        self.email = try container.decode(String.self, forKey: .email)
        self.nationality = try container.decodeIfPresent(String.self, forKey: .nationality)
        self.profileImageUrl = try container.decodeIfPresent(String.self, forKey: .profileImageUrl)
        self.bio = try container.decodeIfPresent(String.self, forKey: .bio)
        self.location = try container.decodeIfPresent(String.self, forKey: .location)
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
