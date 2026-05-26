import Foundation

enum UnitSystem: String {
    case metric = "metric"
    case imperial = "imperial"
}

struct UnitConverter {
    
    // MARK: - Distance
    
    /// Formats a distance in meters to a readable string based on the unit system.
    /// E.g. "1.5 km" / "120 m" or "0.9 mi" / "394 ft".
    static func formatDistance(_ distanceMeters: Double, system: UnitSystem, addUnitSuffix: Bool = true) -> String {
        switch system {
        case .metric:
            if distanceMeters >= 1000 {
                let km = distanceMeters / 1000.0
                return addUnitSuffix ? String(format: "%.1f km", km) : String(format: "%.1f", km)
            } else {
                return addUnitSuffix ? String(format: "%.0f m", distanceMeters) : String(format: "%.0f", distanceMeters)
            }
        case .imperial:
            let distanceMiles = distanceMeters * 0.000621371
            if distanceMiles >= 0.1 {
                return addUnitSuffix ? String(format: "%.1f mi", distanceMiles) : String(format: "%.1f", distanceMiles)
            } else {
                let feet = distanceMeters * 3.28084
                return addUnitSuffix ? String(format: "%.0f ft", feet) : String(format: "%.0f", feet)
            }
        }
    }

    /// Converts a distance in meters to the primary long-distance unit value (km or mi)
    static func distanceValue(_ distanceMeters: Double, system: UnitSystem) -> Double {
        switch system {
        case .metric:
            return distanceMeters / 1000.0
        case .imperial:
            return distanceMeters * 0.000621371
        }
    }

    /// Returns the primary long-distance unit label (e.g. "km" or "mi")
    static func distanceUnitLabel(system: UnitSystem) -> String {
        switch system {
        case .metric: return "km"
        case .imperial: return "mi"
        }
    }

    /// Returns the active distance unit label (e.g. "km" vs "m") based on actual distance dynamically
    static func dynamicDistanceUnitLabel(_ distanceMeters: Double, system: UnitSystem, useKmOrMile: Bool = false) -> String {
        switch system {
        case .metric:
            if (useKmOrMile) {
                return "km"
            }
            return distanceMeters >= 1000 ? "km" : "m"
        case .imperial:
            let distanceMiles = distanceMeters * 0.000621371
            if (useKmOrMile) {
                return "mi"
            }
            return distanceMiles >= 0.1 ? "mi" : "ft"
        }
    }

    // MARK: - Speed
    
    static func formatSpeed(_ speedMps: Double, system: UnitSystem, addUnitSuffix: Bool = true) -> String {
        switch system {
        case .metric:
            let kmh = speedMps * 3.6
            return addUnitSuffix ? String(format: "%.1f km/h", kmh) : String(format: "%.1f", kmh)
        case .imperial:
            let mph = speedMps * 2.23694
            return addUnitSuffix ? String(format: "%.1f mph", mph) : String(format: "%.1f", mph)
        }
    }
    
    /// Converts speed in meters/second to the primary speed unit value (km/h or mph)
    static func speedValue(_ speedMps: Double, system: UnitSystem) -> Double {
        switch system {
        case .metric:
            return speedMps * 3.6
        case .imperial:
            return speedMps * 2.23694
        }
    }

    /// Returns the primary speed unit label (e.g. "km/h" or "mph")
    static func speedUnitLabel(system: UnitSystem) -> String {
        switch system {
        case .metric: return "km/h"
        case .imperial: return "mph"
        }
    }

    // MARK: - Elevation
    
    static func formatElevation(_ elevationMeters: Double, system: UnitSystem, addUnitSuffix: Bool = true) -> String {
        switch system {
        case .metric:
            return addUnitSuffix ? String(format: "%.0f m", elevationMeters) : String(format: "%.0f", elevationMeters)
        case .imperial:
            let feet = elevationMeters * 3.28084
            return addUnitSuffix ? String(format: "%.0f ft", feet) : String(format: "%.0f", feet)
        }
    }
    
    /// Converts elevation in meters to the primary elevation unit value (m or ft)
    static func elevationValue(_ elevationMeters: Double, system: UnitSystem) -> Double {
        switch system {
        case .metric:
            return elevationMeters
        case .imperial:
            return elevationMeters * 3.28084
        }
    }

    /// Returns the primary elevation unit label (e.g. "m" or "ft")
    static func elevationUnitLabel(system: UnitSystem) -> String {
        switch system {
        case .metric: return "m"
        case .imperial: return "ft"
        }
    }
    
    // MARK: Time
    static func formatTimeFromMilliseconds(milliseconds: TimeInterval, show_text_symbols :Bool = true) -> String {
        let totalSeconds: Int = Int(milliseconds / 1000)
        let hours: Int = totalSeconds / 3600
        let minutes: Int = (totalSeconds % 3600) / 60
        let seconds: Int = totalSeconds.remainderReportingOverflow(dividingBy: 60).partialValue
        if (show_text_symbols) {
            return "\(hours)h:\(String(format: "%02d", minutes))min:\(String(format: "%02d", seconds))s"
        }
        return "\(hours):\(String(format: "%02d", minutes)):\(String(format: "%02d", seconds))"
    }
}
