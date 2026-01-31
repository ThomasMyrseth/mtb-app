import Foundation
import Combine

#if canImport(UIKit)
import UIKit
internal import Auth
import Supabase
internal import _LocationEssentials
#else
import AppKit
#endif
protocol Uploadable {}

class APIService: ObservableObject {
    static let shared = APIService()
    private let locationManager :NewLocationManager = NewLocationManager.shared
    
    // mtb-rider-server-165012395286.europe-north1.run.app
    private let baseURL = "http://192.168.100.53:8080"

    private let session = URLSession.shared
    private var cancellables = Set<AnyCancellable>()

    private init() {
        // Token management now handled by Supabase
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

        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        // Add authorization header if required and token exists
        if requiresAuth {
            guard
                let session = try? await SupabaseManager.shared.client.auth.session
            else {
                throw APIError.unauthorized
            }

            request.setValue(
                "Bearer \(session.accessToken)",
                forHTTPHeaderField: "Authorization"
            )
        }

        if let body = body {
            request.httpBody = body
        }

        do {
            let (data, response) = try await session.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw APIError.invalidResponse
            }

            switch httpResponse.statusCode {
            case 200...299:
                let decoder = JSONDecoder()
                decoder.dateDecodingStrategy = .iso8601
                return try decoder.decode(responseType, from: data)
            case 300:
                throw APIError.askUserToMakeNewTrail
            case 401:
                try? await SupabaseManager.shared.client.auth.signOut()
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
        
        print("🌐 Making multipart request to \(url.absoluteString)")

        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue

        if requiresAuth {
            guard
                let session = try? await SupabaseManager.shared.client.auth.session
            else {
                throw APIError.unauthorized
            }

            request.setValue(
                "Bearer \(session.accessToken)",
                forHTTPHeaderField: "Authorization"
            )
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

        // Add files and compress them
        for fileURL in files {
            let filename = fileURL.lastPathComponent
            let ext = fileURL.pathExtension.lowercased()
            let mimeType = mimeTypeForFileExtension(ext)

            var fileData: Data

            if ["jpg", "jpeg", "png", "heic"].contains(ext),
               let image = UIImage(contentsOfFile: fileURL.path),
               let compressed = compressImage(image) {

                fileData = compressed

            } else {
                // Non-image or fallback
                fileData = try Data(contentsOf: fileURL)
            }

            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append(
                "Content-Disposition: form-data; name=\"files\"; filename=\"\(filename)\"\r\n"
                .data(using: .utf8)!
            )
            body.append(
                "Content-Type: \(mimeType)\r\n\r\n"
                .data(using: .utf8)!
            )
            body.append(fileData)
            body.append("\r\n".data(using: .utf8)!)
        }

        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        request.httpBody = body

        print("📦 Multipart body size: \(body.count) bytes")

        do {
            let (data, response) = try await session.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw APIError.invalidResponse
            }

            print("📡 Response status: \(httpResponse.statusCode)")

            switch httpResponse.statusCode {
            case 200...299:
                let decoder = JSONDecoder()
                decoder.dateDecodingStrategy = .iso8601


                return try decoder.decode(responseType, from: data)
            case 300:
                throw APIError.askUserToMakeNewTrail
            case 401:
                try? await SupabaseManager.shared.client.auth.signOut()
                throw APIError.unauthorized
            case 404:
                throw APIError.notFound
            case 500...599:
                throw APIError.serverError
            default:
                if let responseString = String(data: data, encoding: .utf8) {
                    print("❌ Error response: \(responseString)")
                }
                throw APIError.unknownError(httpResponse.statusCode)
            }
        } catch let error as APIError {
            throw error
        } catch {
            print("❌ Network error: \(error)")
            throw APIError.networkError(error)
        }
    }
    
    
    // MARK: image downscaling
    func compressImage(
        _ image: UIImage,
        maxDimension: CGFloat = 1080,
        quality: CGFloat = 0.75
    ) -> Data? {

        let size = image.size
        let ratio = min(
            maxDimension / size.width,
            maxDimension / size.height,
            1
        )

        let newSize = CGSize(
            width: size.width * ratio,
            height: size.height * ratio
        )

        let renderer = UIGraphicsImageRenderer(size: newSize)
        let resized = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }

        return resized.jpegData(compressionQuality: quality)
    }
    
    
    // MARK: auth misc
    
   

    func logout() {
        Task {
            try? await SupabaseManager.shared.signOut()
            // Clear cached user
            await Cache.shared.setCurrentUser(nil)
            print("✅ User logged out, Supabase session cleared")
        }
    }


    func getCurrentUser(policy: CachePolicy = .cached) async throws -> User {

        if policy == .cached,
           let cachedUser = await Cache.shared.getCurrentUser() {
            return cachedUser
        }

        let user = try await makeRequest(
            endpoint: "/user/me",
            responseType: User.self
        )

        await Cache.shared.setCurrentUser(user)
        return user
    }
    
    
    // MARK: - Feed Methods

    struct FeedResponse: Codable {
        let myLatestPost: Post
        let posts: [Post]
    }
    
    func fetchFeed(type: FeedType = .global, policy: CachePolicy = .cached) async throws -> FeedResponse {

        if policy == .cached, let cachedFeed = await Cache.shared.getFeed(type: type) {
            return FeedResponse(myLatestPost: cachedFeed.0, posts: cachedFeed.1)
        }

        let endpoint = type.endpoint
        let res = try await makeRequest(endpoint: endpoint, responseType: FeedResponse.self)

        // Store in cache with type
        await Cache.shared.setFeed(type: type, myLatestPost: res.myLatestPost, posts: res.posts)

        return res
    }

    func likePost(postId: String) async throws {
        let endpoint = "/likes/"
        let body = ["post_id": postId]
        let data = try JSONSerialization.data(withJSONObject: body)
        let _: EmptyResponse = try await makeRequest(endpoint: endpoint, method: .POST, body: data, responseType: EmptyResponse.self)
    }

    func unlikePost(postId: String) async throws {
        let endpoint = "/likes/"
        let body = ["ride_id": postId]
        let data = try JSONSerialization.data(withJSONObject: body)
        let _: EmptyResponse = try await makeRequest(endpoint: endpoint, method: .DELETE, body: data, responseType: EmptyResponse.self)
    }
    
    func addComment(postId :String, comment :String, userName :String) async throws {
        let endpoint = "/comments/"
        let body = ["ride_id": postId, "comment": comment, "user_name": userName]
        let data = try JSONSerialization.data(withJSONObject: body, options: [])
        let _: EmptyResponse = try await makeRequest(endpoint: endpoint, method: .POST, body: data, responseType: EmptyResponse.self)
    }
    
    func deleteComment(commentId :String) async throws {
        let endpoint = "/comments/comment_id=\(commentId)"
        let _: EmptyResponse = try await makeRequest(endpoint: endpoint, method: .DELETE, responseType: EmptyResponse.self)
    }
    
    func getComments(rideId :String) async throws -> [Comment] {
        let endpoint = "/comments/ride_id=\(rideId)"
        let comments :[Comment] = try await makeRequest(endpoint: endpoint, responseType: [Comment].self)
        return comments
    }
    
    func getMyRides(policy: CachePolicy = .cached) async throws -> [Post] {

        if policy == .cached, let cachedMyRides = await Cache.shared.getAllMyPosts() {
            return cachedMyRides
        }

        let endpoint = "/feed/my-posts"
        let rides :[Post] = try await makeRequest(endpoint: endpoint, responseType: [Post].self)

        // Store in cache
        await Cache.shared.setAllMyPosts(rides)

        return rides
    }

    // MARK: - User Methods

    func fetchUser(id: String) async throws -> User? {
        //lowercase ID
        let id = id.lowercased()
        
        let endpoint = "/user/\(id)"

        do {
            let user = try await makeRequest(
                endpoint: endpoint,
                responseType: User.self
            )
            return user
        } catch APIError.notFound {
            // user does not exist
            return nil
        }
    }
    
    func updateProfile(firstname: String, lastname :String, bio: String, nationality: String, location: String, imageURI :URL?) async throws {
        let endpoint = "/user/"
        let form: [String: String] = [
            "firstname": firstname,
            "lastname": lastname,
            "bio": bio,
            "nationality": nationality,
            "location": location
        ]
        let files = imageURI != nil ? [imageURI!] : []
        let _: EmptyResponse = try await makeMultipartRequest(endpoint: endpoint, method: .PUT, formFields: form, files: files, responseType: EmptyResponse.self)
        
    }
    
    
    func searchUsers(query :String) async throws -> [UserSearchResult] {
        let endpoint = "/user/search/\(query)"
        
        let response = try await makeRequest(endpoint: endpoint, responseType: [UserSearchResult].self)
        
        return response
    }


    // MARK: - Ride Methods

    struct RideUpload: Codable {
        let title :String
        let description :String
        let isPublic :Bool
        let ride: Ride
        let rideData: [RideData]
        let newTrail: Trail? // optional, if you need it
    }

    enum UploadRideResult {
        case success(Post)
        case noTrailsDetected
    }

    func uploadRide(title: String, description: String, isPublic: Bool, imageUris: [String], ride: Ride, rideData: [RideData], newTrail: Trail? = nil, totalDistance : Double, topSpeed :Double, dontAskToUploadNewTrail :Bool = false) async throws -> UploadRideResult {
        let endpoint = "/ride/sync"

        // Create the payload structure that matches what the server expects
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601

        //add descriptive data to Ride directly
        var ride = ride
        ride.title = title
        ride.description = description
        ride.isPublic = isPublic
        ride.totalDistance = totalDistance
        ride.topSpeed = topSpeed
        // Encode ride as JSON string
        let rideJsonData = try encoder.encode(ride)
        var formFields: [String: String] = [:]
        formFields["ride"] = String(data: rideJsonData, encoding: .utf8) ?? ""

        // Encode rideData as JSON string
        let rideDataJsonData = try encoder.encode(rideData)
        formFields["rideData"] = String(data: rideDataJsonData, encoding: .utf8) ?? ""
        
        formFields["dontAskToUploadNewTrail"] = dontAskToUploadNewTrail ? "true" : "false"


        // Convert image URIs to temporary files with JPEG data
        var imageFileURLs: [URL] = []

        for imageUri in imageUris {
            if let imageData = try await convertImageToJPEG(from: imageUri) {
                // Create a temporary file for this image
                let tempURL = FileManager.default.temporaryDirectory
                    .appendingPathComponent(UUID().uuidString)
                    .appendingPathExtension("jpg")

                try imageData.write(to: tempURL)
                imageFileURLs.append(tempURL)
            }
        }

        // Ensure file cleanup happens in all cases
        defer {
            for fileURL in imageFileURLs {
                try? FileManager.default.removeItem(at: fileURL)
            }
        }

        do {
            let result = try await makeMultipartRequest(
                endpoint: endpoint,
                method: .POST,
                formFields: formFields,
                files: imageFileURLs,
                responseType: Post.self
            )

            return .success(result)

        } catch APIError.askUserToMakeNewTrail {
            print("⚠️ No trails detected for this ride")
            return .noTrailsDetected
        }
    }

    func uploadRideWithNewTrail(title: String, description: String, isPublic: Bool, imageUris: [String], ride: Ride, rideData: [RideData], newTrail: Trail, totalDistance: Double, topSpeed: Double) async throws -> Post {
        let endpoint = "/trails/"

        // Create the payload structure
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601

        // Add descriptive data to Ride
        var ride = ride
        ride.title = title
        ride.description = description
        ride.isPublic = isPublic
        ride.totalDistance = totalDistance
        ride.topSpeed = topSpeed

        // Encode ride as JSON string
        let rideJsonData = try encoder.encode(ride)
        var formFields: [String: String] = [:]
        formFields["ride"] = String(data: rideJsonData, encoding: .utf8) ?? ""

        // Encode rideData as JSON string
        let rideDataJsonData = try encoder.encode(rideData)
        formFields["rideData"] = String(data: rideDataJsonData, encoding: .utf8) ?? ""

        // Encode newTrail as JSON string
        let trailJsonData = try encoder.encode(newTrail)
        formFields["trail"] = String(data: trailJsonData, encoding: .utf8) ?? ""

        print("📤 Uploading ride with new trail: \(newTrail.name)")

        // Convert image URIs to temporary files with JPEG data
        var imageFileURLs: [URL] = []

        for imageUri in imageUris {
            if let imageData = try await convertImageToJPEG(from: imageUri) {
                let tempURL = FileManager.default.temporaryDirectory
                    .appendingPathComponent(UUID().uuidString)
                    .appendingPathExtension("jpg")

                try imageData.write(to: tempURL)
                imageFileURLs.append(tempURL)
            }
        }

        // Ensure file cleanup happens in all cases
        defer {
            for fileURL in imageFileURLs {
                try? FileManager.default.removeItem(at: fileURL)
            }
        }

        print("📷 Uploading \(imageFileURLs.count) image files with new trail")

        let result = try await makeMultipartRequest(
            endpoint: endpoint,
            method: .POST,
            formFields: formFields,
            files: imageFileURLs,
            responseType: Post.self
        )

        print("✅ Successfully uploaded ride with new trail")
        return result
    }
    
    func fetchNearbyRides(latitude: Double, longitude: Double, radius: Double = 10000, policy: CachePolicy = .cached) async throws -> [NearbyRidesResponse] {

        // Check if cached response exists and matches the requested location
        if policy == .cached, let cachedRides = await Cache.shared.getNearbyRides(latitude: latitude, longitude: longitude, radius: radius) {
            return cachedRides
        }

        let endpoint = "/ride/nearby?lat=\(latitude)&lng=\(longitude)&radius=\(radius)"
        let response = try await makeRequest(endpoint: endpoint, responseType: NearbyRidesAPIResponse.self)

        // Store in cache
        await Cache.shared.setNearbyRides(response)

        return response.rides
    }

    func fetchHeatmapData(latitude: Double, longitude: Double, radius: Double = 10000, limit: Int = 50) async throws -> HeatmapResponse {
        let endpoint = "/ride/heatmap?lat=\(latitude)&lng=\(longitude)&distance=\(Int(radius))&limit=\(limit)"
        return try await makeRequest(endpoint: endpoint, responseType: HeatmapResponse.self)
    }
    
    // MARK: - Leaderboard Methods
    func getLeaderBoardFor(trailId: String, limit: Int = 30, policy: CachePolicy = .cached) async throws -> Leaderboard {

        // Filter cached leaderboards by trailId
        if policy == .cached, let cachedLeaderboard = await Cache.shared.getLeaderboard(forTrailId: trailId) {
            print("cached leaderboard")
            return cachedLeaderboard
        }

        let endpoint = "/leaderboard?trail_id=\(trailId)&limit=\(limit)"
        let leaderboard: Leaderboard = try await makeRequest(endpoint: endpoint, responseType: Leaderboard.self)

        // Store in cache
        await Cache.shared.addOrUpdateLeaderboard(leaderboard)

        return leaderboard
    }



    // MARK: - Trail Methods

    func fetchNearbyTrails(latitude: Double, longitude: Double, radius: Double = 10000, policy: CachePolicy = .cached) async throws -> NearbyTrailsResponse {

        // Check if cached response exists and matches the requested location
        if policy == .cached, let cachedResponse = await Cache.shared.getNearbyTrails(latitude: latitude, longitude: longitude, radius: radius) {
            return cachedResponse
        }

        let endpoint = "/trails/nearby?lat=\(latitude)&lng=\(longitude)&radius=\(radius)"
        let response: NearbyTrailsResponse = try await makeRequest(endpoint: endpoint, responseType: NearbyTrailsResponse.self)

        // Store in cache
        await Cache.shared.setNearbyTrails(response)

        return response
    }
    
    func fetchTrailsIHaveRidden(limit: Int = 100, policy: CachePolicy = .cached) async throws -> [LeaderboardTrail] {
        if policy == .cached, let cached = await Cache.shared.getNearbyTrailsIHaveRidden() {
            return cached
        }

        let endpoint = "/trails/ridden-by-me?limit=\(limit)"
        let response = try await makeRequest(endpoint: endpoint, responseType: [LeaderboardTrail].self)

        // Store in cache
        await Cache.shared.setNearbyTrailsIHaveRidden(response)

        return response
    }
    
    
    func fetchAllTrailsNames(policy: CachePolicy = .cached) async throws -> [LeaderboardTrail] {
        if policy == .cached, let cached = await Cache.shared.getAllTrailNames() {
            print("✅ Using cached trail names")
            return cached
        }

        let endpoint = "/trails/get-all-trail-names"
        let response = try await makeRequest(endpoint: endpoint, responseType: [LeaderboardTrail].self)

        // Store in cache
        print("💾 Storing trail names in cache")
        await Cache.shared.setAllTrailNames(response)

        return response
    }
    
    func fetchNearbyTrailsNames(policy: CachePolicy = .cached) async throws -> [LeaderboardTrail] {
        if policy == .cached, let cached = await Cache.shared.getNearbyTrailNames() {
            print("✅ Using cached trail names")
            return cached
        }

        let endpoint = "/trails/get-nearby-trail-names?long=\(locationManager.currentLocation?.coordinate.longitude ?? 0)&lat=\(locationManager.currentLocation?.coordinate.latitude ?? 0)"
        let response = try await makeRequest(endpoint: endpoint, responseType: [LeaderboardTrail].self)

        // Store in cache
        print("💾 Storing trail names in cache")
        await Cache.shared.setAllTrailNames(response)

        return response
    }

    /// Fetch the nearest trail to a point (for tap selection on map tiles)
    /// - Parameters:
    ///   - lat: Latitude of the tap point
    ///   - lng: Longitude of the tap point
    ///   - tolerance: Search radius in meters (default 50m)
    /// - Returns: Trail if found within tolerance, nil otherwise
    func fetchTrailAtPoint(lat: Double, lng: Double, tolerance: Double = 50.0) async throws -> Trail? {
        let endpoint = "/trails/at-point?lat=\(lat)&lng=\(lng)&tolerance=\(tolerance)"

        do {
            let response = try await makeRequest(
                endpoint: endpoint,
                responseType: TrailAtPointResponse.self
            )
            return response.trail
        } catch APIError.notFound {
            // No trail found within tolerance - this is expected
            return nil
        }
    }
    
    func fetchTrailLeaderboardInfo(trailId: String, limit: Int = 100, policy: CachePolicy = .cached) async throws -> LeaderboardTrailInfo {

        if policy == .cached, let cached = await Cache.shared.getTrailLeaderboardInfo(forTrailId: trailId) {
            return cached
        }

        let endpoint = "/leaderboard/leaderboard-view-for?trail_id=\(trailId)&limit=\(limit)"
        let response = try await makeRequest(endpoint: endpoint, responseType: LeaderboardTrailInfo.self)

        // Store in cache
        await Cache.shared.addOrUpdateTrailLeaderboardInfo(response)

        return response
    }

    // MARK: - Friends/Followers Methods

    func fetchFollowers(userId: String) async throws -> [User] {
        let endpoint = "/follow/followers/\(userId)"
        return try await makeRequest(endpoint: endpoint, responseType: [User].self)
    }

    func fetchFollowing(userId: String) async throws -> [User] {
        let endpoint = "/follow/following/\(userId)"
        return try await makeRequest(endpoint: endpoint, responseType: [User].self)
    }

    func followUser(userId: String) async throws {
        let endpoint = "/follow/follow"
        let body = ["user_id": userId]
        let data = try JSONSerialization.data(withJSONObject: body)
        let _: EmptyResponse = try await makeRequest(endpoint: endpoint, method: .POST, body: data, responseType: EmptyResponse.self)
    }

    func unfollowUser(userId: String) async throws {
        let endpoint = "/follow/unfollow"
        let body = ["user_id": userId]
        let data = try JSONSerialization.data(withJSONObject: body)
        let _: EmptyResponse = try await makeRequest(endpoint: endpoint, method: .DELETE, body: data, responseType: EmptyResponse.self)
    }

    func fetchUserRides(userId: String) async throws -> [Post] {
        let endpoint = "/user/\(userId)/rides"
        return try await makeRequest(endpoint: endpoint, responseType: [Post].self)
    }

    func checkIfFollowing(userId: String) async throws -> Bool {
        let following = try await fetchFollowing(userId: "me")
        return following.contains(where: { $0.id.uuidString == userId })
    }

    // MARK: - Image Upload

    func uploadImage(_ imageData: Data, fileName: String) async throws -> String {
        // This would typically use Supabase Storage API
        // For now, return a placeholder URL
        return "https://placeholder-image-url.com/\(fileName)"
    }
    
    // MARK: - Helper Methods
    
    private func convertImageToJPEG(from imageUri: String) async throws -> Data? {
        // Convert string URI to URL
        let url: URL
        if imageUri.hasPrefix("file://") {
            guard let fileURL = URL(string: imageUri) else { return nil }
            url = fileURL
        } else {
            url = URL(fileURLWithPath: imageUri)
        }
        
        // Check if file exists
        guard FileManager.default.fileExists(atPath: url.path) else {
            print("Image file not found at path: \(url.path)")
            return nil
        }
        
        // Load image data
        let imageData = try Data(contentsOf: url)
        
        // Create UIImage from data
        #if canImport(UIKit)
        guard let image = UIImage(data: imageData) else {
            print("Could not create UIImage from data")
            return nil
        }
        
        // Convert to JPEG with 0.8 compression quality
        guard let jpegData = image.jpegData(compressionQuality: 0.8) else {
            print("Could not convert image to JPEG")
            return nil
        }
        
        return jpegData
        #else
        // For macOS, use NSImage
        guard let image = NSImage(data: imageData) else {
            print("Could not create NSImage from data")
            return nil
        }
        
        // Convert NSImage to JPEG
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            print("Could not get CGImage from NSImage")
            return nil
        }
        
        let bitmapRep = NSBitmapImageRep(cgImage: cgImage)
        guard let jpegData = bitmapRep.representation(using: .jpeg, properties: [.compressionFactor: 0.8]) else {
            print("Could not convert image to JPEG")
            return nil
        }
        
        return jpegData
        #endif
    }
    
    private func mimeTypeForFileExtension(_ fileExtension: String) -> String {
        switch fileExtension.lowercased() {
        case "jpg", "jpeg":
            return "image/jpeg"
        case "png":
            return "image/png"
        case "gif":
            return "image/gif"
        case "heic":
            return "image/heic"
        case "webp":
            return "image/webp"
        default:
            return "application/octet-stream"
        }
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
    case askUserToMakeNewTrail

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
        case .askUserToMakeNewTrail:
            return "The server did not detect any trails, ask the user to make a new trail"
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
