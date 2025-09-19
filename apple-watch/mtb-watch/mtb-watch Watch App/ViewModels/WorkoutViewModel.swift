import Foundation
import SwiftUI

@MainActor
class WorkoutViewModel: ObservableObject {
    @Published private(set) var workout = Workout()
    @Published private var timer: Timer?
    
    var statusText: String {
        workout.isActive ? "Active" : "Paused"
    }
    
    var startButtonText: String {
        workout.isActive ? "Pause" : "Start"
    }
    
    var statusColor: Color {
        workout.isActive ? .green : .orange
    }
    
    func toggleWorkout() {
        if workout.isActive {
            pauseWorkout()
        } else {
            startWorkout()
        }
    }
    
    private func startWorkout() {
        workout.isActive = true
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            Task { @MainActor in
                self.workout.duration += 1
                self.workout.calories = self.workout.duration / 10
            }
        }
    }
    
    private func pauseWorkout() {
        workout.isActive = false
        timer?.invalidate()
        timer = nil
    }
    
    func resetWorkout() {
        pauseWorkout()
        workout.duration = 0
        workout.calories = 0
    }
}