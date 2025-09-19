import Foundation
import SQLite3

enum DatabaseError: Error {
    case preparationFailed
    case executionFailed
    case bindingFailed
    
    var localizedDescription: String {
        switch self {
        case .preparationFailed:
            return "Failed to prepare SQL statement"
        case .executionFailed:
            return "Failed to execute SQL statement"
        case .bindingFailed:
            return "Failed to bind parameters"
        }
    }
}

@MainActor
class SQLiteManager: ObservableObject {
    static let shared = SQLiteManager()
    private var db: OpaquePointer?
    
    init() {
        openDatabase()
        createRideDataTable()
    }
    
    deinit {
        sqlite3_close(db)
    }
    
    // MARK: - Database Setup
    private func openDatabase() {
        let fileURL = try! FileManager.default
            .url(for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: false)
            .appendingPathComponent("RideData.db")
        
        if sqlite3_open(fileURL.path, &db) == SQLITE_OK {
            print("✅ Database opened successfully at: \(fileURL.path)")
        } else {
            print("❌ Unable to open database")
        }
    }
    
    // MARK: - Table Creation
    private func createRideDataTable() {
        let createTableSQL = """
              CREATE TABLE IF NOT EXISTS ride_data (
                id TEXT NOT NULL,
                ride_id TEXT NOT NULL,
                timestamp INTEGER NOT NULL,
                latitude REAL NOT NULL,
                longitude REAL NOT NULL,
                altitude REAL,
                accuracy REAL,
                altitude_accuracy REAL,
                heading REAL,
                speed REAL,
              );
        """
        executeSQL(createTableSQL, errorMessage: "Error creating ride_data table")
    }
    
    // MARK: - Helper Methods
    private func executeSQL(_ sql: String, errorMessage: String) {
        if sqlite3_exec(db, sql, nil, nil, nil) != SQLITE_OK {
            let errmsg = String(cString: sqlite3_errmsg(db)!)
            print("\(errorMessage): \(errmsg)")
        }
    }
    
    private func prepareStatement(_ sql: String) -> OpaquePointer? {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
            let errmsg = String(cString: sqlite3_errmsg(db)!)
            print("Error preparing statement: \(errmsg)")
            return nil
        }
        return statement
    }
    
    // MARK: - Workout Operations
    func insertRideDataPoints(rideDataPoints: [RideData]) throws {
        try insertRideDataPoints(db: self.db, rideDataPoints: rideDataPoints)
    }
    
    private func insertRideDataPoints(db: OpaquePointer?, rideDataPoints: [RideData]) throws {
        guard !rideDataPoints.isEmpty else { return }
        
        // Build placeholders for batch insert
        // Each row has 10 columns → "(?, ?, ?, ?, ?, ?, ?, ?, ?, ?)"
        let placeholders = Array(repeating: "(?, ?, ?, ?, ?, ?, ?, ?, ?, ?)", count: rideDataPoints.count)
            .joined(separator: ",")
        
        let sql = """
            INSERT INTO ride_data
            (id, ride_id, timestamp, latitude, longitude, altitude, accuracy, altitude_accuracy, heading, speed)
            VALUES \(placeholders);
        """
        
        var statement: OpaquePointer?
        
        if sqlite3_prepare_v2(db, sql, -1, &statement, nil) != SQLITE_OK {
            throw NSError(domain: "SQLiteManager", code: 1000, userInfo: [
                NSLocalizedDescriptionKey: "Failed to prepare batch insert"
            ])
        }
        
        defer {
            sqlite3_finalize(statement)
        }
        
        // Bind all values sequentially
        var index: Int32 = 1
        for point in rideDataPoints {
            sqlite3_bind_text(statement, index, (point.id as NSString).utf8String, -1, nil); index += 1
            sqlite3_bind_text(statement, index, (point.ride_id as NSString).utf8String, -1, nil); index += 1
            sqlite3_bind_int(statement, index, Int32(point.timestamp)); index += 1
            sqlite3_bind_double(statement, index, point.latitude); index += 1
            sqlite3_bind_double(statement, index, point.longitude); index += 1
            sqlite3_bind_double(statement, index, point.altitude); index += 1
            sqlite3_bind_double(statement, index, point.accuracy); index += 1
            sqlite3_bind_double(statement, index, point.altitude_accuracy); index += 1
            sqlite3_bind_double(statement, index, point.heading); index += 1
            sqlite3_bind_double(statement, index, point.speed); index += 1
        }
        
        if sqlite3_step(statement) != SQLITE_DONE {
            throw NSError(domain: "SQLiteManager", code: 1002, userInfo: [
                NSLocalizedDescriptionKey: "Failed to execute batch insert"
            ])
        }
    }
    
    
    func deleteRideData(rideId: String) throws {
        let sql = "DELETE FROM ride_data WHERE ride_id = ?;"
        guard let statement = prepareStatement(sql) else {
            throw DatabaseError.preparationFailed
        }
        
        sqlite3_bind_text(statement, 1, (rideId as NSString).utf8String, -1, nil)
        
        if sqlite3_step(statement) != SQLITE_DONE {
            sqlite3_finalize(statement)
            throw DatabaseError.executionFailed
        }
        
        sqlite3_finalize(statement)
    }
}
