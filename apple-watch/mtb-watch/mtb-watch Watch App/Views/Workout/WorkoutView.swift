import SwiftUI

struct WorkoutView: View {
    @EnvironmentObject var locationManager: LocationManager
    @State private var viewModel: WorkoutViewModel?
    
    var body: some View {
        Group {
            if let viewModel = viewModel {
                VStack(spacing: 12) {
                    Text("Workout")
                        .font(.headline)
                        .foregroundColor(.red)

                    VStack(spacing: 8) {
                        Text(viewModel.workout.durationText)
                            .font(.title)
                            .fontWeight(.bold)
                            .monospacedDigit()

                        Text(viewModel.statusText)
                            .font(.caption)
                            .foregroundColor(viewModel.statusColor)
                    }

                    HStack(spacing: 15) {
                        VStack {
                            Text("\(viewModel.workout.heartRate)")
                                .font(.title3)
                                .fontWeight(.semibold)
                            Text("BPM")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }

                        VStack {
                            Text("\(viewModel.workout.calories)")
                                .font(.title3)
                                .fontWeight(.semibold)
                            Text("CAL")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }

                    HStack(spacing: 20) {
                        Button(viewModel.startButtonText) {
                            viewModel.toggleWorkout()
                        }
                        .frame(width: 60, height: 30)
                        .background(viewModel.workout.isActive ? .orange : .green)
                        .foregroundColor(.white)
                        .cornerRadius(15)
                        .font(.caption)

                        Button("End") {
                            viewModel.endWorkout()
                        }
                        .frame(width: 50, height: 30)
                        .background(.red)
                        .foregroundColor(.white)
                        .cornerRadius(15)
                        .font(.caption)
                    }
                }
                .padding()
            } else {
                Text("Loading...")
            }
        }
        .onAppear {
            if viewModel == nil {
                viewModel = WorkoutViewModel(locationManager: locationManager)
            }
        }
    }
}

#Preview {
    WorkoutView()
        .environmentObject(LocationManager())
}
