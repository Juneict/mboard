import CoreHaptics
import UIKit

@MainActor
enum KeyboardHaptics {
    static let isSupported: Bool = {
        #if targetEnvironment(simulator)
        // Preview the device family's settings even though the simulator can't vibrate.
        return UIDevice.current.userInterfaceIdiom == .phone
        #else
        return CHHapticEngine.capabilitiesForHardware().supportsHaptics
        #endif
    }()
}
