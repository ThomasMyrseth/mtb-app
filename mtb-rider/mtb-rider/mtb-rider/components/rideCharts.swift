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
            .map { $0.timestamp }
            .min() ?? Date()

        Chart {
            // Altitude line
            ForEach(altitudeData) { point in
                LineMark(
                    x: .value("Time (minutes)", point.time.timeIntervalSince(startTime) / 60.0),
                    y: .value("Altitude", point.altitude)
                )
                .foregroundStyle(.blue)
                .symbol(.circle)
            }
            .foregroundStyle(by: .value("Metric", "Altitude (m)"))

            // Speed line
            ForEach(speedData) { point in
                LineMark(
                    x: .value("Time (minutes)", point.time.timeIntervalSince(startTime) / 60.0),
                    y: .value("Speed", point.speed * 3.6) // m/s → km/h
                )
                .foregroundStyle(.green)
                .symbol(.square)
            }
            .foregroundStyle(by: .value("Metric", "Speed (km/h)"))
        }
        .chartXAxis {
            AxisMarks(position: .bottom)
        }
        .chartYAxis {
            AxisMarks(position: .leading)
        }
        .frame(height: 300)
        .padding()
    }
}


func convertRideIntoChartData(rideData: [RideData]) -> ([SpeedDataPoint], [AltitudeDataPoint]) {

    
    var speedPoints :[SpeedDataPoint] = []
    var altitudePoints :[AltitudeDataPoint] = []
    
    for rd in rideData {
        
        print(rd)
        
        guard rd.speed >= 0 else { print("recieved negative speed"); continue }
        
        let speedDataPoint = SpeedDataPoint(
            id: rd.id.uuidString,
            time: rd.timestamp,
            speed: rd.speed
        )
        
        let altitudeDataPoint = AltitudeDataPoint(
            id: rd.id.uuidString,
            time: rd.timestamp,
            altitude: rd.altitude
        )
        
        speedPoints.append(speedDataPoint)
        altitudePoints.append(altitudeDataPoint)
    }
    

    
    print("charting: \(rideData.count) points")
    print("Speedpoint: \(speedPoints)")
    print("altitude point; \(altitudePoints)")


    return (speedPoints, altitudePoints)
}
