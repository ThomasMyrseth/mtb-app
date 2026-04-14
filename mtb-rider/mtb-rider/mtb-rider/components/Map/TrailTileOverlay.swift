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
    var tileVersion: String = "2"  // bump to invalidate old empty-tile cache
    private let serverBaseURL: String

    /// Shared URL session with caching and connection throttling.
    /// httpMaximumConnectionsPerHost caps simultaneous tile requests so the
    /// server (Supabase-backed) never gets a burst that triggers 429s.
    private static let cachedSession: URLSession = {
        let config = URLSessionConfiguration.default
        // 100 MB memory cache, 500 MB disk cache
        config.urlCache = URLCache(memoryCapacity: 100 * 1024 * 1024,
                                   diskCapacity: 500 * 1024 * 1024,
                                   diskPath: "trailTiles")
        config.requestCachePolicy = .returnCacheDataElseLoad
        config.httpMaximumConnectionsPerHost = 3  // prevents 429 bursts
        return URLSession(configuration: config)
    }()

    /// Initialize with the base URL of the tile server
    init(baseURL: String) {
        self.serverBaseURL = baseURL

        // Initialize with URL template directly
        let template = "\(baseURL)/trails/tiles/{z}/{x}/{y}.png"
        super.init(urlTemplate: template)

        // Configure tile overlay properties
        self.minimumZ = 10  // z6-9 tiles cover 1000s of km² and cause DB timeouts
        self.maximumZ = 18  // z15-18 use full geom GiST index + server cache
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

    /// Prefetch a single tile into the cache (no-op if already cached)
    static func prefetchTile(baseURL: String, z: Int, x: Int, y: Int) {
        guard let url = URL(string: "\(baseURL)/trails/tiles/\(z)/\(x)/\(y).png") else { return }
        var request = URLRequest(url: url)
        request.cachePolicy = .returnCacheDataElseLoad
        guard cachedSession.configuration.urlCache?.cachedResponse(for: request) == nil else { return }
        cachedSession.dataTask(with: request) { _, _, _ in }.resume()
    }

    /// Clear all cached trail tiles (call after uploading a new trail)
    static func invalidateCache() {
        Self.cachedSession.configuration.urlCache?.removeAllCachedResponses()
        print("invalidated trail tile cache")
    }
}
