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

    /// Shared URL session with caching enabled
    private static let cachedSession: URLSession = {
        let config = URLSessionConfiguration.default
        // 50 MB memory cache, 200 MB disk cache
        config.urlCache = URLCache(memoryCapacity: 50 * 1024 * 1024,
                                   diskCapacity: 200 * 1024 * 1024,
                                   diskPath: "rideTiles")
        config.requestCachePolicy = .returnCacheDataElseLoad
        return URLSession(configuration: config)
    }()

    /// Initialize with the base URL of the tile server
    /// - Parameter baseURL: Base URL for the API (e.g., "http://localhost:8080")
    init(baseURL: String) {
        self.serverBaseURL = baseURL

        // Initialize with URL template directly
        let template = "\(baseURL)/ride/tiles/{z}/{x}/{y}.png"
        super.init(urlTemplate: template)

        // Configure tile overlay properties
        self.minimumZ = 8   // Don't show tiles below zoom 8
        self.maximumZ = 18  // Don't show tiles above zoom 18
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

        DispatchQueue.main.async {
            TileLoadingManager.shared.increment()
        }

        Self.cachedSession.dataTask(with: url) { data, response, error in
            DispatchQueue.main.async {
                TileLoadingManager.shared.decrement()
            }
            
            if let error = error {
                result(nil, error)
                return
            }
            result(data, nil)
        }.resume()
    }

    /// Clear all cached ride tiles (call after uploading a new ride)
    static func invalidateCache() {
        Self.cachedSession.configuration.urlCache?.removeAllCachedResponses()
        print("Ride tile cache invalidated")
    }
}
