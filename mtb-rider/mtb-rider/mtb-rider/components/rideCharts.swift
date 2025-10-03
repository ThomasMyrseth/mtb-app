//
//  rideCharts.swift
//  mtb-rider
//
//  Created by Thomas Myrseth on 03/10/2025.
//

import SwiftUI
import Charts

struct SpeedDataPoint: Identifiable {
    let id: String
    let time: Date
    let speed: Double // m/s
}

struct AltitudeDataPoint: Identifiable {
    let id: String
    let time: Date
    let altitude: Double // m
}

struct RideChart: View {
    let rideData: [RideData]
    let speedData: [SpeedDataPoint]
    let altitudeData: [AltitudeDataPoint]

    init(rideData: [RideData]) {
        self.rideData = rideData
        (self.speedData, self.altitudeData) = convertRideIntoChartData(rideData: rideData)
    }
        
        
    var body: some View {
        let startTime = rideData
            .map { Date(timeIntervalSince1970: $0.timestamp) }
            .min() ?? Date()

        Chart {
            // Altitude line
            ForEach(altitudeData) { point in
                LineMark(
                    x: .value("Time (minutes)", point.time.timeIntervalSince(startTime) / 60.0),
                    y: .value("Altitude (meters)", point.altitude)
                )
                .foregroundStyle(.blue)
            }

            // Speed line
            ForEach(speedData) { point in
                LineMark(
                    x: .value("Time (minutes)", point.time.timeIntervalSince(startTime) / 60.0),
                    y: .value("Speed (km/h)", point.speed * 3.6) // m/s → km/h
                )
                .foregroundStyle(.red)
            }
        }
        .chartXAxis {
            AxisMarks(position: .bottom)
        }
        .frame(height: 300)
        .padding()
    }
}


func convertRideIntoChartData(rideData: [RideData]) -> ([SpeedDataPoint], [AltitudeDataPoint]) {
    
    let speedPoints = rideData.map { rd in
        SpeedDataPoint(
            id: rd.id,
            time: Date(timeIntervalSince1970: rd.timestamp),
            speed: rd.speed ?? -1
        )
    }
    
    let altitudePoints = rideData.map { rd in
        AltitudeDataPoint(
            id: rd.id,
            time: Date(timeIntervalSince1970: rd.timestamp),
            altitude: rd.altitude ?? -1
        )
    }
    
    return (speedPoints, altitudePoints)
}
