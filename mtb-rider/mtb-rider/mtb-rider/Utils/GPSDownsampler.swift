import Foundation

enum GPSDownsampler {

    // Ramer-Douglas-Peucker simplification.
    // epsilon ≈ 0.0001 degrees ≈ 10 m — keeps all meaningful turns, drops collinear points.
    static func downsample(_ points: [RideData], epsilon: Double = 0.00015) -> [RideData] {
        guard points.count > 2 else { return points }
        let result = rdp(points, epsilon: epsilon)
        guard result.count >= 2 else { return Array(points.prefix(2)) }
        return result
    }

    private static func rdp(_ points: [RideData], epsilon: Double) -> [RideData] {
        guard points.count > 2 else { return points }

        var maxDist = 0.0
        var maxIdx = 0
        let first = points[0]
        let last = points[points.count - 1]

        for i in 1..<(points.count - 1) {
            let d = perpendicularDistance(points[i], from: first, to: last)
            if d > maxDist {
                maxDist = d
                maxIdx = i
            }
        }

        if maxDist > epsilon {
            let left = rdp(Array(points[0...maxIdx]), epsilon: epsilon)
            let right = rdp(Array(points[maxIdx...]), epsilon: epsilon)
            var result = Array(left.dropLast())
            result.append(contentsOf: right)
            return result
        }
        return [first, last]
    }

    // Perpendicular distance from point p to the line defined by a→b, in lat/lng space.
    private static func perpendicularDistance(_ p: RideData, from a: RideData, to b: RideData) -> Double {
        let dx: Double = b.longitude - a.longitude
        let dy: Double = b.latitude - a.latitude
        let norm = (dx * dx + dy * dy).squareRoot()
        guard norm > 0 else {
            let ex: Double = p.longitude - a.longitude
            let ey: Double = p.latitude - a.latitude
            return (ex * ex + ey * ey).squareRoot()
        }
        return abs(dx * (a.latitude - p.latitude) - (a.longitude - p.longitude) * dy) / norm
    }
}
