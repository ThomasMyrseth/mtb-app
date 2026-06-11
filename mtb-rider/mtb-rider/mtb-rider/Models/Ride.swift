import Foundation


struct UnmappedLap: Codable, Identifiable {
    let id: UUID = UUID()
    let lap: Int
    let coordinates: [[Double]]

    enum CodingKeys: String, CodingKey {
        case lap
        case coordinates
    }
}


struct Ride: Codable, Identifiable {
    let id: String
    let startTime: Date?
    var endTime: Date?
    var title: String
    var description: String?
    var totalDistance: Double
    var status: RideStatus?
    var synced: Bool?
    var images: [String]
    var isPublic: Bool
    var topSpeed: Double?
    var likes: Int
    var totalAirtime: Double?
    var timeRidingDown: Double?
    var timeRidingUp: Double?
    var movingTime: Double?
    var stillTime: Double?
    var averageHeartRate: Double?
    var activeEnergyBurned: Double?
    var maxHeartRate: Double?
    var isBikeparkMode: Bool?
    var laps: Int?
    var unmappedLaps: [UnmappedLap]?
    var bikeId: UUID?
    var bikeName: String?

    enum CodingKeys: String, CodingKey {
        case id
        case startTime = "started_at"
        case endTime = "ended_at"
        case title
        case description
        case totalDistance = "distance"
        case status
        case synced
        case images = "imageUrls"
        case isPublic = "is_public"
        case topSpeed = "top_speed"
        case likes
        case totalAirtime = "total_airtime"
        case timeRidingDown = "time_riding_down"
        case timeRidingUp = "time_riding_up"
        case movingTime = "moving_time"
        case stillTime = "still_time"
        case averageHeartRate = "average_heart_rate"
        case activeEnergyBurned = "active_energy_burned"
        case maxHeartRate = "max_heart_rate"
        case isBikeparkMode = "is_bikepark_mode"
        case laps
        case unmappedLaps = "unmapped_laps"
        case bikeId = "bike_id"
        case bikeName = "bike_name"
    }

    // Custom decoder to handle null images
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        id = try container.decode(String.self, forKey: .id)
        startTime = try container.decodeIfPresent(Date.self, forKey: .startTime)
        endTime = try container.decodeIfPresent(Date.self, forKey: .endTime)
        title = try container.decode(String.self, forKey: .title)
        description = try container.decodeIfPresent(String.self, forKey: .description)
        totalDistance = try container.decode(Double.self, forKey: .totalDistance)
        status = try container.decodeIfPresent(RideStatus.self, forKey: .status)
        synced = try container.decodeIfPresent(Bool.self, forKey: .synced)
        isPublic = try container.decode(Bool.self, forKey: .isPublic)
        topSpeed = try container.decodeIfPresent(Double.self, forKey: .topSpeed)
        likes = try container.decode(Int.self, forKey: .likes)
        totalAirtime = try container.decodeIfPresent(Double.self, forKey: .totalAirtime)
        timeRidingDown = try container.decodeIfPresent(Double.self, forKey: .timeRidingDown)
        timeRidingUp = try container.decodeIfPresent(Double.self, forKey: .timeRidingUp)
        movingTime = try container.decodeIfPresent(Double.self, forKey: .movingTime)
        stillTime = try container.decodeIfPresent(Double.self, forKey: .stillTime)
        averageHeartRate = try container.decodeIfPresent(Double.self, forKey: .averageHeartRate)
        activeEnergyBurned = try container.decodeIfPresent(Double.self, forKey: .activeEnergyBurned)
        maxHeartRate = try container.decodeIfPresent(Double.self, forKey: .maxHeartRate)
        isBikeparkMode = try container.decodeIfPresent(Bool.self, forKey: .isBikeparkMode)
        laps = try container.decodeIfPresent(Int.self, forKey: .laps)
        unmappedLaps = try container.decodeIfPresent([UnmappedLap].self, forKey: .unmappedLaps)
        if let bikeIdString = try? container.decodeIfPresent(String.self, forKey: .bikeId) {
            bikeId = UUID(uuidString: bikeIdString)
        } else {
            bikeId = try container.decodeIfPresent(UUID.self, forKey: .bikeId)
        }
        bikeName = try container.decodeIfPresent(String.self, forKey: .bikeName)
        
        // Handle images - could be null, string, or array
        if let imagesArray = try? container.decodeIfPresent([String].self, forKey: .images) {
            images = imagesArray
        } else if let imagesString = try? container.decodeIfPresent(String.self, forKey: .images),
                  let data = imagesString.data(using: .utf8),
                  let parsedImages = try? JSONSerialization.jsonObject(with: data) as? [String] {
            images = parsedImages
        } else {
            images = []
        }
    }

    init(id: String = UUID().uuidString,
            startTime: Date? = Date(),
            endTime: Date? = nil,
            title: String = "My Ride",
            description: String? = nil,
            totalDistance: Double = 0,
            status: RideStatus = .active,
            synced: Bool = false,
            images: [String] = [],
            isPublic: Bool = false,
            topSpeed: Double = -1,
            likes: Int = 0,
            totalAirtime: Double? = nil,
            timeRidingDown: Double? = nil,
            timeRidingUp: Double? = nil,
            movingTime: Double? = nil,
            stillTime: Double? = nil,
            averageHeartRate: Double? = nil,
            activeEnergyBurned: Double? = nil,
            maxHeartRate: Double? = nil,
            isBikeparkMode: Bool? = nil,
            laps: Int? = nil,
            bikeId: UUID? = nil,
            bikeName: String? = nil) {
        self.id = id
        self.startTime = startTime
        self.endTime = endTime
        self.title = title
        self.description = description
        self.totalDistance = totalDistance
        self.status = status
        self.synced = synced
        self.images = images
        self.isPublic = isPublic
        self.topSpeed = topSpeed
        self.likes = likes
        self.totalAirtime = totalAirtime
        self.timeRidingDown = timeRidingDown
        self.timeRidingUp = timeRidingUp
        self.movingTime = movingTime
        self.stillTime = stillTime
        self.averageHeartRate = averageHeartRate
        self.activeEnergyBurned = activeEnergyBurned
        self.maxHeartRate = maxHeartRate
        self.isBikeparkMode = isBikeparkMode
        self.laps = laps
        self.bikeId = bikeId
        self.bikeName = bikeName
    }
}

enum RideStatus: String, Codable, CaseIterable {
    case active = "active"
    case completed = "completed"
    case paused = "paused"
}

extension Ride {
    var formattedDistance: String {
        let systemStr = UserDefaults.standard.string(forKey: "unitSystem") ?? UnitSystem.metric.rawValue
        let system = UnitSystem(rawValue: systemStr) ?? .metric
        return UnitConverter.formatDistance(totalDistance, system: system)
    }

    var totalDuration: TimeInterval {
        if isBikeparkMode == true, let timeRidingDown = timeRidingDown {
            return timeRidingDown
        }
        guard let startTime = startTime, let endTime = endTime else { return 0 }
        return endTime.timeIntervalSince(startTime)
    }
    
    var formattedDuration: String {
        let hours = Int(totalDuration) / 3600
        let minutes = Int(totalDuration) % 3600 / 60
        let seconds = Int(totalDuration) % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }
    
    // Formatted properties for new stats
    var formattedAirtime: String? {
        guard let totalAirtime = totalAirtime, totalAirtime > 0 else { return nil }
        return String(format: "%.1fs", totalAirtime)
    }
    
    var formattedAverageHeartRate: String? {
        guard let averageHeartRate = averageHeartRate, averageHeartRate > 0 else { return nil }
        return "\(Int(averageHeartRate)) bpm"
    }
    
    var formattedActiveEnergy: String? {
        guard let activeEnergyBurned = activeEnergyBurned, activeEnergyBurned > 0 else { return nil }
        return "\(Int(activeEnergyBurned)) kcal"
    }

    var formattedMovingSpeed: String? {
        guard let movingTime = movingTime, movingTime > 0 else { return nil }
        let speed = totalDistance / movingTime
        let systemStr = UserDefaults.standard.string(forKey: "unitSystem") ?? UnitSystem.metric.rawValue
        let system = UnitSystem(rawValue: systemStr) ?? .metric
        return UnitConverter.formatSpeed(speed, system: system)
    }

    var formattedAirtimePerKm: String? {
        guard let totalAirtime = totalAirtime, totalAirtime > 0, totalDistance > 0 else { return nil }
        let airtimePerKm = totalAirtime / (totalDistance / 1000)
        return String(format: "%.1fs/km", airtimePerKm)
    }

    var formattedMaxHeartRate: String? {
        guard let maxHeartRate = maxHeartRate, maxHeartRate > 0 else { return nil }
        return "\(Int(maxHeartRate)) bpm"
    }

    /// HR zone 1–5 derived from avg HR as a % of max HR.
    /// Uses recorded maxHR if available, otherwise estimates 190 bpm (conservative MTB rider).
    var hrZone: (zone: Int, label: String)? {
        guard let avgHR = averageHeartRate, avgHR > 0 else { return nil }
        let maxHR = maxHeartRate ?? 190.0
        let pct = avgHR / maxHR
        switch pct {
        case ..<0.60: return (1, "Recovery")
        case 0.60..<0.70: return (2, "Endurance")
        case 0.70..<0.80: return (3, "Aerobic")
        case 0.80..<0.90: return (4, "Threshold")
        default:          return (5, "Max Effort")
        }
    }

    var averageSpeed: Double {
        guard totalDuration > 0 else { return 0 }
        return totalDistance / totalDuration // m/s
    }

    var formattedAverageSpeed: String {
        let systemStr = UserDefaults.standard.string(forKey: "unitSystem") ?? UnitSystem.metric.rawValue
        let system = UnitSystem(rawValue: systemStr) ?? .metric
        return UnitConverter.formatSpeed(averageSpeed, system: system)
    }

    var formattedTopSpeed: String {
        guard let topSpeed = topSpeed, topSpeed > 0 else { return "N/A" }
        let systemStr = UserDefaults.standard.string(forKey: "unitSystem") ?? UnitSystem.metric.rawValue
        let system = UnitSystem(rawValue: systemStr) ?? .metric
        return UnitConverter.formatSpeed(topSpeed, system: system)
    }

    static let sample = Ride(
        startTime: Calendar.current.date(from: DateComponents(year: 2023, month: 10, day: 1, hour: 7, minute: 30))!,
        endTime: Calendar.current.date(from: DateComponents(year: 2023, month: 10, day: 1, hour: 9, minute: 45))!,

        title: "Morning Trail Ride",
        description: "Beautiful ride through the forest trails",
        totalDistance: 15420,
        status: .completed,
        isPublic: true
    )
}
