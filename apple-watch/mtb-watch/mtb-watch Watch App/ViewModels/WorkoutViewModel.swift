import Foundation
import SwiftUI

@MainActor
class WorkoutViewModel: ObservableObject {
    @Published private(set) var workout = Workout()
    @Published private var timer: Timer?

    // Integration with location recording
    private let recordingManager: RecordingManager

    init(locationManager: LocationManager) {
        self.recordingManager = RecordingManager(locationManager: locationManager)
    }
    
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
        
        // Start location recording when workout begins
        let result = recordingManager.initializeRecording()
        print("🏃‍♂️ Workout started with location recording: \(result)")
        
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
        
        // Pause location recording when workout is paused
        let result = recordingManager.stopRecording()
        print("⏸️ Workout paused, location recording: \(result)")
    }
    

    func endWorkout() {
        workout.isActive = false
        timer?.invalidate()
        timer = nil
        
        // Stop location recording when workout ends
        let result = recordingManager.stopRecording()
        print("🏁 Workout ended, location recording: \(result)")
    }
    
    // Additional methods to give more control over location recording
    func startLocationRecording() -> String {
        return recordingManager.initializeRecording()
    }
    
    func stopLocationRecording() -> String {
        return recordingManager.stopRecording()
    }
    
    // Access to location recording error messages
    var locationError: String? {
        recordingManager.errorMessage
    }
    
    // Additional methods expected by the view
    func toggleWorkout() {
        if workout.isActive {
            pauseWorkout()
        } else {
            startWorkout()
        }
    }
    
    func resetWorkout() {
        endWorkout()
        workout = Workout() // Reset to initial state
    }
    
    var startButtonText: String {
        workout.isActive ? "Pause" : "Start"
    }
}
