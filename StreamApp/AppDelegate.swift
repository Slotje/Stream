import UIKit
import GoogleCast

final class AppDelegate: NSObject, UIApplicationDelegate, GCKLoggerDelegate {

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        let criteria = GCKDiscoveryCriteria(
            applicationID: kGCKDefaultMediaReceiverApplicationID
        )
        let options = GCKCastOptions(discoveryCriteria: criteria)
        options.physicalVolumeButtonsWillControlDeviceVolume = true
        options.disableDiscoveryAutostart = false
        GCKCastContext.setSharedInstanceWith(options)

        GCKLogger.sharedInstance().delegate = self
        let filter = GCKLoggerFilter()
        filter.minimumLevel = .warning
        GCKLogger.sharedInstance().filter = filter

        return true
    }

    func logMessage(
        _ message: String,
        at level: GCKLoggerLevel,
        fromFunction function: String,
        location: String
    ) {
        #if DEBUG
        print("[Cast \(level.rawValue)] \(function): \(message)")
        #endif
    }
}
