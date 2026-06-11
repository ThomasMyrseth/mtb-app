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
    private let baseURL = Constants.BASEURL

    private var cancellables = Set<AnyCancellable>()

    private lazy var cachedSession: URLSession = {
        let memoryCapacity = 50 * 1024 * 1024   // 50 MB
        let diskCapacity = 200 * 1024 * 1024    // 200 MB
        let cache = URLCache(
            memoryCapacity: memoryCapacity,
            diskCapacity: diskCapacity,
            directory: FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?.appendingPathComponent("mtb-api-cache")
        )
        let config = URLSessionConfiguration.default
        config.urlCache = cache
        config.requestCachePolicy = .useProtocolCachePolicy
        return URLSession(configuration: config)
    }()

    private init() {
        // Token management now handled by Supabase
    }

    /// Invalidate all cached API responses (feed, profile, trails, etc.)
    func invalidateCache() {
        cachedSession.configuration.urlCache?.removeAllCachedResponses()
        print("API cache invalidated")
    }

    /// Pre-populates the cache with high-value data to improve perceived performance
    func prewarmCache() {
        Task(priority: .background) {
            // Wait a tiny bit to avoid competing with critical startup tasks
            try? await Task.sleep(nanoseconds: 500_000_000) // 0.5s
            
            //let current_location = NewLocationManager.shared.currentLocation
            
            print("🚀 Prewarming API cache...")
            
            // Since AuthService already handles fetching the current user,
            // we focus on high-traffic content like the feed and trail names.
            async let feed = try? fetchFeed(type: .global, policy: .force)
           // async let trailNames = try? fetchAllTrailsNames(location: current_location, policy: .force)
            async let myRides = try? getMyRides(policy: .force)
            //async let trailIHvaRidden = try? fetchTrailsIHaveRidden(policy: .force)
            //async let nearbyTrails = try? fetchNearbyTrailsNames(policy: .force)
            
            _ = await (feed, myRides)
            print("✅ API Cache prewarmed")
        }
    }

    // MARK: - Generic Network Methods

    private func makeRequest<T: Codable>(
        endpoint: String,
        method: HTTPMethod = .GET,
        body: Data? = nil,
        additionalHeaders: [String: String] = [:],
        responseType: T.Type,
        requiresAuth: Bool = true,
        cachePolicy: CachePolicy = .cached
    ) async throws -> T {
        guard let url = URL(string: "\(baseURL)\(endpoint)") else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        for (key, value) in additionalHeaders {
            request.setValue(value, forHTTPHeaderField: key)
        }

        // Map CachePolicy to URLRequest.CachePolicy
        switch cachePolicy {
        case .cached:
            request.cachePolicy = .useProtocolCachePolicy
        case .force:
            request.cachePolicy = .reloadIgnoringLocalCacheData
        }

        // Add authorization header if required and token exists
        if requiresAuth {
            guard
                let authSession = try? await SupabaseManager.shared.client.auth.session
            else {
                throw APIError.unauthorized
            }

            request.setValue(
                "Bearer \(authSession.accessToken)",
                forHTTPHeaderField: "Authorization"
            )
        }

        if let body = body {
            request.httpBody = body
        }

        do {
            let (data, response) = try await cachedSession.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw APIError.invalidResponse
            }

            switch httpResponse.statusCode {
            case 200...299:
                let decoder = JSONDecoder()
                decoder.dateDecodingStrategy = .iso8601
                return try decoder.decode(responseType, from: data)
            case 300:
                if let unmappedResponse = try? JSONDecoder().decode(UnmappedTrailsResponse.self, from: data) {
                    throw APIError.askUserToMakeNewTrail(response: unmappedResponse)
                }
                throw APIError.askUserToMakeNewTrail(response: nil)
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
        files: [String: [URL]],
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
                let authSession = try? await SupabaseManager.shared.client.auth.session
            else {
                throw APIError.unauthorized
            }

            request.setValue(
                "Bearer \(authSession.accessToken)",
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
        for (fieldName, fileURLs) in files {
            for fileURL in fileURLs {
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
                    "Content-Disposition: form-data; name=\"\(fieldName)\"; filename=\"\(filename)\"\r\n"
                    .data(using: .utf8)!
                )
                body.append(
                    "Content-Type: \(mimeType)\r\n\r\n"
                    .data(using: .utf8)!
                )
                body.append(fileData)
                body.append("\r\n".data(using: .utf8)!)
            }
        }

        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        request.httpBody = body

        print("📦 Multipart body size: \(body.count) bytes")

        do {
            let (data, response) = try await cachedSession.data(for: request)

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
                if let unmappedResponse = try? JSONDecoder().decode(UnmappedTrailsResponse.self, from: data) {
                    throw APIError.askUserToMakeNewTrail(response: unmappedResponse)
                }
                throw APIError.askUserToMakeNewTrail(response: nil)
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
            cachedSession.configuration.urlCache?.removeAllCachedResponses()
            print("✅ User logged out, cache cleared")
        }
    }

    func getCurrentUser(policy: CachePolicy = .cached) async throws -> User {
        return try await makeRequest(
            endpoint: "/user/me",
            responseType: User.self,
            cachePolicy: policy
        )
    }
    
    
    // MARK: - Feed Methods

    struct FeedResponse: Codable {
        let myLatestPost: Post?
        let posts: [Post]
    }
    
    func fetchFeed(type: FeedType = .global, policy: CachePolicy = .cached) async throws -> FeedResponse {
        return try await makeRequest(
            endpoint: type.endpoint,
            responseType: FeedResponse.self,
            cachePolicy: policy
        )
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
        do {
            return try await makeRequest(
                endpoint: "/feed/my-posts",
                responseType: [Post].self,
                cachePolicy: policy
            )
        } catch APIError.notFound {
            return []
        }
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
    
    func updateProfile(firstname: String, lastname :String, email: String? = nil, bio: String, nationality: String, location: String, unitSystem: String?, profileImageURI :URL?, coverImageURI: URL?) async throws {
        let endpoint = "/user/"
        var form: [String: String] = [
            "firstname": firstname,
            "lastname": lastname,
            "bio": bio,
            "nationality": nationality,
            "location": location
        ]
        
        if let email = email, !email.isEmpty {
            form["email"] = email
        }
        
        if let unitSystem = unitSystem {
            form["unit_system"] = unitSystem
        }
        
        var files: [String: [URL]] = [:]
        if let profileImageURI = profileImageURI {
            files["profile_image"] = [profileImageURI]
        }
        if let coverImageURI = coverImageURI {
            files["cover_image"] = [coverImageURI]
        }
        
        let _: EmptyResponse = try await makeMultipartRequest(endpoint: endpoint, method: .PUT, formFields: form, files: files, responseType: EmptyResponse.self)
    }
    
    
    func searchUsers(query :String) async throws -> [UserSearchResult] {
        let endpoint = "/user/search/\(query)"
        
        let response = try await makeRequest(endpoint: endpoint, responseType: [UserSearchResult].self)
        
        return response
    }


    // MARK: - Ride Methods

    enum UploadRideResult {
        case success(Post)
        case noTrailsDetected(response: UnmappedTrailsResponse?, imageUrls: [String])
    }

    private struct RideSyncBody: Encodable {
        let ride: Ride
        let rideData: [RideData]
        let imageUrls: [String]
        let dontAskToUploadNewTrail: Bool
    }

    private struct TrailSyncBody: Encodable {
        let ride: Ride
        let trails: [Trail]
        let detectedTrailIds: [String]
        let imageUrls: [String]
    }

    private struct ImageUploadResponse: Codable {
        let imageUrls: [String]
    }

    private func uploadRideImages(imageUris: [String], rideId: String) async throws -> [String] {
        guard !imageUris.isEmpty else { return [] }
        let imageFileURLs: [URL] = imageUris.compactMap { uri in
            let url = uri.hasPrefix("file://") ? URL(string: uri) : URL(fileURLWithPath: uri)
            guard let url, FileManager.default.fileExists(atPath: url.path) else {
                print("⚠️ Image file not found: \(uri)")
                return nil
            }
            return url
        }
        guard !imageFileURLs.isEmpty else { return [] }
        let result: ImageUploadResponse = try await makeMultipartRequest(
            endpoint: "/ride/upload-images",
            method: .POST,
            formFields: ["ride_id": rideId],
            files: ["files": imageFileURLs],
            responseType: ImageUploadResponse.self
        )
        return result.imageUrls
    }

    func uploadRide(title: String, description: String, isPublic: Bool, imageUris: [String], preUploadedImageUrls: [String]? = nil, ride: Ride, rideData: [RideData], newTrail: Trail? = nil, dontAskToUploadNewTrail: Bool = false) async throws -> UploadRideResult {
        var ride = ride
        ride.title = title
        ride.description = description
        ride.isPublic = isPublic

        let sampledRideData = MultiChannelDownsampler.downsample(rideData)
        print("📍 Downsampled ride data: \(rideData.count) → \(sampledRideData.count) points")

        let imageUrls: [String]
        if let pre = preUploadedImageUrls {
            imageUrls = pre
        } else {
            imageUrls = try await uploadRideImages(imageUris: imageUris, rideId: ride.id)
        }

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let rawBody = try encoder.encode(RideSyncBody(
            ride: ride,
            rideData: sampledRideData,
            imageUrls: imageUrls,
            dontAskToUploadNewTrail: dontAskToUploadNewTrail
        ))
        let (body, uploadHeaders): (Data, [String: String])
        if let compressed = rawBody.gzipCompressed(), compressed.count < rawBody.count {
            body = compressed
            uploadHeaders = ["Content-Encoding": "gzip"]
            print("📦 Ride upload compressed: \(rawBody.count) → \(compressed.count) bytes (\(Int(100 * Double(compressed.count) / Double(rawBody.count)))%)")
        } else {
            body = rawBody
            uploadHeaders = [:]
        }

        do {
            let post: Post = try await makeRequest(
                endpoint: "/ride/sync",
                method: .POST,
                body: body,
                additionalHeaders: uploadHeaders,
                responseType: Post.self
            )
            return .success(post)
        } catch APIError.askUserToMakeNewTrail(let response) {
            print("⚠️ No trails detected for this ride")
            return .noTrailsDetected(response: response, imageUrls: imageUrls)
        }
    }

    func uploadRideWithNewTrails(title: String, description: String, isPublic: Bool, imageUrls: [String], ride: Ride, newTrails: [Trail], detectedTrailIds: [String]? = nil) async throws -> Post {
        var ride = ride
        ride.title = title
        ride.description = description
        ride.isPublic = isPublic

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let body = try encoder.encode(TrailSyncBody(
            ride: ride,
            trails: newTrails,
            detectedTrailIds: detectedTrailIds ?? [],
            imageUrls: imageUrls
        ))

        return try await makeRequest(
            endpoint: "/trails/",
            method: .POST,
            body: body,
            responseType: Post.self
        )
    }
    
    func fetchUnmappedLaps(rideId: String) async throws -> Ride {
        let response = try await makeRequest(
            endpoint: "/ride/\(rideId)/unmapped-laps",
            responseType: Ride.self
        )
        return response
    }

    func fetchNearbyRides(latitude: Double, longitude: Double, radius: Double = 10000, policy: CachePolicy = .cached) async throws -> [NearbyRidesResponse] {
        let endpoint = "/ride/nearby?lat=\(latitude)&lng=\(longitude)&radius=\(radius)"
        let response = try await makeRequest(
            endpoint: endpoint,
            responseType: NearbyRidesAPIResponse.self,
            cachePolicy: policy
        )
        return response.rides
    }

    func fetchHeatmapData(latitude: Double, longitude: Double, radius: Double = 10000, limit: Int = 50) async throws -> HeatmapResponse {
        let endpoint = "/ride/heatmap?lat=\(latitude)&lng=\(longitude)&distance=\(Int(radius))&limit=\(limit)"
        return try await makeRequest(endpoint: endpoint, responseType: HeatmapResponse.self)
    }

    // MARK: - Leaderboard Methods
    func getLeaderBoardFor(trailId: String, limit: Int = 30, policy: CachePolicy = .cached) async throws -> Leaderboard {
        let endpoint = "/leaderboard?trail_id=\(trailId)&limit=\(limit)"
        return try await makeRequest(
            endpoint: endpoint,
            responseType: Leaderboard.self,
            cachePolicy: policy
        )
    }

    // MARK: - Trail Methods

    func fetchTrail(trailId: String) async throws -> Trail? {
        do {
            return try await makeRequest(endpoint: "/trails/\(trailId)", responseType: Trail.self)
        } catch APIError.notFound {
            return nil
        }
    }

    func fetchNearbyTrails(latitude: Double, longitude: Double, radius: Double = 10000, policy: CachePolicy = .cached) async throws -> NearbyTrailsResponse {
        let endpoint = "/trails/nearby?lat=\(latitude)&lng=\(longitude)&radius=\(radius)"
        return try await makeRequest(
            endpoint: endpoint,
            responseType: NearbyTrailsResponse.self,
            cachePolicy: policy
        )
    }

    func fetchTrailsIHaveRidden(limit: Int = 100, policy: CachePolicy = .cached) async throws -> [LeaderboardTrail] {
        let endpoint = "/trails/ridden-by-me?limit=\(limit)"
        return try await makeRequest(
            endpoint: endpoint,
            responseType: [LeaderboardTrail].self,
            cachePolicy: policy
        )
    }

    func fetchAllTrailsNames(location: CLLocation?, policy: CachePolicy = .cached) async throws -> [LeaderboardTrail] {
        let lat = location?.coordinate.latitude ?? 0
        let lon = location?.coordinate.longitude ?? 0
        print("lat ", lat, " long ", lon)
        let endpoint = "/trails/get-all-trail-names?lat=\(lat)&lon=\(lon)"
        return try await makeRequest(
            endpoint: endpoint,
            responseType: [LeaderboardTrail].self,
            cachePolicy: policy
        )
    }
    
    func submitTrailReview(trailId: String, rating: Int?, difficulty: Int?, flowiness :Int?, roughness :Int?, speedyness :Int?, crowdiness :Int?, hasJumps :Bool?, title: String?, description: String?, review :String?, imageUris: [String], videoURLs: [URL]) async throws {
        let endpoint = "/trails/\(trailId)/review"
        
        var formFields: [String: String] = [:]
        if let title = title { formFields["title"] = title }
        if let description = description { formFields["description"] = description }
        if let rating = rating { formFields["rating"] = "\(rating)" }
        if let difficulty = difficulty { formFields["difficulty"] = String(difficulty) }
        if let flowiness = flowiness { formFields["flowiness"] = String(flowiness) }
        if let roughness = roughness { formFields["roughness"] = String(roughness)}
        if let speedyness = speedyness { formFields["speedyness"] = String(speedyness) }
        if let crowdiness = crowdiness { formFields["crowdiness"] = String(crowdiness) }
        if let hasJumps = hasJumps { formFields["has_jumps"] = String(hasJumps) }
        if let review = review { formFields["review"] = review }
        
        var mediaURLs: [URL] = videoURLs
        
        for imageUri in imageUris {
            if let imageData = try await convertImageToJPEG(from: imageUri) {
                let tempURL = FileManager.default.temporaryDirectory
                    .appendingPathComponent(UUID().uuidString)
                    .appendingPathExtension("jpg")
                
                try imageData.write(to: tempURL)
                mediaURLs.append(tempURL)
            }
        }
        
        defer {
            for fileURL in mediaURLs {
                try? FileManager.default.removeItem(at: fileURL)
            }
        }
        print("Images ", imageUris, " videoes ", videoURLs)
        print("MEDIA URLS: ", mediaURLs)
        
        let _: EmptyResponse = try await makeMultipartRequest(
            endpoint: endpoint,
            method: .POST,
            formFields: formFields,
            files: ["files": mediaURLs],
            responseType: EmptyResponse.self
        )
    }
    
    func fetchNearbyTrailsNames(policy: CachePolicy = .cached) async throws -> [LeaderboardTrail] {
        let endpoint = "/trails/get-nearby-trail-names?long=\(locationManager.currentLocation?.coordinate.longitude ?? 0)&lat=\(locationManager.currentLocation?.coordinate.latitude ?? 0)"
        return try await makeRequest(
            endpoint: endpoint,
            responseType: [LeaderboardTrail].self,
            cachePolicy: policy
        )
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
            return try await makeRequest(
                endpoint: endpoint,
                responseType: Trail.self
            )
        } catch APIError.notFound {
            return nil
        }
    }

    func fetchTrailLeaderboardInfo(trailId: String, limit: Int = 100, policy: CachePolicy = .cached) async throws -> LeaderboardTrailInfo {
        let endpoint = "/leaderboard/leaderboard-view-for?trail_id=\(trailId)&limit=\(limit)"
        return try await makeRequest(
            endpoint: endpoint,
            responseType: LeaderboardTrailInfo.self,
            cachePolicy: policy
        )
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
        do {
            return try await makeRequest(endpoint: endpoint, responseType: [Post].self)
        } catch APIError.notFound {
            return []
        }
    }

    func checkIfFollowing(userId: String) async throws -> Bool {
        struct FollowRecord: Codable {
            let user_being_followed: UUID
        }
        let following: [FollowRecord] = try await makeRequest(
            endpoint: "/follow/following",
            responseType: [FollowRecord].self
        )
        return following.contains(where: {
            $0.user_being_followed.uuidString.lowercased() == userId.lowercased()
        })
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
        case "mov", "qt":
            return "video/quicktime"
        case "mp4":
            return "video/mp4"
        case "m4v":
            return "video/x-m4v"
        default:
            return "application/octet-stream"
        }
    }

    // MARK: - Push Notifications

    // MARK: - Gear Methods

    func fetchMyGear() async throws -> [Gear] {
        let session = try await SupabaseManager.shared.client.auth.session
        let userId = session.user.id.uuidString.lowercased()
        return try await makeRequest(endpoint: "/gear/user/\(userId)", responseType: [Gear].self)
    }

    func fetchGearForUser(userId: UUID) async throws -> [Gear] {
        return try await makeRequest(endpoint: "/gear/user/\(userId.uuidString.lowercased())", responseType: [Gear].self)
    }

    func upsertGear(_ gear: Gear) async throws -> Gear {
        let body = try JSONEncoder().encode(gear)
        return try await makeRequest(
            endpoint: "/gear/\(gear.id.uuidString.lowercased())",
            method: .POST,
            body: body,
            responseType: Gear.self
        )
    }

    func deleteGear(gearId: UUID) async throws {
        let _: EmptyResponse = try await makeRequest(
            endpoint: "/gear/\(gearId.uuidString.lowercased())",
            method: .DELETE,
            responseType: EmptyResponse.self
        )
    }

    func fetchOGPreview(url: String) async throws -> OGPreview {
        guard let encoded = url.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else {
            throw APIError.invalidURL
        }
        return try await makeRequest(
            endpoint: "/gear/og-preview?url=\(encoded)",
            responseType: OGPreview.self,
            cachePolicy: .cached
        )
    }

    func registerPushToken(_ token: String) async throws {
        let endpoint = "/notifications/register-token"
        let body = ["token": token]
        let data = try JSONSerialization.data(withJSONObject: body)
        let _: EmptyResponse = try await makeRequest(
            endpoint: endpoint,
            method: .POST,
            body: data,
            responseType: EmptyResponse.self
        )
    }

    // MARK: - Segments

    private struct CreateSegmentBody: Encodable {
        struct SegmentData: Encodable {
            let name: String
            let coordinates: [[Double]]
            let trailId: String?
            let createdBy: String?

            enum CodingKeys: String, CodingKey {
                case name, coordinates
                case trailId = "trail_id"
                case createdBy = "created_by"
            }
        }

        struct SegmentRideData: Encodable {
            let segmentId: String
            let userId: String
            let rideId: String
            let startTime: Date
            let endTime: Date

            enum CodingKeys: String, CodingKey {
                case segmentId = "segment_id"
                case userId = "user_id"
                case rideId = "ride_id"
                case startTime = "start_time"
                case endTime = "end_time"
            }
        }

        let segment: SegmentData
        let segmentRide: SegmentRideData

        enum CodingKeys: String, CodingKey {
            case segment
            case segmentRide = "segment_ride"
        }
    }

    func createSegment(
        name: String,
        coordinates: [[Double]],
        trailId: UUID,
        rideId: UUID,
        startTime: Date,
        endTime: Date
    ) async throws -> SegmentWithRides {
        let session = try await SupabaseManager.shared.client.auth.session
        let userId = session.user.id.uuidString

        let body = CreateSegmentBody(
            segment: .init(name: name, coordinates: coordinates, trailId: trailId.uuidString, createdBy: userId),
            segmentRide: .init(
                segmentId: UUID().uuidString,
                userId: userId,
                rideId: rideId.uuidString,
                startTime: startTime,
                endTime: endTime
            )
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(body)
        return try await makeRequest(
            endpoint: "/segments/",
            method: .POST,
            body: data,
            responseType: SegmentWithRides.self
        )
    }

    func fetchSegment(segmentId: String, policy: CachePolicy = .cached) async throws -> SegmentWithRides {
        return try await makeRequest(
            endpoint: "/segments/\(segmentId)",
            responseType: SegmentWithRides.self,
            cachePolicy: policy
        )
    }

    func fetchSegmentsRiddenByUser(policy: CachePolicy = .cached) async throws -> [SegmentWithRides] {
        let session = try await SupabaseManager.shared.client.auth.session
        let userId = session.user.id.uuidString.lowercased()
        return try await makeRequest(
            endpoint: "/segments/ridden_by/\(userId)",
            responseType: [SegmentWithRides].self,
            cachePolicy: policy
        )
    }

    // MARK: - Competitions

    func createCompetition(
        name: String,
        description: String?,
        segmentId: UUID,
        startsAt: Date,
        endsAt: Date
    ) async throws -> Competition {
        let formatter = ISO8601DateFormatter()
        var body: [String: Any] = [
            "name": name,
            "segment_id": segmentId.uuidString.lowercased(),
            "starts_at": formatter.string(from: startsAt),
            "ends_at": formatter.string(from: endsAt)
        ]
        if let description { body["description"] = description }
        let data = try JSONSerialization.data(withJSONObject: body)
        return try await makeRequest(
            endpoint: "/competitions/",
            method: .POST,
            body: data,
            responseType: Competition.self,
            cachePolicy: .force
        )
    }

    func fetchCompetition(id: UUID) async throws -> CompetitionWithEntries {
        return try await makeRequest(
            endpoint: "/competitions/\(id.uuidString.lowercased())",
            responseType: CompetitionWithEntries.self,
            cachePolicy: .force
        )
    }

    func fetchMyCompetitions() async throws -> MyCompetitions {
        return try await makeRequest(
            endpoint: "/competitions/my",
            responseType: MyCompetitions.self,
            cachePolicy: .force
        )
    }

    func submitCompetitionEntry(
        competitionId: UUID,
        startTime: Date,
        endTime: Date
    ) async throws -> CompetitionEntry {
        let formatter = ISO8601DateFormatter()
        let body = try JSONSerialization.data(withJSONObject: [
            "start_time": formatter.string(from: startTime),
            "end_time": formatter.string(from: endTime)
        ])
        return try await makeRequest(
            endpoint: "/competitions/\(competitionId.uuidString.lowercased())/entries",
            method: .POST,
            body: body,
            responseType: CompetitionEntry.self,
            cachePolicy: .force
        )
    }

    func linkRideToCompetitionEntry(
        competitionId: UUID,
        entryId: UUID,
        rideId: UUID?,
        segmentRideId: UUID?
    ) async throws {
        var body: [String: Any] = [:]
        if let rideId { body["ride_id"] = rideId.uuidString.lowercased() }
        if let segmentRideId { body["segment_ride_id"] = segmentRideId.uuidString.lowercased() }
        let data = try JSONSerialization.data(withJSONObject: body)
        _ = try await makeRequest(
            endpoint: "/competitions/\(competitionId.uuidString.lowercased())/entries/\(entryId.uuidString.lowercased())",
            method: .PATCH,
            body: data,
            responseType: CompetitionEntry.self,
            cachePolicy: .force
        )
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
    case askUserToMakeNewTrail(response: UnmappedTrailsResponse?)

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

// MARK: - Unmapped Trails Types
struct UnmappedTrailsResponse: Codable {
    let message: String
    let unmapped_laps: [UnmappedLap]?
    let detected_trail_ids: [String]?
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
