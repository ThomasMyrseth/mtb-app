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

    private let serverBaseURL: String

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
        // Construct URL: /trails/tiles/{z}/{x}/{y}.png
        let urlString = "\(serverBaseURL)/trails/tiles/\(path.z)/\(path.x)/\(path.y).png"
        print("🗺️ Requesting tile: z=\(path.z), x=\(path.x), y=\(path.y)")
        print("🗺️ URL: \(urlString)")
        return URL(string: urlString)!
    }

    override func loadTile(at path: MKTileOverlayPath, result: @escaping (Data?, Error?) -> Void) {
        let url = self.url(forTilePath: path)
        print("🗺️ Loading tile from: \(url)")

        URLSession.shared.dataTask(with: url) { data, response, error in
            if let error = error {
                print("🗺️ ❌ Tile error: \(error.localizedDescription)")
                result(nil, error)
                return
            }

            if let httpResponse = response as? HTTPURLResponse {
                print("🗺️ Tile response: \(httpResponse.statusCode), size: \(data?.count ?? 0) bytes")
            }

            result(data, nil)
        }.resume()
    }
}
