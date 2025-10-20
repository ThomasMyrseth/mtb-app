import Foundation
import SQLite
import Combine

class DatabaseService: ObservableObject {
    static let shared = DatabaseService()

    private var db: Connection?
    private let databaseName = "ridedata.db"

    // Table definitions
    private let rides = Table("rides")
    private let rideData = Table("ride_data")

    // Rides table columns
    private let rideId = Expression<String>("id")
    private let rideStartTime = Expression<String>("start_time")
    private let rideEndTime = Expression<String?>("end_time")
    private let rideTitle = Expression<String>("title")
    private let rideDescription = Expression<String?>("description")
    private let rideTotalDistance = Expression<Double>("total_distance")
    private let rideTotalDuration = Expression<Double>("total_duration")
    private let rideStatus = Expression<String>("status")
    private let rideSynced = Expression<Bool>("synced")
    private let rideImages = Expression<String>("images")
    private let rideIsPublic = Expression<Bool>("is_public")

    // Ride data table columns
    private let dataId = Expression<String>("id")
    private let dataRideId = Expression<String>("ride_id")
    private let dataTimestamp = Expression<Double>("timestamp")
    private let dataLatitude = Expression<Double>("latitude")
    private let dataLongitude = Expression<Double>("longitude")
    private let dataAltitude = Expression<Double?>("altitude")
    private let dataAccuracy = Expression<Double?>("accuracy")
    private let dataAltitudeAccuracy = Expression<Double?>("altitude_accuracy")
    private let dataHeading = Expression<Double?>("heading")
    private let dataSpeed = Expression<Double?>("speed")
    private let dataTrueHeading = Expression<Double?>("true_heading")
    private let dataHeadingAccuracy = Expression<Double?>("heading_accuracy")
    private let dataAccelerationX = Expression<Double?>("acceleration_x")
    private let dataAccelerationY = Expression<Double?>("acceleration_y")
    private let dataAccelerationZ = Expression<Double?>("acceleration_z")
    private let dataHorizontalAccuracy = Expression<Double?>("horizontal_accuracy")
    private let dataVerticalAccuracy = Expression<Double?>("vertical_accuracy")

    private init() {}

    func initialize() async throws {
        guard db == nil else { return }

        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let dbPath = documentsPath.appendingPathComponent(databaseName).path

        do {
            db = try Connection(dbPath)
            try await createTables()
            print("✅ Database initialized successfully at: \(dbPath)")
        } catch {
            print("❌ Database initialization failed: \(error)")
            throw error
        }
    }

    private func createTables() async throws {
        guard let db = db else { throw DatabaseError.notInitialized }

        // Enable foreign key constraints
        try db.execute("PRAGMA foreign_keys = ON")

        // Create rides table
        try db.run(rides.drop(ifExists: true))
        try db.run(rides.create(ifNotExists: true) { table in
            table.column(rideId, primaryKey: true)
            table.column(rideStartTime)
            table.column(rideEndTime)
            table.column(rideTitle)
            table.column(rideDescription)
            table.column(rideTotalDistance, defaultValue: 0.0)
            table.column(rideTotalDuration, defaultValue: 0.0)
            table.column(rideStatus, defaultValue: "active")
            table.column(rideSynced, defaultValue: false)
            table.column(rideImages, defaultValue: "[]")
            table.column(rideIsPublic, defaultValue: false)
        })

        // Create ride_data table
        try db.run(rideData.drop(ifExists: true))
        try db.run(rideData.create(ifNotExists: true) { table in
            table.column(dataId, primaryKey: true)
            table.column(dataRideId)
            table.column(dataTimestamp)
            table.column(dataLatitude)
            table.column(dataLongitude)
            table.column(dataAltitude)
            table.column(dataAccuracy)
            table.column(dataAltitudeAccuracy)
            table.column(dataHeading)
            table.column(dataSpeed)
            table.column(dataTrueHeading)
            table.column(dataHeadingAccuracy)
            table.column(dataAccelerationX)
            table.column(dataAccelerationY)
            table.column(dataAccelerationZ)
            table.column(dataHorizontalAccuracy)
            table.column(dataVerticalAccuracy)
            table.foreignKey(dataRideId, references: rides, rideId, delete: .cascade)
        })

        print("✅ Database tables created successfully")
    }

    // MARK: - Ride Operations

    func insertRide(_ ride: Ride) async throws {
        guard let db = db else { throw DatabaseError.notInitialized }

        let images = try JSONSerialization.data(withJSONObject: ride.images)
        let imagesString = String(data: images, encoding: .utf8) ?? "[]"

        let insert = rides.insert(
            rideId <- ride.id,
            rideStartTime <- ISO8601DateFormatter().string(from: ride.startTime ?? Date()),
            rideEndTime <- ride.endTime.map { ISO8601DateFormatter().string(from: $0) },
            rideTitle <- ride.title,
            rideDescription <- ride.description,
            rideTotalDistance <- ride.totalDistance,
            rideTotalDuration <- ride.totalDuration,
            rideStatus <- ride.status!.rawValue,
            rideSynced <- ride.synced!,
            rideImages <- imagesString,
            rideIsPublic <- ride.isPublic
        )

        try db.run(insert)
        print("✅ Ride inserted: \(ride.id)")
    }

    func updateRide(_ ride: Ride) async throws {
        guard let db = db else { throw DatabaseError.notInitialized }

        let images = try JSONSerialization.data(withJSONObject: ride.images)
        let imagesString = String(data: images, encoding: .utf8) ?? "[]"

        let rideToUpdate = rides.filter(rideId == ride.id)
        let update = rideToUpdate.update(
            rideEndTime <- ride.endTime.map { ISO8601DateFormatter().string(from: $0) },
            rideTitle <- ride.title,
            rideDescription <- ride.description,
            rideTotalDistance <- ride.totalDistance,
            rideTotalDuration <- ride.totalDuration,
            rideStatus <- ride.status!.rawValue,
            rideSynced <- ride.synced!,
            rideImages <- imagesString,
            rideIsPublic <- ride.isPublic
        )

        try db.run(update)
        print("✅ Ride updated: \(ride.id)")
    }

    func getAllRides() async throws -> [Ride] {
        guard let db = db else { throw DatabaseError.notInitialized }

        var result: [Ride] = []

        for row in try db.prepare(rides.order(rideStartTime.desc)) {
            let images = parseImagesJSON(row[rideImages])

            let ride = Ride(
                id: row[rideId],
                startTime: ISO8601DateFormatter().date(from: row[rideStartTime]) ?? Date(),
                endTime: row[rideEndTime].flatMap { ISO8601DateFormatter().date(from: $0) },
                title: row[rideTitle],
                description: row[rideDescription],
                totalDistance: row[rideTotalDistance],
                status: RideStatus(rawValue: row[rideStatus]) ?? .active,
                synced: row[rideSynced],
                images: images,
                isPublic: row[rideIsPublic]
            )
            result.append(ride)
        }

        return result
    }

    func getRide(id: String) async throws -> Ride? {
        guard let db = db else { throw DatabaseError.notInitialized }

        let query = rides.filter(rideId == id)

        for row in try db.prepare(query) {
            let images = parseImagesJSON(row[rideImages])

            return Ride(
                id: row[rideId],
                startTime: ISO8601DateFormatter().date(from: row[rideStartTime]) ?? Date(),
                endTime: row[rideEndTime].flatMap { ISO8601DateFormatter().date(from: $0) },
                title: row[rideTitle],
                description: row[rideDescription],
                totalDistance: row[rideTotalDistance],
                status: RideStatus(rawValue: row[rideStatus]) ?? .active,
                synced: row[rideSynced],
                images: images,
                isPublic: row[rideIsPublic]
            )
        }

        return nil
    }

    func getActiveRide() async throws -> Ride? {
        guard let db = db else { throw DatabaseError.notInitialized }

        let query = rides.filter(rideStatus == "active").order(rideStartTime.desc).limit(1)

        for row in try db.prepare(query) {
            let images = parseImagesJSON(row[rideImages])

            return Ride(
                id: row[rideId],
                startTime: ISO8601DateFormatter().date(from: row[rideStartTime]) ?? Date(),
                endTime: row[rideEndTime].flatMap { ISO8601DateFormatter().date(from: $0) },
                title: row[rideTitle],
                description: row[rideDescription],
                totalDistance: row[rideTotalDistance],
                status: RideStatus(rawValue: row[rideStatus]) ?? .active,
                synced: row[rideSynced],
                images: images,
                isPublic: row[rideIsPublic]
            )
        }

        return nil
    }

    func deleteRide(id: String) async throws {
        guard let db = db else { throw DatabaseError.notInitialized }

        let rideToDelete = rides.filter(rideId == id)
        try db.run(rideToDelete.delete())
        print("✅ Ride deleted: \(id)")
    }

    func deleteAllRides() async throws {
        guard let db = db else { throw DatabaseError.notInitialized }

        try db.run(rides.delete())
        print("✅ All rides deleted")
    }

    // MARK: - Ride Data Operations

    func insertRideData(_ rideDataPoint: RideData) async throws {
        guard let db = db else { throw DatabaseError.notInitialized }

        let insert = rideData.insert(
            dataId <- rideDataPoint.id.uuidString,
            dataRideId <- rideDataPoint.rideId.uuidString,
            dataTimestamp <- rideDataPoint.timestamp.timeIntervalSince1970,
            dataLatitude <- rideDataPoint.latitude,
            dataLongitude <- rideDataPoint.longitude,
            dataAltitude <- rideDataPoint.altitude,
            dataAccuracy <- rideDataPoint.accuracy,
            dataAltitudeAccuracy <- rideDataPoint.altitudeAccuracy,
            dataHeading <- rideDataPoint.heading,
            dataSpeed <- rideDataPoint.speed,
            dataTrueHeading <- rideDataPoint.trueHeading,
            dataHeadingAccuracy <- rideDataPoint.headingAccuracy,
            dataAccelerationX <- rideDataPoint.accelerationX,
            dataAccelerationY <- rideDataPoint.accelerationY,
            dataAccelerationZ <- rideDataPoint.accelerationZ,
            dataHorizontalAccuracy <- rideDataPoint.horizontalAccuracy,
            dataVerticalAccuracy <- rideDataPoint.verticalAccuracy
        )

        do {
            try db.run(insert)
        } catch {
            print("Error inserting ridedatapoint into local database: \(error)")
            throw error
        }
    }

    func getRideData(rideId: String) async throws -> [RideData] {
        guard let db = db else { throw DatabaseError.notInitialized }

        var result: [RideData] = []
        let query = rideData.filter(dataRideId == rideId).order(dataTimestamp.asc)

        for row in try db.prepare(query) {
            let rideDataPoint = RideData(
                id: UUID(uuidString: row[dataId]) ?? UUID(),
                rideId: UUID(uuidString: row[dataRideId]) ?? UUID(),
                timestamp: Date(timeIntervalSince1970: row[dataTimestamp]),
                latitude: row[dataLatitude],
                longitude: row[dataLongitude],
                altitude: row[dataAltitude] ?? -1,
                accuracy: row[dataAccuracy] ?? -1,
                altitudeAccuracy: row[dataAltitudeAccuracy] ?? -1,
                heading: row[dataHeading] ?? -1,
                speed: row[dataSpeed] ?? -1,
                trueHeading: row[dataTrueHeading] ?? -1,
                headingAccuracy: row[dataHeadingAccuracy] ?? -1,
                accelerationX: row[dataAccelerationX] ?? -1,
                accelerationY: row[dataAccelerationY] ?? -1,
                accelerationZ: row[dataAccelerationZ] ?? -1,
                horizontalAccuracy: row[dataHorizontalAccuracy] ?? -1,
                verticalAccuracy: row[dataVerticalAccuracy] ?? -1
            )
            result.append(rideDataPoint)
        }

        return result
    }

    // MARK: - Utility Methods

    private func parseImagesJSON(_ jsonString: String) -> [String] {
        guard let data = jsonString.data(using: .utf8),
              let images = try? JSONSerialization.jsonObject(with: data) as? [String] else {
            return []
        }
        return images
    }

    func resetDatabase() async throws {
        guard let db = db else { throw DatabaseError.notInitialized }

        try db.run(rideData.drop(ifExists: true))
        try db.run(rides.drop(ifExists: true))
        try await createTables()
        print("✅ Database reset successfully")
    }

    func close() async throws {
        db = nil
        print("✅ Database connection closed")
    }
}

enum DatabaseError: Error, LocalizedError {
    case notInitialized
    case insertFailed
    case updateFailed
    case deleteFailed
    case notFound(String)

    var errorDescription: String? {
        switch self {
        case .notInitialized:
            return "Database not initialized"
        case .insertFailed:
            return "Failed to insert data"
        case .updateFailed:
            return "Failed to update data"
        case .deleteFailed:
            return "Failed to delete data"
        case .notFound(let message):
            return "Not found: \(message)"
        }
    }
}
