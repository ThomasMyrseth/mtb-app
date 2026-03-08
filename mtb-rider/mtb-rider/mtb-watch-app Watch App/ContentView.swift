//
//  ContentView.swift
//  mtb-rider Watch App
//

import SwiftUI
import HealthKit
struct ContentView: View {
    @EnvironmentObject var workoutManager: WorkoutManager
    @State private var isBikeparkMode = false

    var body: some View {
        VStack {
            if !workoutManager.hasCompletedAuthCheck {
                ProgressView("Checking Permissions...")
            } else if !workoutManager.isHealthKitAuthorized || !WatchLocationManager.shared.hasAlwaysPermission {
                WatchPermissionView()
            } else if workoutManager.selectedWorkout == nil {
                VStack(spacing: 16) {
                    Toggle(isOn: $isBikeparkMode) {
                        Text("Bikepark Mode")
                            .font(.headline)
                    }
                    .tint(.green)
                    .padding(.horizontal)
                    
                    Button(action: {
                        workoutManager.isBikeparkMode = isBikeparkMode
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
                    .padding(.horizontal)
                }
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
                
                Text("Please go to your Profile Page on your iPhone to share your ride!")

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

// MARK: - Permission View
struct WatchPermissionView: View {
    @EnvironmentObject var workoutManager: WorkoutManager
    @ObservedObject var locationManager = WatchLocationManager.shared

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if !workoutManager.isHealthKitAuthorized {
                    VStack {
                        Image(systemName: "heart.slash")
                            .font(.title)
                            .foregroundColor(.red)
                        Text("Health Access Required")
                            .font(.headline)
                            .multilineTextAlignment(.center)
                        Text("Please allow Health access in the Apple Health app on your iPhone.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding()
                    .background(Color.red.opacity(0.2))
                    .cornerRadius(12)
                    
                    Button("Grant Health") {
                        workoutManager.requestAuthorization()
                    }
                    .buttonStyle(.borderedProminent)
                }
                
                if !locationManager.hasAlwaysPermission {
                    if !locationManager.hasWhenInUsePermission {
                        VStack {
                            Image(systemName: "location.slash")
                                .font(.title)
                                .foregroundColor(.orange)
                            Text("Location Access Required")
                                .font(.headline)
                                .multilineTextAlignment(.center)
                            Text("Please grant 'When in Use' location permission.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding()
                        .background(Color.orange.opacity(0.2))
                        .cornerRadius(12)
                        
                        Button("Request When In Use") {
                            locationManager.requestWhenInUsePermission()
                        }
                        .buttonStyle(.borderedProminent)
                    } else {
                        VStack {
                            Image(systemName: "location.fill")
                                .font(.title)
                                .foregroundColor(.yellow)
                            Text("Always Priority Required")
                                .font(.headline)
                                .multilineTextAlignment(.center)
                            Text("Please grant 'Always' location permission to track rides in background.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding()
                        .background(Color.yellow.opacity(0.2))
                        .cornerRadius(12)
                        
                        Button("Request Always") {
                            locationManager.requestAlwaysPermission()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
            }
            .padding(.horizontal)
        }
    }
}
