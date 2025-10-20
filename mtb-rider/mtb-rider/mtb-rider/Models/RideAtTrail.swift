import Foundation

struct RideAtTrail: Codable, Identifiable, Equatable {
    let id: UUID
    let createdAt: Date
    let rideId: String
    let trailId: UUID

    enum CodingKeys: String, CodingKey {
        case id
        case createdAt = "created_at"
        case rideId = "ride_id"
        case trailId = "trail_id"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        // ID - handle both string and UUID formats
        if let idString = try? container.decode(String.self, forKey: .id) {
            guard let uuid = UUID(uuidString: idString) else {
                throw DecodingError.dataCorruptedError(
                    forKey: .id,
                    in: container,
                    debugDescription: "Invalid UUID string: '\(idString)'"
                )
            }
            self.id = uuid
        } else {
            self.id = try container.decode(UUID.self, forKey: .id)
        }

        // createdAt
        if let createdAtString = try? container.decode(String.self, forKey: .createdAt) {
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            self.createdAt = formatter.date(from: createdAtString)
                ?? ISO8601DateFormatter().date(from: createdAtString)
                ?? Date()
        } else {
            self.createdAt = try container.decode(Date.self, forKey: .createdAt)
        }

        // rideId (text in DB)
        self.rideId = try container.decode(String.self, forKey: .rideId)

        // trailId - handle both string and UUID formats
        if let trailIdString = try? container.decode(String.self, forKey: .trailId) {
            guard let uuid = UUID(uuidString: trailIdString) else {
                throw DecodingError.dataCorruptedError(
                    forKey: .trailId,
                    in: container,
                    debugDescription: "Invalid UUID string: '\(trailIdString)'"
                )
            }
            self.trailId = uuid
        } else {
            self.trailId = try container.decode(UUID.self, forKey: .trailId)
        }
    }

    init(id: UUID = UUID(),
         createdAt: Date = Date(),
         rideId: String,
         trailId: UUID) {
        self.id = id
        self.createdAt = createdAt
        self.rideId = rideId
        self.trailId = trailId
    }
}
