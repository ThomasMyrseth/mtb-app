import Foundation
import CoreLocation

class DataSeeder {
    static let shared = DataSeeder()
    
    private let databaseService = DatabaseService.shared
    
    @MainActor
    func seedPendingRide(title: String = "Synthetic Pending Ride") async throws {
        let rideId = UUID()
        let startTime = Date().addingTimeInterval(-3600) // 1 hour ago
        let endTime = Date()
        
        let ride = Ride(
            id: rideId.uuidString,
            startTime: startTime,
            endTime: endTime,
            title: title,
            description: "Generated for testing offline/pending upload workflow",
            totalDistance: 1200, // 1.2 km
            status: .completed,
            synced: false,
            images: [],
            isPublic: true,
            topSpeed: 15.0
        )
        
        try await databaseService.insertRide(ride)
        
        // Generate synthetic ride data (a simple path)
        let centerLat = 59.9139 // Oslo
        let centerLon = 10.7522
        
        var rideDataPoints: [RideData] = []
        for i in 0..<60 {
            let offset = Double(i) * 0.0001
            let point = RideData(
                rideId: rideId,
                timestamp: startTime.addingTimeInterval(Double(i) * 60),
                latitude: centerLat + offset,
                longitude: centerLon + (offset * 0.5),
                altitude: 100.0 + Double(i),
                accuracy: 5.0,
                speed: 10.0 + Double.random(in: -2...2)
            )
            rideDataPoints.append(point)
        }
        
        for point in rideDataPoints {
            try await databaseService.insertRideData(point)
        }
        
        print("✅ Seeded pending ride with ID: \(rideId.uuidString)")
    }
}
