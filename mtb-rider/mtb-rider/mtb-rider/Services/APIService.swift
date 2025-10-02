import Foundation
import Combine
protocol Uploadable {}

class APIService: ObservableObject {
    static let shared = APIService()

    private let baseURL = "http://10.52.193.136:8080"
    @Published var accessToken: String?
    @Published var refreshToken: String?

    private let session = URLSession.shared
    private var cancellables = Set<AnyCancellable>()

    private init() {}

    // MARK: - Authentication State

    var isAuthenticated: Bool {
        return accessToken != nil
    }

    // MARK: - Generic Network Methods

    private func makeRequest<T: Codable>(
        endpoint: String,
        method: HTTPMethod = .GET,
        body: Data? = nil,
        responseType: T.Type,
        requiresAuth: Bool = true
    ) async throws -> T {
        guard let url = URL(string: "\(baseURL)\(endpoint)") else {
            throw APIError.invalidURL
        }
        
        print("making a request to \(url.absoluteString)")

        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        // Add authorization header if required and token exists
        if requiresAuth {
            guard let token = accessToken else {
                throw APIError.unauthorized
            }
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        if let body = body {
            request.httpBody = body
        }

        do {
            let (data, response) = try await session.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw APIError.invalidResponse
            }

            // Check for new tokens in response headers
            if let newAccessToken = httpResponse.value(forHTTPHeaderField: "X-New-Access-Token") {
                await MainActor.run {
                    self.accessToken = newAccessToken
                }
                print("✅ Access token updated from response headers")
            }

            switch httpResponse.statusCode {
            case 200...299:
                let decoder = JSONDecoder()
                decoder.dateDecodingStrategy = .iso8601
                return try decoder.decode(responseType, from: data)
            case 401:
                // Clear token on 401 - user needs to re-authenticate
                await MainActor.run {
                    self.accessToken = nil
                }
                throw APIError.unauthorized
            case 404:
                throw APIError.notFound
            case 500...599:
                throw APIError.serverError
            default:
                throw APIError.unknownError(httpResponse.statusCode)
            }
        } catch let error as APIError {
            throw error
        } catch {
            throw APIError.networkError(error)
        }
    }

    
    // MARK: - Multiparty form request (for adding files)
    private func makeMultipartRequest<T: Codable>(
        endpoint: String,
        method: HTTPMethod = .POST,
        formFields: [String: String],
        files: [URL],
        responseType: T.Type,
        requiresAuth: Bool = true
    ) async throws -> T {
        guard let url = URL(string: "\(baseURL)\(endpoint)") else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue

        if requiresAuth {
            guard let token = accessToken else { throw APIError.unauthorized }
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let boundary = UUID().uuidString
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()

        // Add form fields
        for (key, value) in formFields {
            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append("Content-Disposition: form-data; name=\"\(key)\"\r\n\r\n".data(using: .utf8)!)
            body.append("\(value)\r\n".data(using: .utf8)!)
        }

        // Add files
        for fileURL in files {
            let filename = fileURL.lastPathComponent
            let data = try Data(contentsOf: fileURL)
            let mimeType = "application/octet-stream" // or detect based on file type

            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append("Content-Disposition: form-data; name=\"files\"; filename=\"\(filename)\"\r\n".data(using: .utf8)!)
            body.append("Content-Type: \(mimeType)\r\n\r\n".data(using: .utf8)!)
            body.append(data)
            body.append("\r\n".data(using: .utf8)!)
        }

        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        request.httpBody = body

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              200..<300 ~= httpResponse.statusCode else {
            throw APIError.unknownError((response as? HTTPURLResponse)?.statusCode ?? -1)
        }

        return try JSONDecoder().decode(responseType, from: data)
    }
    
    // MARK: - Authentication Methods

    func login(email: String, password: String) async throws -> LoginResponse {
        let endpoint = "/auth/login"
        let body = [
            "email": email,
            "password": password
        ]
        let data = try JSONSerialization.data(withJSONObject: body)
        let response: LoginResponse = try await makeRequest(
            endpoint: endpoint,
            method: .POST,
            body: data,
            responseType: LoginResponse.self,
            requiresAuth: false
        )

        // Store the access token
        await MainActor.run {
            self.accessToken = response.access_token
            self.refreshToken = response.refresh_token
        }

        return response
    }

    func register(email: String, password: String, firstName: String, lastName: String, nationality: String? = nil) async throws -> LoginResponse {
        let endpoint = "/auth/register"
        var body: [String: Any] = [
            "email": email,
            "password": password,
            "firstname": firstName,
            "lastname": lastName
        ]
        if let nationality = nationality {
            body["nationality"] = nationality
        }

        let data = try JSONSerialization.data(withJSONObject: body)
        let response: LoginResponse = try await makeRequest(
            endpoint: endpoint,
            method: .POST,
            body: data,
            responseType: LoginResponse.self,
            requiresAuth: false
        )

        // Store the access token
        await MainActor.run {
            self.accessToken = response.access_token
        }

        return response
    }

    func logout() {
        accessToken = nil
    }

    func getCurrentUser() async throws -> User {
        let endpoint = "/user/me"
        return try await makeRequest(endpoint: endpoint, responseType: User.self)
    }

    // MARK: - Feed Methods

    struct FeedResponse: Codable {
        let myLatestPost: Post
        let posts: [Post]
    }
    
    func fetchFeed() async throws -> FeedResponse {
        let endpoint = "/feed/my-feed"
        let res = try await makeRequest(endpoint: endpoint, responseType: FeedResponse.self)
        
        print("received: \(res.myLatestPost), \(res.posts)")
        return res
    }

    func likePost(postId: String) async throws {
        let endpoint = "/likes"
        let body = ["post_id": postId]
        let data = try JSONSerialization.data(withJSONObject: body)
        let _: EmptyResponse = try await makeRequest(endpoint: endpoint, method: .POST, body: data, responseType: EmptyResponse.self)
    }

    func unlikePost(postId: String) async throws {
        let endpoint = "/likes?post_id=eq.\(postId)"
        let _: EmptyResponse = try await makeRequest(endpoint: endpoint, method: .DELETE, responseType: EmptyResponse.self)
    }

    // MARK: - User Methods

    func fetchUser(id: String) async throws -> User {
        let endpoint = "/user/\(id)"
        return try await makeRequest(endpoint: endpoint, responseType: User.self)
    }


    // MARK: - Ride Methods



    struct RideUpload: Codable {
        let ride: Ride
        let rideData: [RideData]
        let newTrail: Trail? // optional, if you need it
    }

    func uploadRide(_ ride: Ride, rideData: [RideData], newTrail: Trail? = nil) async throws -> Post {
        let endpoint = "/rides/sync"

        let payload = RideUpload(ride: ride, rideData: rideData, newTrail: newTrail)

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(payload)

        return try await makeRequest(
            endpoint: endpoint,
            method: .POST,
            body: data,
            responseType: Post.self
        )
    }

    func fetchRides(limit: Int = 20, offset: Int = 0) async throws -> [Ride] {
        let endpoint = "/rides?limit=\(limit)&offset=\(offset)"
        return try await makeRequest(endpoint: endpoint, responseType: [Ride].self)
    }

    // MARK: - Trail Methods

    func fetchTrails(limit: Int = 100) async throws -> [Trail] {
        let endpoint = "/trails?limit=\(limit)"
        return try await makeRequest(endpoint: endpoint, responseType: [Trail].self)
    }

    func fetchNearbyTrails(latitude: Double, longitude: Double, radius: Double = 10000) async throws -> [Trail] {
        let endpoint = "/trails/nearby?lat=\(latitude)&lng=\(longitude)&radius=\(radius)"
        return try await makeRequest(endpoint: endpoint, responseType: [Trail].self)
    }

    // MARK: - Friends/Followers Methods

    func fetchFollowers(userId: String) async throws -> [User] {
        let endpoint = "/followers?user_id=eq.\(userId)"
        return try await makeRequest(endpoint: endpoint, responseType: [User].self)
    }

    func fetchFollowing(userId: String) async throws -> [User] {
        let endpoint = "/following?user_id=eq.\(userId)"
        return try await makeRequest(endpoint: endpoint, responseType: [User].self)
    }

    func followUser(userId: String) async throws {
        let endpoint = "/followers"
        let body = ["user_id": userId]
        let data = try JSONSerialization.data(withJSONObject: body)
        let _: EmptyResponse = try await makeRequest(endpoint: endpoint, method: .POST, body: data, responseType: EmptyResponse.self)
    }

    func unfollowUser(userId: String) async throws {
        let endpoint = "/followers?user_id=eq.\(userId)"
        let _: EmptyResponse = try await makeRequest(endpoint: endpoint, method: .DELETE, responseType: EmptyResponse.self)
    }

    // MARK: - Leaderboard Methods

    func fetchLeaderboard(timeframe: LeaderboardTimeframe = .allTime, limit: Int = 50) async throws -> [LeaderboardEntry] {
        let endpoint = "/leaderboard?timeframe=\(timeframe.rawValue)&limit=\(limit)"
        return try await makeRequest(endpoint: endpoint, responseType: [LeaderboardEntry].self)
    }

    // MARK: - Image Upload

    func uploadImage(_ imageData: Data, fileName: String) async throws -> String {
        // This would typically use Supabase Storage API
        // For now, return a placeholder URL
        return "https://placeholder-image-url.com/\(fileName)"
    }
}

// MARK: - Supporting Types

enum HTTPMethod: String {
    case GET = "GET"
    case POST = "POST"
    case PUT = "PUT"
    case PATCH = "PATCH"
    case DELETE = "DELETE"
}

enum APIError: Error, LocalizedError {
    case invalidURL
    case invalidResponse
    case unauthorized
    case notFound
    case serverError
    case networkError(Error)
    case unknownError(Int)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL"
        case .invalidResponse:
            return "Invalid response"
        case .unauthorized:
            return "Unauthorized access"
        case .notFound:
            return "Resource not found"
        case .serverError:
            return "Server error"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .unknownError(let code):
            return "Unknown error with status code: \(code)"
        }
    }
}

struct EmptyResponse: Codable {}

struct LoginResponse: Codable {
    let msg: String
    let user: User
    let access_token: String
    let refresh_token: String?
}


enum LeaderboardTimeframe: String, CaseIterable {
    case week = "week"
    case month = "month"
    case year = "year"
    case allTime = "all_time"

    var displayName: String {
        switch self {
        case .week: return "This Week"
        case .month: return "This Month"
        case .year: return "This Year"
        case .allTime: return "All Time"
        }
    }
}

struct LeaderboardEntry: Codable, Identifiable {
    let id: String
    let user: User
    let totalDistance: Double
    let totalRides: Int
    let rank: Int

    enum CodingKeys: String, CodingKey {
        case id
        case user
        case totalDistance = "total_distance"
        case totalRides = "total_rides"
        case rank
    }
}
