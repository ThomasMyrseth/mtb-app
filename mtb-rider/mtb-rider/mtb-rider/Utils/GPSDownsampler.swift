import Foundation

enum MultiChannelDownsampler {

    private static let gpsEpsilon: Double        = 0.00015  // degrees ≈ 16 m
    private static let altitudeEpsilon: Double   = 2.0      // metres
    private static let speedEpsilon: Double      = 0.5      // m/s
    private static let heartRateEpsilon: Double  = 3.0      // bpm
    private static let accelEpsilon: Double      = 0.15     // g

    static func downsample(_ points: [RideData]) -> [RideData] {
        guard points.count > 2 else { return points }

        var keptIDs = Set<UUID>()
        for group in groupByLap(points) {
            keptIDs.formUnion(keptIDsForGroup(group))
        }
        return points.filter { keptIDs.contains($0.id) }
    }

    // Groups consecutive points that share the same lap value (nil counts as its own lap).
    // RDP never bridges across group boundaries, so lap 1 and lap 2 descents stay independent.
    private static func groupByLap(_ points: [RideData]) -> [[RideData]] {
        var groups: [[RideData]] = []
        var current: [RideData] = []
        var currentLap: Int? = points.first?.lap

        for p in points {
            if p.lap == currentLap {
                current.append(p)
            } else {
                if !current.isEmpty { groups.append(current) }
                current = [p]
                currentLap = p.lap
            }
        }
        if !current.isEmpty { groups.append(current) }
        return groups
    }

    private static func keptIDsForGroup(_ pts: [RideData]) -> Set<UUID> {
        guard pts.count > 1 else {
            return pts.reduce(into: Set()) { $0.insert($1.id) }
        }

        var kept = Set<UUID>()
        kept.insert(pts.first!.id)
        kept.insert(pts.last!.id)

        rdp2D(pts, lo: 0, hi: pts.count - 1, epsilon: gpsEpsilon, ids: &kept)
        rdp1D(pts, lo: 0, hi: pts.count - 1, epsilon: altitudeEpsilon,  ids: &kept) { $0.altitude }
        rdp1D(pts, lo: 0, hi: pts.count - 1, epsilon: speedEpsilon,     ids: &kept) { $0.speed }
        rdp1D(pts, lo: 0, hi: pts.count - 1, epsilon: accelEpsilon,     ids: &kept) { $0.accelerationZ }
        rdp1D(pts, lo: 0, hi: pts.count - 1, epsilon: accelEpsilon,     ids: &kept) { $0.accelerationX }
        rdp1D(pts, lo: 0, hi: pts.count - 1, epsilon: accelEpsilon,     ids: &kept) { $0.accelerationY }

        let hrPts = pts.filter { $0.heartRate != nil }
        if hrPts.count > 2 {
            kept.insert(hrPts.first!.id)
            kept.insert(hrPts.last!.id)
            rdp1D(hrPts, lo: 0, hi: hrPts.count - 1, epsilon: heartRateEpsilon, ids: &kept) { $0.heartRate! }
        }

        return kept
    }

    // MARK: - 2D RDP (lat/lon perpendicular distance)

    private static func rdp2D(_ pts: [RideData], lo: Int, hi: Int, epsilon: Double, ids: inout Set<UUID>) {
        guard hi - lo > 1 else { return }
        var maxDist = 0.0
        var maxIdx  = lo
        for i in (lo + 1)..<hi {
            let d = perpendicularDistance2D(pts[i], from: pts[lo], to: pts[hi])
            if d > maxDist { maxDist = d; maxIdx = i }
        }
        if maxDist > epsilon {
            ids.insert(pts[maxIdx].id)
            rdp2D(pts, lo: lo,     hi: maxIdx, epsilon: epsilon, ids: &ids)
            rdp2D(pts, lo: maxIdx, hi: hi,     epsilon: epsilon, ids: &ids)
        }
    }

    private static func perpendicularDistance2D(_ p: RideData, from a: RideData, to b: RideData) -> Double {
        let dx = b.longitude - a.longitude
        let dy = b.latitude  - a.latitude
        let norm = (dx * dx + dy * dy).squareRoot()
        guard norm > 0 else {
            let ex = p.longitude - a.longitude
            let ey = p.latitude  - a.latitude
            return (ex * ex + ey * ey).squareRoot()
        }
        return abs(dx * (a.latitude - p.latitude) - (a.longitude - p.longitude) * dy) / norm
    }

    // MARK: - 1D RDP (scalar channel, deviation from linear interpolation)
    // Epsilon is in signal units (metres, m/s, bpm, g).

    private static func rdp1D(
        _ pts: [RideData], lo: Int, hi: Int,
        epsilon: Double, ids: inout Set<UUID>,
        value: (RideData) -> Double
    ) {
        guard hi - lo > 1 else { return }
        let vLo = value(pts[lo])
        let vHi = value(pts[hi])
        var maxDev = 0.0
        var maxIdx = lo
        for i in (lo + 1)..<hi {
            let t = Double(i - lo) / Double(hi - lo)
            let dev = abs(value(pts[i]) - (vLo + (vHi - vLo) * t))
            if dev > maxDev { maxDev = dev; maxIdx = i }
        }
        if maxDev > epsilon {
            ids.insert(pts[maxIdx].id)
            rdp1D(pts, lo: lo,     hi: maxIdx, epsilon: epsilon, ids: &ids, value: value)
            rdp1D(pts, lo: maxIdx, hi: hi,     epsilon: epsilon, ids: &ids, value: value)
        }
    }
}
