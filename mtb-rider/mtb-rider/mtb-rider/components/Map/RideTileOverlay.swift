//
//  RideTileOverlay.swift
//  mtb-rider
//
//  Tile overlay for rendering rides from server-generated PNG tiles.
//

import MapKit

/// Custom tile overlay that fetches ride tiles from the server.
/// Tiles are rendered server-side with rides shown in blue.
class RideTileOverlay: MKTileOverlay {

    private let serverBaseURL: String

    /// Shared URL session with caching and connection throttling.
    private static let cachedSession: URLSession = {
        let config = URLSessionConfiguration.default
        // 100 MB memory cache, 500 MB disk cache
        config.urlCache = URLCache(memoryCapacity: 100 * 1024 * 1024,
                                   diskCapacity: 500 * 1024 * 1024,
                                   diskPath: "rideTiles")
        config.requestCachePolicy = .returnCacheDataElseLoad
        config.httpMaximumConnectionsPerHost = 3  // prevents 429 bursts
        return URLSession(configuration: config)
    }()

    /// Initialize with the base URL of the tile server
    init(baseURL: String) {
        self.serverBaseURL = baseURL

        // Initialize with URL template directly
        let template = "\(baseURL)/ride/tiles/{z}/{x}/{y}.png"
        super.init(urlTemplate: template)

        // Configure tile overlay properties
        self.minimumZ = 10  // z6-9 tiles cover 1000s of km² and cause DB timeouts
        self.maximumZ = 18  // full range; server cache handles repeat requests
        self.canReplaceMapContent = false  // Overlay on top of base map
        self.tileSize = CGSize(width: 256, height: 256)
    }

    /// Generate the URL for a specific tile
    override func url(forTilePath path: MKTileOverlayPath) -> URL {
        // Construct URL: /ride/tiles/{z}/{x}/{y}.png
        let urlString = "\(serverBaseURL)/ride/tiles/\(path.z)/\(path.x)/\(path.y).png"
        return URL(string: urlString)!
    }

    override func loadTile(at path: MKTileOverlayPath, result: @escaping (Data?, Error?) -> Void) {
        let url = self.url(forTilePath: path)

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
        guard let url = URL(string: "\(baseURL)/ride/tiles/\(z)/\(x)/\(y).png") else { return }
        var request = URLRequest(url: url)
        request.cachePolicy = .returnCacheDataElseLoad
        guard cachedSession.configuration.urlCache?.cachedResponse(for: request) == nil else { return }
        cachedSession.dataTask(with: request) { _, _, _ in }.resume()
    }

    /// Clear all cached ride tiles (call after uploading a new ride)
    static func invalidateCache() {
        Self.cachedSession.configuration.urlCache?.removeAllCachedResponses()
        print("Ride tile cache invalidated")
    }
}
