import Foundation

struct User: Codable, Identifiable, Equatable, Hashable {
    let id: UUID
    let createdAt: Date
    let email: String?
    let firstname: String
    let lastname: String
    let nationality: String?
    let profileImageUrl: String?
    let bio: String?
    let location: String?
    let coverImageUrl: String?
    let unitSystem: String?
    let streak: Int?
    let yearlyRides: Int?
    let totalRides: Int?
    let badges: [String]?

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
        case coverImageUrl = "cover_image_url"
        case unitSystem = "unit_system"
        case streak
        case yearlyRides = "yearly_rides"
        case totalRides = "total_rides"
        case badges
    }
    
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        // ID - handle both string and UUID formats
        if let idString = try? container.decode(String.self, forKey: .id) {
            guard let uuid = UUID(uuidString: idString) else {
                throw DecodingError.dataCorruptedError(forKey: .id,
                                                       in: container,
                                                       debugDescription: "Invalid UUID string: '\(idString)'")
            }
            self.id = uuid
        } else {
            self.id = try container.decode(UUID.self, forKey: .id)
        }
        
        
        // createdAt (optional in JSON)
        if let createdAtString = try container.decodeIfPresent(String.self, forKey: .createdAt) {
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            self.createdAt = formatter.date(from: createdAtString)
                ?? ISO8601DateFormatter().date(from: createdAtString)
                ?? Date() // fallback to now
        } else if let createdAtDate = try container.decodeIfPresent(Date.self, forKey: .createdAt) {
            self.createdAt = createdAtDate
        } else {
            self.createdAt = Date()
        }
        
        
        self.firstname = try container.decode(String.self, forKey: .firstname)
        self.lastname = try container.decode(String.self, forKey: .lastname)
        self.email = try container.decodeIfPresent(String.self, forKey: .email) //might be nil
        self.nationality = try container.decodeIfPresent(String.self, forKey: .nationality)
        self.profileImageUrl = try container.decodeIfPresent(String.self, forKey: .profileImageUrl)
        self.bio = try container.decodeIfPresent(String.self, forKey: .bio)
        self.location = try container.decodeIfPresent(String.self, forKey: .location)
        self.coverImageUrl = try container.decodeIfPresent(String.self, forKey: .coverImageUrl)
        self.unitSystem = try container.decodeIfPresent(String.self, forKey: .unitSystem)
        self.streak = try container.decodeIfPresent(Int.self, forKey: .streak)
        self.yearlyRides = try container.decodeIfPresent(Int.self, forKey: .yearlyRides)
        self.totalRides = try container.decodeIfPresent(Int.self, forKey: .totalRides)
        self.badges = try container.decodeIfPresent([String].self, forKey: .badges)
    }

    init(id: UUID = UUID(),
         createdAt: Date = Date(),
         email: String,
         firstname: String,
         lastname: String,
         nationality: String? = nil,
         profileImageUrl: String? = nil,
         bio: String? = nil,
         location: String? = nil,
         coverImageUrl: String? = nil,
         unitSystem: String? = "metric",
         streak: Int? = nil,
         yearlyRides: Int? = nil,
         totalRides: Int? = nil,
         badges: [String]? = nil) {
        self.id = id
        self.createdAt = createdAt
        self.email = email
        self.firstname = firstname
        self.lastname = lastname
        self.nationality = nationality
        self.profileImageUrl = profileImageUrl
        self.bio = bio
        self.location = location
        self.coverImageUrl = coverImageUrl
        self.unitSystem = unitSystem
        self.streak = streak
        self.yearlyRides = yearlyRides
        self.totalRides = totalRides
        self.badges = badges
    }

    var fullName: String {
        "\(firstname) \(lastname)"
    }

    var initials: String {
        let firstInitial = firstname.first?.uppercased() ?? ""
        let lastInitial = lastname.first?.uppercased() ?? ""
        return "\(firstInitial)\(lastInitial)"
    }

    static let sample = User(
        createdAt: Calendar.current.date(from: DateComponents(year: 2023, month: 8, day: 15, hour: 10, minute: 30))!,
        email: "alex.rider@example.com",
        firstname: "Alex",
        lastname: "Rider",
        nationality: "USA",
        profileImageUrl: "https://example.com/profile/alex-rider.jpg",
        bio: "Mountain biking enthusiast who loves exploring new trails and pushing limits on technical terrain.",
        location: "San Francisco, CA",
        coverImageUrl: nil,
        unitSystem: "metric"
    )
}
