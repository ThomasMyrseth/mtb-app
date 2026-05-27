import Foundation

struct OGPreview: Codable {
    let title: String?
    let description: String?
    let imageUrl: String?
    let url: String
    let domain: String?

    enum CodingKeys: String, CodingKey {
        case title
        case description
        case imageUrl = "image_url"
        case url
        case domain
    }
}
