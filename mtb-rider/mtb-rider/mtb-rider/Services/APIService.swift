import Foundation
import Combine

#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif
protocol Uploadable {}

class APIService: ObservableObject {
    static let shared = APIService()

    private let baseURL = "https://mtb-rider-server-165012395286.europe-north1.run.app"
    @Published var accessToken: String?
    @Published var refreshToken: String?

    private let session = URLSession.shared
    private var cancellables = Set<AnyCancellable>()
    private let keychainManager = KeychainManager.shared

    private init() {
        // Token management now handled by Supabase
    }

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

        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        // Add authorization header if required and token exists
        if requiresAuth {
            // Get access token from Supabase (auto-refreshed)
            guard let token = await SupabaseManager.shared.getAccessToken() else {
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
                    if let newRefreshToken = httpResponse.value(forHTTPHeaderField: "X-New-Refresh-Token") {
                        self.refreshToken = newRefreshToken
                    }
                    self.saveTokensToKeychain()
                }
                print("✅ Access token updated from response headers")
            }

            switch httpResponse.statusCode {
            case 200...299:
                let decoder = JSONDecoder()
                decoder.dateDecodingStrategy = .iso8601
                return try decoder.decode(responseType, from: data)
            case 300:
                throw APIError.askUserToMakeNewTrail
            case 401:
                // Clear token on 401 - user needs to re-authenticate
                await MainActor.run {
                    self.accessToken = nil
                    self.refreshToken = nil
                    self.keychainManager.clearAllTokens()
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
        
        print("🌐 Making multipart request to \(url.absoluteString)")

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
            let mimeType = mimeTypeForFileExtension(fileURL.pathExtension)

            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append("Content-Disposition: form-data; name=\"files\"; filename=\"\(filename)\"\r\n".data(using: .utf8)!)
            body.append("Content-Type: \(mimeType)\r\n\r\n".data(using: .utf8)!)
            body.append(data)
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
            
            // Check for new tokens in response headers
            if let newAccessToken = httpResponse.value(forHTTPHeaderField: "X-New-Access-Token") {
                await MainActor.run {
                    self.accessToken = newAccessToken
                    if let newRefreshToken = httpResponse.value(forHTTPHeaderField: "X-New-Refresh-Token") {
                        self.refreshToken = newRefreshToken
                    }
                    self.saveTokensToKeychain()
                }
                print("✅ Access token updated from response headers")
            }

            switch httpResponse.statusCode {
            case 200...299:
                let decoder = JSONDecoder()
                decoder.dateDecodingStrategy = .iso8601


                return try decoder.decode(responseType, from: data)
            case 300:
                throw APIError.askUserToMakeNewTrail
            case 401:
                await MainActor.run {
                    self.accessToken = nil
                }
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

        // Set Supabase session for automatic token refresh
        try await SupabaseManager.shared.setSession(
            accessToken: response.access_token,
            refreshToken: response.refresh_token ?? ""
        )

        //get the current user the moment we log in and store it in cache
        let user :User = try await getCurrentUser()
        Cache.shared.currentUser = user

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

        // Set Supabase session
        try await SupabaseManager.shared.setSession(
            accessToken: response.access_token,
            refreshToken: response.refresh_token ?? ""
        )

        //get the currentUser as soon as we have registered
        let user = try await getCurrentUser()
        Cache.shared.currentUser = user

        return response
    }

    func appleSignin(identity_token :String, email :String? = nil) async throws -> AppleLoginResponse {
        let endpoint = "/auth/apple"
        var body: [String: Any] = ["identityToken": identity_token]
        if let email = email {
            body["email"] = email
        }
        let data = try JSONSerialization.data(withJSONObject: body)
        let response :AppleLoginResponse = try await makeRequest(
            endpoint: endpoint,
            method: .POST,
            body: data,
            responseType: AppleLoginResponse.self,
            requiresAuth: false
        )
        
        // Set Supabase session
        try await SupabaseManager.shared.setSession(
            accessToken: response.access_token,
            refreshToken: response.refresh_token ?? ""
        )

        // Only cache user if NOT a new user
        // New users have incomplete profiles until they finish signup
        if response.is_new_user == false {
            let user = try await getCurrentUser()
            Cache.shared.currentUser = user
        }

        return response
    }


    func logout() {
        Task {
            try? await SupabaseManager.shared.signOut()
        }
        // Clear cached user
        Cache.shared.currentUser = nil
        print("✅ User logged out, Supabase session cleared")
    }

    // MARK: - Token Persistence Methods

    private func restoreTokensFromKeychain() {
        accessToken = keychainManager.getAccessToken()
        refreshToken = keychainManager.getRefreshToken()

        if accessToken != nil {
            print("✅ Restored access token from Keychain")
        }
        if refreshToken != nil {
            print("✅ Restored refresh token from Keychain")
        }
    }

    private func saveTokensToKeychain() {
        if let accessToken = accessToken {
            keychainManager.saveAccessToken(accessToken)
        }
        if let refreshToken = refreshToken {
            keychainManager.saveRefreshToken(refreshToken)
        }
    }

    func refreshAccessToken() async throws -> LoginResponse {
        guard let refreshToken = refreshToken else {
            throw APIError.unauthorized
        }

        // Make a custom request for refresh since it requires special header handling
        guard let url = URL(string: "\(baseURL)/auth/refresh") else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(refreshToken, forHTTPHeaderField: "X-Refresh-Token")

        do {
            let (data, response) = try await session.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw APIError.invalidResponse
            }

            switch httpResponse.statusCode {
            case 200...299:
                let decoder = JSONDecoder()
                decoder.dateDecodingStrategy = .iso8601
                let refreshResponse = try decoder.decode(LoginResponse.self, from: data)

                // Store the new tokens
                await MainActor.run {
                    self.accessToken = refreshResponse.access_token
                    if let newRefreshToken = refreshResponse.refresh_token {
                        self.refreshToken = newRefreshToken
                    }
                    self.saveTokensToKeychain()
                }

                return refreshResponse
            case 401:
                // Clear tokens on refresh failure
                await MainActor.run {
                    self.accessToken = nil
                    self.refreshToken = nil
                    self.keychainManager.clearAllTokens()
                }
                throw APIError.unauthorized
            default:
                throw APIError.unknownError(httpResponse.statusCode)
            }
        } catch let error as APIError {
            throw error
        } catch {
            throw APIError.networkError(error)
        }
    }

    func getCurrentUser() async throws -> User {
        let cachedUser = Cache.shared.currentUser

        if (cachedUser != nil) {
            return cachedUser!
        }

        let endpoint = "/user/me"
        let user = try await makeRequest(endpoint: endpoint, responseType: User.self)

        // Store in cache
        await MainActor.run {
            Cache.shared.currentUser = user
        }

        return user
    }

    // MARK: - Feed Methods

    struct FeedResponse: Codable {
        let myLatestPost: Post
        let posts: [Post]
    }
    
    func fetchFeed() async throws -> FeedResponse {

        let cachedMyLatestPost = Cache.shared.myLatestPost
        let cachedPosts = Cache.shared.feedPosts

        if (cachedMyLatestPost != nil && cachedPosts != nil) {
            return FeedResponse(myLatestPost: cachedMyLatestPost!, posts: cachedPosts!)
        }

        let endpoint = "/feed/my-feed"
        let res = try await makeRequest(endpoint: endpoint, responseType: FeedResponse.self)

        // Store in cache
        await MainActor.run {
            Cache.shared.myLatestPost = res.myLatestPost
            Cache.shared.feedPosts = res.posts
        }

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
    
    func getMyRides() async throws -> [Post] {

        let cachedMyRides = Cache.shared.allMyPosts

        if (cachedMyRides != nil) {
            return cachedMyRides!
        }

        let endpoint = "/feed/my-posts"
        let rides :[Post] = try await makeRequest(endpoint: endpoint, responseType: [Post].self)

        // Store in cache
        await MainActor.run {
            Cache.shared.allMyPosts = rides
        }

        return rides
    }

    // MARK: - User Methods

    func fetchUser(id: String) async throws -> User {
        let endpoint = "/user/\(id)"
        return try await makeRequest(endpoint: endpoint, responseType: User.self)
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
    
    func fetchNearbyRides(latitude: Double, longitude: Double, radius: Double = 10000) async throws -> [NearbyRidesResponse] {

        // Check if cached response exists and matches the requested location
        if let cachedResponse = Cache.shared.nearbyRidesResponse {
            let isSameLocation = abs(cachedResponse.searchCenter.lat - latitude) < 0.001 &&
                                 abs(cachedResponse.searchCenter.lng - longitude) < 0.001
            let isSameRadius = abs(cachedResponse.searchRadiusMeters - radius) < 1.0

            if isSameLocation && isSameRadius {
                return cachedResponse.rides
            }
        }

        let endpoint = "/ride/nearby?lat=\(latitude)&lng=\(longitude)&radius=\(radius)"
        let response = try await makeRequest(endpoint: endpoint, responseType: NearbyRidesAPIResponse.self)

        // Store in cache
        await MainActor.run {
            Cache.shared.nearbyRidesResponse = response
        }

        return response.rides
    }
    
    // MARK: - Leaderboard Methods
    func getLeaderBoardFor(trailId: String, limit: Int = 30) async throws -> Leaderboard {

        // Filter cached leaderboards by trailId
        let cachedLeaderboard = Cache.shared.leaderboards?.first(where: { $0.trail.id.uuidString == trailId })

        if let cachedLeaderboard = cachedLeaderboard {
            print("cached leaderboard")
            return cachedLeaderboard
        }

        let endpoint = "/leaderboard?trail_id=\(trailId)&limit=\(limit)"
        let leaderboard: Leaderboard = try await makeRequest(endpoint: endpoint, responseType: Leaderboard.self)

        // Store in cache
        await MainActor.run {
            if Cache.shared.leaderboards == nil {
                print("cahce was nil")
                Cache.shared.leaderboards = [leaderboard]
            } else {
                // Remove existing entry for this trail if any, then add new one
                print("appending new leaderboard")
                Cache.shared.leaderboards?.removeAll(where: { $0.trail.id.uuidString == trailId })
                Cache.shared.leaderboards?.append(leaderboard)
            }
        }

        return leaderboard
    }



    // MARK: - Trail Methods

    func fetchNearbyTrails(latitude: Double, longitude: Double, radius: Double = 10000) async throws -> NearbyTrailsResponse {

        // Check if cached response exists and matches the requested location
        if let cachedResponse = Cache.shared.nearbyTrails {
            let isSameLocation = abs(cachedResponse.searchCenter.lat - latitude) < 0.001 &&
                                 abs(cachedResponse.searchCenter.lng - longitude) < 0.001
            let isSameRadius = abs(cachedResponse.searchRadiusMeters - radius) < 1.0

            if isSameLocation && isSameRadius {
                return cachedResponse
            }
        }

        let endpoint = "/trails/nearby?lat=\(latitude)&lng=\(longitude)&radius=\(radius)"
        let response: NearbyTrailsResponse = try await makeRequest(endpoint: endpoint, responseType: NearbyTrailsResponse.self)

        // Store in cache
        await MainActor.run {
            Cache.shared.nearbyTrails = response
        }

        return response
    }
    
    func fetchTrailsIHaveRidden(limit: Int = 100) async throws -> [LeaderboardTrail] {
        let cachedNearbyTrailsIHaveRidden = Cache.shared.nearbyTrailsIHaveRidden

        if (cachedNearbyTrailsIHaveRidden != nil) {
            return cachedNearbyTrailsIHaveRidden!
        }

        let endpoint = "/trails/ridden-by-me?limit=\(limit)"
        let response = try await makeRequest(endpoint: endpoint, responseType: [LeaderboardTrail].self)

        // Store in cache
        await MainActor.run {
            Cache.shared.nearbyTrailsIHaveRidden = response
        }

        return response
    }
    
    
    func fetchAllTrailsNames() async throws -> [LeaderboardTrail] {
        let cached = Cache.shared.allTrailNames

        if (cached != nil) {
            print("✅ Using cached trail names")
            return cached!
        }

        let endpoint = "/trails/get-all-trail-names"
        let response = try await makeRequest(endpoint: endpoint, responseType: [LeaderboardTrail].self)

        // Store in cache
        await MainActor.run {
            print("💾 Storing trail names in cache")
            Cache.shared.allTrailNames = response
        }

        return response
    }
    
    func fetchTrailLeaderboardInfo(trailId: String, limit: Int = 100) async throws -> LeaderboardTrailInfo {

        let cached = Cache.shared.trailLeaderBoardInfo?.first(where: { $0.trail.id.uuidString == trailId })
        if (cached != nil) {
            return cached!
        }

        let endpoint = "/leaderboard/leaderboard-view-for?trail_id=\(trailId)&limit=\(limit)"
        let response = try await makeRequest(endpoint: endpoint, responseType: LeaderboardTrailInfo.self)

        // Store in cache
        await MainActor.run {
            if Cache.shared.trailLeaderBoardInfo == nil {
                Cache.shared.trailLeaderBoardInfo = [response]
            } else {
                // Remove existing entry for this trail if any, then add new one
                Cache.shared.trailLeaderBoardInfo?.removeAll(where: { $0.trail.id.uuidString == trailId })
                Cache.shared.trailLeaderBoardInfo?.append(response)
            }
        }

        return response
    }

    // MARK: - Friends/Followers Methods

    func fetchFollowers(userId: String) async throws -> [User] {
        let endpoint = "follow/followers?user_id=eq.\(userId)"
        return try await makeRequest(endpoint: endpoint, responseType: [User].self)
    }

    func fetchFollowing(userId: String) async throws -> [User] {
        let endpoint = "follow/following?user_id=eq.\(userId)"
        return try await makeRequest(endpoint: endpoint, responseType: [User].self)
    }

    func followUser(userId: String) async throws {
        let endpoint = "follow/followers"
        let body = ["user_id": userId]
        let data = try JSONSerialization.data(withJSONObject: body)
        let _: EmptyResponse = try await makeRequest(endpoint: endpoint, method: .POST, body: data, responseType: EmptyResponse.self)
    }

    func unfollowUser(userId: String) async throws {
        let endpoint = "/followers?user_id=eq.\(userId)"
        let _: EmptyResponse = try await makeRequest(endpoint: endpoint, method: .DELETE, responseType: EmptyResponse.self)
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

struct AppleLoginResponse: Codable {
    let msg: String
    let user: User
    let access_token: String
    let refresh_token: String?
    let is_new_user: Bool?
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
