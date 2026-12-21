import Combine
import CoreLocation
import UIKit

/// Publishes the magnetic heading relative to the top of a window's interface.
final class HeadingSource: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var heading: Double = 0

    private let manager = CLLocationManager()
    private weak var window: UIWindow?

    // The manager retains its heading body. Using the window itself would
    // form a retain cycle through the indicators in it, so the body is an
    // empty subview, which does not retain the window.
    private let body = UIView()

    // All indicators in a window share one source, because every additional
    // location manager costs noticeable CPU. The values are weak so that a
    // source stops when its last indicator goes away.
    private static let sources = NSMapTable<UIWindow, HeadingSource>.weakToWeakObjects()

    static func shared(for window: UIWindow) -> HeadingSource {
        if let source = sources.object(forKey: window) {
            return source
        }
        let source = HeadingSource(window: window)
        sources.setObject(source, forKey: window)
        return source
    }

    private init(window: UIWindow) {
        self.window = window
        super.init()
        manager.delegate = self
        if #available(iOS 27.0, *) {
            body.isUserInteractionEnabled = false
            window.insertSubview(body, at: 0)
            manager.headingBody = body
        } else {
            syncHeadingOrientation()
        }
        manager.startUpdatingHeading()
    }

    deinit {
        manager.stopUpdatingHeading()
        body.removeFromSuperview()
    }

    func locationManager(_: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        if #available(iOS 27.0, *) {} else {
            // There is no notification for interface rotation that also
            // covers a flip between the two landscape orientations.
            syncHeadingOrientation()
        }
        // A negative accuracy marks the heading as invalid.
        guard newHeading.headingAccuracy >= 0 else { return }
        heading = newHeading.magneticHeading
    }

    private func syncHeadingOrientation() {
        guard let interfaceOrientation = window?.windowScene?.interfaceOrientation else { return }
        let orientation = CLDeviceOrientation(interfaceOrientation)
        if manager.headingOrientation != orientation {
            manager.headingOrientation = orientation
        }
    }
}

extension CLDeviceOrientation {
    /// The device orientation whose top edge is the top of an interface shown
    /// in `interfaceOrientation`.
    init(_ interfaceOrientation: UIInterfaceOrientation) {
        switch interfaceOrientation {
        case .portraitUpsideDown: self = .portraitUpsideDown
        // UIKit names a landscape interface after the opposite device orientation.
        case .landscapeLeft: self = .landscapeRight
        case .landscapeRight: self = .landscapeLeft
        default: self = .portrait
        }
    }
}
