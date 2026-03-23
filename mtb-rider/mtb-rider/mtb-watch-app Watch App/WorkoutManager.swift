import Foundation
import HealthKit
import Combine
class WorkoutManager: NSObject, ObservableObject {
    @Published var selectedWorkout: HKWorkoutActivityType? {
        didSet {
            guard let selectedWorkout = selectedWorkout else { return }
            startWorkout(workoutType: selectedWorkout)
        }
    }

    @Published var showingSummaryView: Bool = false {
        didSet {
            if showingSummaryView == false {
                resetWorkout()
            }
        }
    }
    
    // Auth and Permission State
    @Published var hasCompletedAuthCheck: Bool = false
    @Published var isHealthKitAuthorized: Bool = false
    @Published var isLocationAuthorized: Bool = false

    let healthStore = HKHealthStore()
    var session: HKWorkoutSession?
    var builder: HKLiveWorkoutBuilder?
    var cancellables = Set<AnyCancellable>()

    override init() {
        super.init()
        setupWatchConnectivitySubscription()
    }

    private func setupWatchConnectivitySubscription() {
        WatchConnectivityManager.shared.rideActionSubject
            .receive(on: RunLoop.main)
            .sink { [weak self] actionDict in
                guard let self = self else { return }
                guard let action = actionDict["action"] as? String else { return }
                switch action {
                case "start":
                    if self.selectedWorkout == nil {
                        if let watchBikeparkMode = actionDict["isBikeparkMode"] as? Bool {
                            self.isBikeparkMode = watchBikeparkMode
                        }
                        self.selectedWorkout = .cycling
                        self.running = true
                    }
                case "pause":
                    if self.running {
                        self.pause(fromPhone: true)
                    }
                case "resume":
                    if !self.running && self.session != nil {
                        self.resume(fromPhone: true)
                    }
                case "end":
                    if self.session != nil && !self.showingSummaryView {
                        self.endWorkout(fromPhone: true)
                    }
                default:
                    break
                }
            }
            .store(in: &cancellables)
    }

    // MARK: - Workout Metrics
    @Published var averageHeartRate: Double = 0
    @Published var heartRate: Double = 0
    @Published var activeEnergy: Double = 0
    @Published var distance: Double = 0
    @Published var workout: HKWorkout?

    // MARK: - Workout State
    @Published var running = false
    @Published var isBikeparkMode = false

    func requestAuthorization() {
        WatchLocationManager.shared.requestWhenInUsePermission()
        
        let typesToShare: Set = [
            HKObjectType.workoutType(),
            HKQuantityType.quantityType(forIdentifier: .distanceCycling)!
        ]

        let typesToRead: Set = [
            HKQuantityType.quantityType(forIdentifier: .heartRate)!,
            HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned)!,
            HKQuantityType.quantityType(forIdentifier: .distanceCycling)!,
            HKObjectType.activitySummaryType()
        ]

        healthStore.requestAuthorization(toShare: typesToShare, read: typesToRead) { success, error in
            DispatchQueue.main.async {
                self.hasCompletedAuthCheck = true

                if let error = error {
                    self.isHealthKitAuthorized = false
                    print("⌚️ WorkoutManager: Failed to request HealthKit auth: \(error.localizedDescription)")
                    return
                }

                self.updateAuthorizationState()
            }
        }
    }
    
    func updateAuthorizationState() {
        let workoutStatus = healthStore.authorizationStatus(for: HKObjectType.workoutType())
        let distanceStatus = healthStore.authorizationStatus(
            for: HKObjectType.quantityType(forIdentifier: .distanceCycling)!
        )

        DispatchQueue.main.async {
            self.isHealthKitAuthorized =
                (workoutStatus == .sharingAuthorized) &&
                (distanceStatus == .sharingAuthorized)
        }
    }

    func startWorkout(workoutType: HKWorkoutActivityType) {
        print("starting workout")
        let configuration = HKWorkoutConfiguration()
        configuration.activityType = workoutType
        configuration.locationType = .outdoor

        do {
            session = try HKWorkoutSession(healthStore: healthStore, configuration: configuration)
            builder = session?.associatedWorkoutBuilder()
        } catch {
            print("error starting workout")
            return
        }

        builder?.dataSource = HKLiveWorkoutDataSource(healthStore: healthStore,
                                                      workoutConfiguration: configuration)

        session?.delegate = self
        builder?.delegate = self

        let startDate = Date()
        print("strarting collection")
        session?.startActivity(with: startDate)
        
        guard let builder = builder else {
            print("⌚️ WorkoutManager: Builder is nil, cannot begin collection")
            return
        }
        
        builder.beginCollection(withStart: startDate) { [weak self] (success, error) in
            if let error = error {
                print("⌚️ WorkoutManager: Failed to begin collection: \(error.localizedDescription)")
                DispatchQueue.main.async {
                    self?.running = false
                    self?.session = nil
                    self?.builder = nil
                    self?.selectedWorkout = nil
                }
            } else {
                print("⌚️ WorkoutManager: Successfully began collection")
            }
        }
        print("Done!")
    

        WatchConnectivityManager.shared.sendAction("start", payload: ["isBikeparkMode": isBikeparkMode])
    }

    // MARK: - Session State Control
    func togglePause() {
        if running == true {
            pause(fromPhone: false)
        } else {
            resume(fromPhone: false)
        }
    }

    func pause(fromPhone: Bool = false) {
        session?.pause()
        if !fromPhone {
            WatchConnectivityManager.shared.sendAction("pause")
        }
    }

    func resume(fromPhone: Bool = false) {
        session?.resume()
        if !fromPhone {
            WatchConnectivityManager.shared.sendAction("resume")
        }
    }

    func endWorkout(fromPhone: Bool = false) {
        session?.end()
        showingSummaryView = true
        
        // Wait for builder to finish to get the full workout before sending metrics
        // We will send the summary and the trace in `builder?.finishWorkout`
    }

    // MARK: - Workout Metrics
    func updateForStatistics(_ statistics: HKStatistics?) {
        guard let statistics = statistics else { return }

        DispatchQueue.main.async {
            switch statistics.quantityType {
            case HKQuantityType.quantityType(forIdentifier: .heartRate):
                let heartRateUnit = HKUnit.count().unitDivided(by: HKUnit.minute())
                self.heartRate = statistics.mostRecentQuantity()?.doubleValue(for: heartRateUnit) ?? 0
                self.averageHeartRate = statistics.averageQuantity()?.doubleValue(for: heartRateUnit) ?? 0
            case HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned):
                let energyUnit = HKUnit.kilocalorie()
                self.activeEnergy = statistics.sumQuantity()?.doubleValue(for: energyUnit) ?? 0
            case HKQuantityType.quantityType(forIdentifier: .distanceCycling):
                let meterUnit = HKUnit.meter()
                self.distance = statistics.sumQuantity()?.doubleValue(for: meterUnit) ?? 0
            default:
                return
            }
        }
    }

    func resetWorkout() {
        selectedWorkout = nil
        builder = nil
        session = nil
        workout = nil
        activeEnergy = 0
        averageHeartRate = 0
        heartRate = 0
        distance = 0
        isBikeparkMode = false
    }

    // MARK: - Telemetry Extraction
    private func fetchAndSendHeartRateTrace(for workout: HKWorkout) {
        guard let heartRateType = HKObjectType.quantityType(forIdentifier: .heartRate) else { return }

        let predicate = HKQuery.predicateForSamples(withStart: workout.startDate, end: workout.endDate, options: .strictStartDate)
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)

        let query = HKSampleQuery(sampleType: heartRateType, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: [sortDescriptor]) { [weak self] (_, samples, error) in
            guard let self = self,
                  let quantitySamples = samples as? [HKQuantitySample],
                  error == nil else {
                print("Failed to fetch heart rate samples: \(String(describing: error))")
                return
            }

            let heartRateUnit = HKUnit.count().unitDivided(by: HKUnit.minute())
            var traceData: [[String: Any]] = []

            for sample in quantitySamples {
                traceData.append([
                    "timestamp": sample.startDate.timeIntervalSince1970,
                    "bpm": sample.quantity.doubleValue(for: heartRateUnit)
                ])
            }

            // Also send summary metrics along with the array payload
            let endRidePayload: [String: Any] = [
                "action": "end",
                "heartRate": self.averageHeartRate,
                "activeEnergy": self.activeEnergy,
                "distance": self.distance,
                "heartRateTrace": traceData
            ]

            // We use file transfer for full traces to avoid payload size limits for WCSession
            WatchConnectivityManager.shared.sendPayloadAsFile(endRidePayload)
        }

        healthStore.execute(query)
    }
}

// MARK: - HKWorkoutSessionDelegate
extension WorkoutManager: HKWorkoutSessionDelegate {
    func workoutSession(_ workoutSession: HKWorkoutSession, didChangeTo toState: HKWorkoutSessionState,
                        from fromState: HKWorkoutSessionState, date: Date) {
        DispatchQueue.main.async {
            self.running = toState == .running
        }

        if toState == .running {
            WatchLocationManager.shared.startTracking()
        } else if toState == .paused || toState == .ended || toState == .stopped {
            WatchLocationManager.shared.stopTracking()
        }

        if toState == .ended {
            builder?.endCollection(withEnd: date) { (success, error) in
                self.builder?.finishWorkout { [weak self] (workout, error) in
                    guard let self = self else { return }
                    DispatchQueue.main.async {
                        self.workout = workout
                    }
                    if let workout = workout {
                        self.fetchAndSendHeartRateTrace(for: workout)
                    }
                }
            }
        }
    }

    func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {
        print("⌚️ WorkoutManager: Session failed with error: \(error.localizedDescription)")
        DispatchQueue.main.async {
            self.running = false
            self.session = nil
            self.builder = nil
            self.selectedWorkout = nil
        }
    }
}

// MARK: - HKLiveWorkoutBuilderDelegate
extension WorkoutManager: HKLiveWorkoutBuilderDelegate {
    func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {
    }

    func workoutBuilder(_ workoutBuilder: HKLiveWorkoutBuilder, didCollectDataOf collectedTypes: Set<HKSampleType>) {
        for type in collectedTypes {
            guard let quantityType = type as? HKQuantityType else { return }
            let statistics = workoutBuilder.statistics(for: quantityType)
            updateForStatistics(statistics)
        }
    }
}

// MARK: - Watch GPS Tracking
import CoreLocation

class WatchLocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    static let shared = WatchLocationManager()
    private var locationManager = CLLocationManager()
    
    @Published var currentLocation: CLLocation?
    @Published var isTracking = false
    //@Published var hasAlwaysPermission = false
    @Published var hasWhenInUsePermission = false
    
    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.distanceFilter = 5.0
        locationManager.activityType = .fitness
        
        #if os(watchOS)
        locationManager.allowsBackgroundLocationUpdates = true
        #endif
    }
    
    func requestWhenInUsePermission() {
        print("⌚️ WatchLocationManager: Requesting when in use location permissions")
        locationManager.requestWhenInUseAuthorization()
    }
    
    func requestAlwaysPermission() {
        print("⌚️ WatchLocationManager: Requesting always location permissions")
        locationManager.requestAlwaysAuthorization()
    }
    
    func startTracking() {
        isTracking = true
        locationManager.startUpdatingLocation()
        print("⌚️ WatchLocationManager: Started GPS tracking")
    }
    
    func stopTracking() {
        isTracking = false
        locationManager.stopUpdatingLocation()
        print("⌚️ WatchLocationManager: Stopped GPS tracking")
    }
    
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last
        else { return }
        currentLocation = location
        // HealthKit picks up route natively
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("⌚️ WatchLocationManager: Location error: \(error.localizedDescription)")
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        print("⌚️ WatchLocationManager: Auth status changed to \(manager.authorizationStatus.rawValue)")
        DispatchQueue.main.async {
            //self.hasAlwaysPermission = (manager.authorizationStatus == .authorizedAlways)
            self.hasWhenInUsePermission = (manager.authorizationStatus == .authorizedWhenInUse || manager.authorizationStatus == .authorizedAlways)
        }
        if manager.authorizationStatus == .authorizedWhenInUse || manager.authorizationStatus == .authorizedAlways {
            if isTracking {
                manager.startUpdatingLocation()
            }
        }
    }
}
