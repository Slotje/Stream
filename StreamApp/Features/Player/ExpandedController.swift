import SwiftUI
import GoogleCast
import UIKit

/// Toont de ingebouwde expanded media controller (pauze/seek/volume/ondertitels).
/// Gebruik `present` vanaf een UIViewController, of laat `.openExpandedController()`
/// via ExpandedControllerLauncher het regelen.
enum ExpandedControllerLauncher {
    static func show() {
        GCKCastContext.sharedInstance().presentDefaultExpandedMediaControls()
    }
}
