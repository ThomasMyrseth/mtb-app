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

struct HeartRateDataPoint: Identifiable {
    let id: String
    let time: Date
    let heartRate: Double // bpm
}

enum ChartDisplayMode: String, CaseIterable, Identifiable {
    case all = "All"
    case speed = "Speed"
    case altitude = "Altitude"
    case heartRate = "HR"
    var id: String { self.rawValue }
}

struct RideChart: View {
    let rideData: [RideData]
    let speedData: [SpeedDataPoint]
    let altitudeData: [AltitudeDataPoint]
    let heartRateData: [HeartRateDataPoint]
    @State private var displayMode: ChartDisplayMode = .all
    
    @AppStorage("unitSystem") private var unitSystemStr: String = UnitSystem.metric.rawValue
    private var unitSystem: UnitSystem {
        UnitSystem(rawValue: unitSystemStr) ?? .metric
    }
    
    init(rideData: [RideData]) {
        self.rideData = rideData
        let data = convertRideIntoChartData(rideData: rideData)
        self.speedData = data.0
        self.altitudeData = data.1
        self.heartRateData = data.2
    }
    
    var availableModes: [ChartDisplayMode] {
        ChartDisplayMode.allCases.filter { mode in
            mode != .heartRate || !heartRateData.isEmpty
        }
    }
        
    var body: some View {
        let startTime = rideData
            .map { $0.timestamp }
            .min() ?? Date()
            
        let altitudeLabel = "Altitude (\(UnitConverter.elevationUnitLabel(system: unitSystem)))"
        let speedLabel = "Speed (\(UnitConverter.speedUnitLabel(system: unitSystem)))"

        VStack(spacing: 20) {
            Picker("Chart Display", selection: $displayMode) {
                ForEach(availableModes) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            
            if displayMode == .altitude || displayMode == .all {
                VStack(alignment: .leading) {
                    Text(altitudeLabel)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        
                    Chart {
                        ForEach(altitudeData) { point in
                            LineMark(
                                x: .value("Time (minutes)", point.time.timeIntervalSince(startTime) / 60.0),
                                y: .value("Altitude", UnitConverter.elevationValue(point.altitude, system: unitSystem))
                            )
                            .symbol(.circle)
                            .foregroundStyle(AppColors.accentSecondary)
                        }
                    }
                    .chartXAxis {
                        AxisMarks(position: .bottom)
                    }
                    .chartYAxis {
                        AxisMarks(position: .leading)
                    }
                    .frame(height: displayMode == .all ? 120 : 300)
                }
            }

            if displayMode == .speed || displayMode == .all {
                VStack(alignment: .leading) {
                    Text(speedLabel)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        
                    Chart {
                        ForEach(speedData) { point in
                            LineMark(
                                x: .value("Time (minutes)", point.time.timeIntervalSince(startTime) / 60.0),
                                y: .value("Speed", UnitConverter.speedValue(point.speed, system: unitSystem))
                            )
                            .symbol(.square)
                            .foregroundStyle(AppColors.accentPrimary)
                        }
                    }
                    .chartXAxis {
                        AxisMarks(position: .bottom)
                    }
                    .chartYAxis {
                        AxisMarks(position: .leading)
                    }
                    .frame(height: displayMode == .all ? 120 : 300)
                }
            }

            if (displayMode == .heartRate || displayMode == .all) && !heartRateData.isEmpty {
                VStack(alignment: .leading) {
                    Text("Heart Rate (bpm)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        
                    Chart {
                        ForEach(heartRateData) { point in
                            LineMark(
                                x: .value("Time (minutes)", point.time.timeIntervalSince(startTime) / 60.0),
                                y: .value("Heart Rate", point.heartRate)
                            )
                            .symbol(.cross)
                            .foregroundStyle(.red)
                        }
                    }
                    .chartXAxis {
                        AxisMarks(position: .bottom)
                    }
                    .chartYAxis {
                        AxisMarks(position: .leading)
                    }
                    .frame(height: displayMode == .all ? 120 : 300)
                }
            }
        }
        .padding()
    }
}


func convertRideIntoChartData(rideData: [RideData]) -> ([SpeedDataPoint], [AltitudeDataPoint], [HeartRateDataPoint]) {

    
    var speedPoints :[SpeedDataPoint] = []
    var altitudePoints :[AltitudeDataPoint] = []
    var heartRatePoints :[HeartRateDataPoint] = []
    
    for rd in rideData {
        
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
        
        if let hr = rd.heartRate, hr > 0 {
            let heartRateDataPoint = HeartRateDataPoint(
                id: rd.id.uuidString,
                time: rd.timestamp,
                heartRate: hr
            )
            heartRatePoints.append(heartRateDataPoint)
        }
    }


    return (speedPoints, altitudePoints, heartRatePoints)
}
