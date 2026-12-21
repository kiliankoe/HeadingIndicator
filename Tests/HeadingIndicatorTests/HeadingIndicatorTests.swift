import CoreLocation
import SwiftUI
import UIKit
import XCTest

@testable import HeadingIndicator

final class BearingTests: XCTestCase {
    private let origin = CLLocationCoordinate2D(latitude: 0, longitude: 0)

    func testBearingAlongMeridianIsNorthOrSouth() {
        let north = CLLocationCoordinate2D(latitude: 10, longitude: 0)

        assertAngle(origin.bearing(to: north), equals: 0)
        assertAngle(north.bearing(to: origin), equals: 180)
    }

    func testBearingAlongEquatorIsEastOrWest() {
        let east = CLLocationCoordinate2D(latitude: 0, longitude: 10)

        assertAngle(origin.bearing(to: east), equals: 90)
        assertAngle(east.bearing(to: origin), equals: 270)
    }

    /// Two points on the same parallel away from the equator: a flat-earth
    /// approximation says due east, the great circle starts out north of east.
    func testBearingFollowsGreatCircle() {
        let baghdad = CLLocationCoordinate2D(latitude: 35, longitude: 45)
        let osaka = CLLocationCoordinate2D(latitude: 35, longitude: 135)

        assertAngle(baghdad.bearing(to: osaka), equals: 60.16, accuracy: 0.05)
    }
}

final class HeadingOrientationTests: XCTestCase {
    func testPortraitOrientationsKeepTheirName() {
        XCTAssertEqual(CLDeviceOrientation(UIInterfaceOrientation.portrait), .portrait)
        XCTAssertEqual(
            CLDeviceOrientation(UIInterfaceOrientation.portraitUpsideDown), .portraitUpsideDown)
    }

    /// UIKit names a landscape interface orientation after the opposite device orientation.
    func testLandscapeOrientationsAreFlipped() {
        XCTAssertEqual(CLDeviceOrientation(UIInterfaceOrientation.landscapeLeft), .landscapeRight)
        XCTAssertEqual(CLDeviceOrientation(UIInterfaceOrientation.landscapeRight), .landscapeLeft)
    }
}

final class HeadingSourceLifetimeTests: XCTestCase {
    private final class WeakWindow {
        weak var window: UIWindow?
    }

    /// The location manager retains its heading body, which must not keep a
    /// discarded window and its heading updates alive.
    func testDiscardedWindowIsReleased() {
        let reference = WeakWindow()
        autoreleasepool {
            let origin = CLLocationCoordinate2D(latitude: 0, longitude: 0)
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
            window.rootViewController = UIHostingController(
                rootView: HeadingIndicator(
                    currentLocation: origin, targetLocation: origin, content: Text("↑")))
            window.isHidden = false
            window.layoutIfNeeded()
            reference.window = window
        }

        let released = NSPredicate { _, _ in reference.window == nil }
        wait(for: [expectation(for: released, evaluatedWith: nil)], timeout: 5)
    }
}

/// Compares angles in degrees modulo 360, since `bearing(to:)` does not normalize its result.
private func assertAngle(
    _ actual: Double,
    equals expected: Double,
    accuracy: Double = 1e-6,
    file: StaticString = #filePath,
    line: UInt = #line
) {
    let difference = (actual - expected).truncatingRemainder(dividingBy: 360)
    let distance = min(abs(difference), 360 - abs(difference))
    XCTAssertLessThanOrEqual(
        distance, accuracy,
        "\(actual)° is not \(expected)° (modulo 360)", file: file, line: line)
}
