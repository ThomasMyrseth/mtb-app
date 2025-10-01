import UIKit
import CoreLocation

@main
class AppDelegate: UIResponder, UIApplicationDelegate, CLLocationManagerDelegate {

    var window: UIWindow?
    private let locationManager = CLLocationManager()

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {

        // Set up location manager
        locationManager.delegate = self

        // Request location permission immediately
        locationManager.requestWhenInUseAuthorization()

        // Create a simple window with basic view
        window = UIWindow(frame: UIScreen.main.bounds)
        window?.rootViewController = ViewController()
        window?.makeKeyAndVisible()

        return true
    }

    // MARK: - CLLocationManagerDelegate
    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        switch status {
        case .notDetermined:
            print("📍 iOS: Location permission not determined")
        case .denied, .restricted:
            print("❌ iOS: Location permission denied")
        case .authorizedWhenInUse:
            print("✅ iOS: Location permission granted (when in use)")
            // Automatically request "always" permission
            locationManager.requestAlwaysAuthorization()
        case .authorizedAlways:
            print("✅ iOS: Location permission granted (always)")
        @unknown default:
            print("📍 iOS: Unknown authorization status")
        }
    }
}