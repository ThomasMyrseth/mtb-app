import Foundation

struct Gear: Codable, Identifiable, Equatable {
    let id: UUID
    let createdAt: Date
    let ownedBy: UUID
    var name: String
    var description: String?
    var type: String
    var brand: String?
    var url: String?

    enum CodingKeys: String, CodingKey {
        case id
        case createdAt = "created_at"
        case ownedBy = "owned_by"
        case name
        case description
        case type
        case brand
        case url
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        if let idString = try? container.decode(String.self, forKey: .id) {
            guard let uuid = UUID(uuidString: idString) else {
                throw DecodingError.dataCorruptedError(forKey: .id, in: container, debugDescription: "Invalid UUID: \(idString)")
            }
            self.id = uuid
        } else {
            self.id = try container.decode(UUID.self, forKey: .id)
        }

        if let ownedByString = try? container.decode(String.self, forKey: .ownedBy) {
            guard let uuid = UUID(uuidString: ownedByString) else {
                throw DecodingError.dataCorruptedError(forKey: .ownedBy, in: container, debugDescription: "Invalid UUID: \(ownedByString)")
            }
            self.ownedBy = uuid
        } else {
            self.ownedBy = try container.decode(UUID.self, forKey: .ownedBy)
        }

        if let createdAtString = try container.decodeIfPresent(String.self, forKey: .createdAt) {
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            self.createdAt = formatter.date(from: createdAtString)
                ?? ISO8601DateFormatter().date(from: createdAtString)
                ?? Date()
        } else {
            self.createdAt = Date()
        }

        self.name = try container.decode(String.self, forKey: .name)
        self.description = try container.decodeIfPresent(String.self, forKey: .description)
        self.type = try container.decode(String.self, forKey: .type)
        self.brand = try container.decodeIfPresent(String.self, forKey: .brand)
        self.url = try container.decodeIfPresent(String.self, forKey: .url)
    }

    init(id: UUID = UUID(), createdAt: Date = Date(), ownedBy: UUID, name: String, description: String? = nil, type: String, brand: String? = nil, url: String? = nil) {
        self.id = id
        self.createdAt = createdAt
        self.ownedBy = ownedBy
        self.name = name
        self.description = description
        self.type = type
        self.brand = brand
        self.url = url
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id.uuidString, forKey: .id)
        try container.encode(ownedBy.uuidString, forKey: .ownedBy)
        try container.encode(name, forKey: .name)
        try container.encodeIfPresent(description, forKey: .description)
        try container.encode(type, forKey: .type)
        try container.encodeIfPresent(brand, forKey: .brand)
        try container.encodeIfPresent(url, forKey: .url)
    }
}

extension Gear {
    static let allTypes = ["bikes", "clothes", "shoes", "bike parts", "protection", "tech", "accessories/other"]

    var typeDisplayName: String {
        switch type {
        case "bikes": return "Bike"
        case "clothes": return "Clothes"
        case "shoes": return "Shoes"
        case "bike parts": return "Bike Parts"
        case "protection": return "Protection"
        case "tech": return "Tech"
        case "accessories/other": return "Accessories"
        default: return type.capitalized
        }
    }
}
