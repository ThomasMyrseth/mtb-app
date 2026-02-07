//
//  TrailTileOverlay.swift
//  mtb-rider
//
//  Tile overlay for rendering trails from server-generated PNG tiles.
//

import MapKit

/// Custom tile overlay that fetches trail tiles from the server.
/// Tiles are rendered server-side with trails colored by difficulty.
class TrailTileOverlay: MKTileOverlay {
    var tileVersion: String = "0"
    private let serverBaseURL: String

    /// Shared URL session with caching enabled
    private static let cachedSession: URLSession = {
        let config = URLSessionConfiguration.default
        // 50 MB memory cache, 200 MB disk cache
        config.urlCache = URLCache(memoryCapacity: 50 * 1024 * 1024,
                                   diskCapacity: 200 * 1024 * 1024,
                                   diskPath: "trailTiles")
        config.requestCachePolicy = .returnCacheDataElseLoad
        return URLSession(configuration: config)
    }()

    /// Initialize with the base URL of the tile server
    /// - Parameter baseURL: Base URL for the API (e.g., "http://localhost:8080")
    init(baseURL: String) {
        self.serverBaseURL = baseURL

        // Initialize with URL template directly
        let template = "\(baseURL)/trails/tiles/{z}/{x}/{y}.png"
        super.init(urlTemplate: template)

        // Configure tile overlay properties
        self.minimumZ = 8   // Don't show tiles below zoom 8
        self.maximumZ = 18  // Don't show tiles above zoom 18
        self.canReplaceMapContent = false  // Overlay on top of base map
        self.tileSize = CGSize(width: 256, height: 256)
    }

    /// Generate the URL for a specific tile
    override func url(forTilePath path: MKTileOverlayPath) -> URL {
        var comps = URLComponents(string: "\(serverBaseURL)/trails/tiles/\(path.z)/\(path.x)/\(path.y).png")!
        comps.queryItems = [URLQueryItem(name: "v", value: tileVersion)]
        return comps.url!
    }

    override func loadTile(at path: MKTileOverlayPath, result: @escaping (Data?, Error?) -> Void) {
        let url = self.url(forTilePath: path)

        // Use a request so you can override policy per call if needed
        var request = URLRequest(url: url)
        request.cachePolicy = .returnCacheDataElseLoad

        DispatchQueue.main.async {
            TileLoadingManager.shared.increment()
        }

        Self.cachedSession.dataTask(with: request) { data, _, error in
            DispatchQueue.main.async {
                TileLoadingManager.shared.decrement()
            }
            result(data, error)
        }.resume()
    }

    /// Clear all cached trail tiles (call after uploading a new trail)
    static func invalidateCache() {
        Self.cachedSession.configuration.urlCache?.removeAllCachedResponses()
        print("invalidated trail tile cache")
    }
}
