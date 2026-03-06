//
//  ContentView.swift
//  mtb-rider Watch App
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var workoutManager: WorkoutManager

    var body: some View {
        VStack {
            if workoutManager.selectedWorkout == nil {
                Button(action: {
                    workoutManager.selectedWorkout = .cycling
                }) {
                    VStack {
                        Image(systemName: "bicycle")
                            .font(.largeTitle)
                            .padding(.bottom, 4)
                        Text("Start Ride")
                            .font(.headline)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.green.opacity(0.8))
                    .cornerRadius(20)
                }
                .buttonStyle(PlainButtonStyle())
                .padding()
            } else {
                SessionPagingView()
            }
        }
        .onAppear {
            workoutManager.requestAuthorization()
        }
        .sheet(isPresented: $workoutManager.showingSummaryView) {
            SummaryView()
        }
    }
}

// MARK: - Summary View
struct SummaryView: View {
    @EnvironmentObject var workoutManager: WorkoutManager
    @Environment(\.dismiss) var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text("Ride Summary")
                    .font(.title2)
                    .bold()

                SummaryMetricView(title: "Total Distance", value: Measurement(value: workoutManager.distance / 1000, unit: UnitLength.kilometers).formatted(.measurement(width: .abbreviated, usage: .road)))

                SummaryMetricView(title: "Avg Heart Rate", value: workoutManager.averageHeartRate.formatted(.number.precision(.fractionLength(0))) + " bpm")
                
                SummaryMetricView(title: "Active Energy", value: Measurement(value: workoutManager.activeEnergy, unit: UnitEnergy.kilocalories).formatted(.measurement(width: .abbreviated, usage: .workout)))

                Button("Done") {
                    dismiss()
                }
                .padding(.top)
            }
            .scenePadding()
        }
        .navigationTitle("Summary")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct SummaryMetricView: View {
    var title: String
    var value: String

    var body: some View {
        VStack(alignment: .leading) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline)
        }
    }
}
