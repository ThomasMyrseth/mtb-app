import Foundation
import SwiftUI

@MainActor
class WorkoutViewModel: ObservableObject {
    @Published private(set) var workout = Workout()
    @Published private var timer: Timer?
    
    // Integration with location recording
    private let recordingManager = RecordingManager()
    
    var statusText: String {
        workout.status
    }
    
    var statusColor: Color {
        workout.isActive ? .green : .orange
    }
    
    // Expose location recording status
    var isRecordingLocation: Bool {
        recordingManager.isRecording
    }
    
    var recordingStatus: String {
        recordingManager.recordingStatus
    }

    
    func startWorkout() {
        workout.isActive = true
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            Task { @MainActor in
                self.workout.duration += 1
                self.workout.calories = self.workout.duration / 10
            }
        }
    }
    
    func pauseWorkout() {
        workout.isActive = false
        timer?.invalidate()
        timer = nil
    }
    

    func endWorkout() {
        workout.isActive = false
        timer?.invalidate()
        timer=nil
    }
}
