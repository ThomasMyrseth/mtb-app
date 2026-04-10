import Foundation
import WatchConnectivity
import Combine

class WatchConnectivityManager: NSObject, ObservableObject, WCSessionDelegate {
    static let shared = WatchConnectivityManager()
    
    // Publishers for incoming actions
    let rideActionSubject = PassthroughSubject<[String: Any], Never>()
    let rideMetricsSubject = PassthroughSubject<[String: Any], Never>()
    
    private override init() {
        super.init()
        if WCSession.isSupported() {
            let session = WCSession.default
            session.delegate = self
            session.activate()
        }
    }
    
    
    // MARK: - Sending Messages
    
    func sendAction(_ action: String, payload: [String: Any]? = nil) {
        print("⌚️ Watch: Attempting to send action: \(action) | State: \(WCSession.default.activationState.rawValue) | Reachable: \(WCSession.default.isReachable)")
        var message: [String: Any] = ["action": action]
        if let payload = payload {
            message.merge(payload) { (_, new) in new }
        }
        
        // sendMessage requires an active session AND reachability.
        // transferUserInfo only requires an active session, but it will queue messages if not activated.
        // However, WCSession.default.activationState == .activated check in the original code was too strict
        // for transferUserInfo, which can handle queuing.
        
        if WCSession.default.activationState == .activated && WCSession.default.isReachable {
            print("⌚️ Watch: WCSession is reachable, sending via sendMessage.")
            WCSession.default.sendMessage(message, replyHandler: nil) { error in
                print("⌚️ Watch: WCSession sendMessage error: \(error.localizedDescription)")
                // Fallback to transferUserInfo if sendMessage fails
                WCSession.default.transferUserInfo(message)
            }
        } else {
            print("⌚️ Watch: WCSession not reachable or not activated, using transferUserInfo.")
            // transferUserInfo ensures delivery once the session is active
            let transfer = WCSession.default.transferUserInfo(message)
            print("⌚️ Watch: transferUserInfo queued. isTransferring: \(transfer.isTransferring)")
        }
    }
    
    // MARK: - File Transfer

    private var pendingRidesDirectory: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("pending_rides", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    private func retryPendingRides() {
        guard WCSession.default.activationState == .activated,
              WCSession.default.isReachable else { return }
        guard let files = try? FileManager.default.contentsOfDirectory(
                  at: pendingRidesDirectory,
                  includingPropertiesForKeys: nil,
                  options: .skipsHiddenFiles) else { return }
        let jsonFiles = files.filter { $0.pathExtension == "json" }
        guard !jsonFiles.isEmpty else { return }
        print("⌚️ Watch: Retrying \(jsonFiles.count) pending ride(s).")
        for fileURL in jsonFiles {
            let alreadyQueued = WCSession.default.outstandingFileTransfers.contains {
                $0.file.fileURL == fileURL
            }
            guard !alreadyQueued else { continue }
            let transfer = WCSession.default.transferFile(fileURL, metadata: ["type": "telemetry"])
            print("⌚️ Watch: Retrying \(fileURL.lastPathComponent). isTransferring: \(transfer.isTransferring)")
        }
    }

    func sendPayloadAsFile(_ payload: [String: Any]) {
        print("⌚️ Watch: sendPayloadAsFile | State: \(WCSession.default.activationState.rawValue)")

        guard WCSession.default.activationState == .activated else {
            print("⌚️ Watch: WCSession not fully activated. Dropping file transfer.")
            return
        }

        do {
            print("⌚️ Watch: Attempting to send payload as file. Keys: \(payload.keys)")
            let data = try JSONSerialization.data(withJSONObject: payload, options: [])
            let filename = "ride_\(UUID().uuidString).json"
            let persistentURL = pendingRidesDirectory.appendingPathComponent(filename)
            try data.write(to: persistentURL, options: .atomic)
            print("⌚️ Watch: Persisted ride payload to \(filename)")

            let transfer = WCSession.default.transferFile(persistentURL, metadata: ["type": "telemetry"])
            print("⌚️ Watch: transferFile queued. isTransferring: \(transfer.isTransferring)")
        } catch {
            print("⌚️ Watch: Failed to persist payload for WCSession: \(error)")
        }
    }

    
    func sendEndRideWithMetrics(heartRate: Double, activeEnergy: Double, distance: Double) {
        print("⌚️ Watch: sendEndRideWithMetrics | State: \(WCSession.default.activationState.rawValue)")
        
        guard WCSession.default.activationState == .activated else {
            print("⌚️ Watch: WCSession not fully activated. Dropping end ride metrics.")
            return
        }
        
        let metrics: [String: Any] = [
            "action": "end",
            "heartRate": heartRate,
            "activeEnergy": activeEnergy,
            "distance": distance
        ]
        print("⌚️ Watch: Sending end ride metrics via transferUserInfo.")
        let transfer = WCSession.default.transferUserInfo(metrics)
        print("⌚️ Watch: transferUserInfo for metrics queued. isTransferring: \(transfer.isTransferring)")
    }
    
    // MARK: - WCSessionDelegate
    
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        if let error = error {
            print("⌚️ Watch: WCSession activation error: \(error.localizedDescription)")
        } else {
            print("⌚️ Watch: WCSession activated with state: \(activationState.rawValue)")
            if activationState == .activated && session.isReachable {
                retryPendingRides()
            }
        }
    }

    func session(_ session: WCSession, didFinish fileTransfer: WCSessionFileTransfer, error: Error?) {
        let url = fileTransfer.file.fileURL
        if let error = error {
            print("⌚️ Watch: Transfer FAILED for \(url.lastPathComponent): \(error.localizedDescription). Keeping for retry.")
        } else {
            print("⌚️ Watch: Transfer SUCCEEDED for \(url.lastPathComponent). Deleting.")
            try? FileManager.default.removeItem(at: url)
        }
    }

    func sessionReachabilityDidChange(_ session: WCSession) {
        print("⌚️ Watch: Reachability changed. isReachable: \(session.isReachable)")
        if session.isReachable {
            retryPendingRides()
        }
    }
    
    func session(_ session: WCSession, didReceiveMessage message: [String : Any]) {
        print("⌚️ Watch: Received message: \(message)")
        DispatchQueue.main.async {
            if let action = message["action"] as? String {
                if action == "end", let _ = message["heartRate"] {
                    print("⌚️ Watch: Message is end metrics, sending to rideMetricsSubject")
                    self.rideMetricsSubject.send(message)
                } else {
                    print("⌚️ Watch: Message is action: \(action), sending to rideActionSubject")
                    self.rideActionSubject.send(message)
                }
            }
        }
    }
    
    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String : Any]) {
        print("⌚️ Watch: Received user info: \(userInfo.keys)")
        DispatchQueue.main.async {
            if let action = userInfo["action"] as? String {
                if action == "end", let _ = userInfo["heartRate"] {
                    print("⌚️ Watch: UserInfo is end metrics, sending to rideMetricsSubject")
                    self.rideMetricsSubject.send(userInfo)
                } else {
                    print("⌚️ Watch: UserInfo is action: \(action), sending to rideActionSubject")
                    self.rideActionSubject.send(userInfo)
                }
            }
        }
    }
    
    #if os(iOS)
    func sessionDidBecomeInactive(_ session: WCSession) {
    }
    
    func sessionDidDeactivate(_ session: WCSession) {
        WCSession.default.activate()
    }
    #endif
}
