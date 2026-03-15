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
        print("📱 Phone: Attempting to send action: \(action) | State: \(WCSession.default.activationState.rawValue) | Reachable: \(WCSession.default.isReachable)")
        var message: [String: Any] = ["action": action]
        if let payload = payload {
            message.merge(payload) { (_, new) in new }
        }
        
        guard WCSession.default.activationState == .activated else {
            print("📱 Phone: WCSession not fully activated yet, queueing action via transferUserInfo.")
            let transfer = WCSession.default.transferUserInfo(message)
            print("📱 Phone: transferUserInfo queued. isTransferring: \(transfer.isTransferring)")
            return
        }
        
        if WCSession.default.isReachable {
            print("📱 Phone: WCSession is reachable, sending message.")
            WCSession.default.sendMessage(message, replyHandler: nil) { error in
                print("📱 Phone: WCSession sendMessage error: \(error.localizedDescription)")
            }
        } else {
            print("📱 Phone: WCSession not reachable, using transferUserInfo instead.")
            // For state changes, if not reachable we can try to transfer user info as a fallback or just transfer
            let transfer = WCSession.default.transferUserInfo(message)
            print("📱 Phone: transferUserInfo queued. isTransferring: \(transfer.isTransferring)")
        }
    }
    
    func sendEndRideWithMetrics(heartRate: Double, activeEnergy: Double, distance: Double) {
        print("📱 Phone: sendEndRideWithMetrics | State: \(WCSession.default.activationState.rawValue)")
        
        let metrics: [String: Any] = [
            "action": "end",
            "heartRate": heartRate,
            "activeEnergy": activeEnergy,
            "distance": distance
        ]
        
        print("📱 Phone: Sending end ride metrics via transferUserInfo: HR: \(heartRate), Energy: \(activeEnergy), Dist: \(distance)")
        // Use transferUserInfo to ensure delivery even if phone is in background
        let transfer = WCSession.default.transferUserInfo(metrics)
        print("📱 Phone: transferUserInfo for metrics queued. isTransferring: \(transfer.isTransferring)")
    }
    
    // MARK: - File Transfer
    
    func sendPayloadAsFile(_ payload: [String: Any]) {
        print("📱 Phone: sendPayloadAsFile | State: \(WCSession.default.activationState.rawValue)")
        if WCSession.default.activationState != .activated {
            print("📱 Phone: WCSession not fully activated, queueing file transfer anyway.")
        }
        
        do {
            print("📱 Phone: Attempting to send payload as file. Keys: \(payload.keys)")
            let data = try JSONSerialization.data(withJSONObject: payload, options: [])
            let tempDir = URL(fileURLWithPath: NSTemporaryDirectory())
            let fileURL = tempDir.appendingPathComponent("telemetryPayload.json")
            try data.write(to: fileURL)
            
            let transfer = WCSession.default.transferFile(fileURL, metadata: ["type": "telemetry"])
            print("📱 Phone: transferFile queued. isTransferring: \(transfer.isTransferring)")
        } catch {
            print("📱 Phone: Failed to save payload to file for WCSession: \(error)")
        }
    }
    
    // MARK: - WCSessionDelegate
    
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        if let error = error {
            print("📱 Phone: WCSession activation error: \(error.localizedDescription)")
        } else {
            print("📱 Phone: WCSession activated with state: \(activationState.rawValue)")
        }
    }
    
    func session(_ session: WCSession, didReceiveMessage message: [String : Any]) {
        print("📱 Phone: Received message: \(message)")
        DispatchQueue.main.async {
            if let action = message["action"] as? String {
                if action == "end", let _ = message["heartRate"] {
                    print("📱 Phone: Message is end metrics, sending to rideMetricsSubject")
                    self.rideMetricsSubject.send(message)
                } else {
                    print("📱 Phone: Message is action: \(action), sending to rideActionSubject")
                    self.rideActionSubject.send(message)
                }
            }
        }
    }
    
    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String : Any]) {
        print("📱 Phone: Received user info: \(userInfo.keys)")
        DispatchQueue.main.async {
            if let action = userInfo["action"] as? String {
                if action == "end", let _ = userInfo["heartRate"] {
                    print("📱 Phone: UserInfo is end metrics, sending to rideMetricsSubject")
                    self.rideMetricsSubject.send(userInfo)
                } else {
                    print("📱 Phone: UserInfo is action: \(action), sending to rideActionSubject")
                    self.rideActionSubject.send(userInfo)
                }
            }
        }
    }
    
    func session(_ session: WCSession, didReceive file: WCSessionFile) {
        print("📱 Phone: Received file transfer: \(file.fileURL)")
        // Read file contents
        do {
            let data = try Data(contentsOf: file.fileURL)
            if let payload = try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any] {
                print("📱 Phone: File payload decoded, keys: \(payload.keys)")
                DispatchQueue.main.async {
                    if let action = payload["action"] as? String {
                        if action == "end" {
                            print("📱 Phone: File is end action payload, sending to rideMetricsSubject")
                            self.rideMetricsSubject.send(payload)
                        } else {
                            print("📱 Phone: File is action: \(action), sending to rideActionSubject")
                            self.rideActionSubject.send(payload)
                        }
                    }
                }
            }
        } catch {
            print("📱 Phone: Failed to read WCSession file: \(error)")
        }
    }
    
    #if os(iOS)
    func sessionDidBecomeInactive(_ session: WCSession) {
        // Handle inactive session
    }
    
    func sessionDidDeactivate(_ session: WCSession) {
        // Handle deactivated session
        WCSession.default.activate()
    }
    #endif
}
