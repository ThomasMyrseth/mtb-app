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

enum ChartDisplayMode: String, CaseIterable, Identifiable {
    case both = "Both"
    case speed = "Speed"
    case altitude = "Altitude"
    var id: String { self.rawValue }
}

struct RideChart: View {
    let rideData: [RideData]
    let speedData: [SpeedDataPoint]
    let altitudeData: [AltitudeDataPoint]
    
    @AppStorage("unitSystem") private var unitSystemStr: String = UnitSystem.metric.rawValue
    private var unitSystem: UnitSystem {
        UnitSystem(rawValue: unitSystemStr) ?? .metric
    }

    @State private var displayMode: ChartDisplayMode = .both

    init(rideData: [RideData]) {
        self.rideData = rideData
        let data = convertRideIntoChartData(rideData: rideData)
        self.speedData = data.0
        self.altitudeData = data.1
    }
        
    var body: some View {
        let startTime = rideData
            .map { $0.timestamp }
            .min() ?? Date()
            
        let altitudeLabel = "Altitude (\(UnitConverter.elevationUnitLabel(system: unitSystem)))"
        let speedLabel = "Speed (\(UnitConverter.speedUnitLabel(system: unitSystem)))"

        VStack(spacing: 20) {
            Picker("Chart Display", selection: $displayMode) {
                ForEach(ChartDisplayMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            if displayMode == .altitude || displayMode == .both {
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
                    .frame(height: displayMode == .both ? 150 : 300)
                }
            }

            if displayMode == .speed || displayMode == .both {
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
                    .frame(height: displayMode == .both ? 150 : 300)
                }
            }
        }
        .padding()
    }
}


func convertRideIntoChartData(rideData: [RideData]) -> ([SpeedDataPoint], [AltitudeDataPoint]) {

    
    var speedPoints :[SpeedDataPoint] = []
    var altitudePoints :[AltitudeDataPoint] = []
    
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
    }


    return (speedPoints, altitudePoints)
}
