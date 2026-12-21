# 🧭 Heading Indicator

A µPackage for displaying a SwiftUI view that automatically rotates to always point towards a specified coordinate. It's like a compass, only
that it points wherever you like.

## Usage

You'll need the device's current location, e.g. from the `locationManager(_:didUpdateLocations:)` method of your `CLLocationManagerDelegate`.
The heading is read by the view itself. Reading it needs no permission beyond the one your app already has for the location, and it stays
correct in every interface orientation.
For that, it adds an empty, zero-sized view at the bottom of the window's subviews, which the system uses as the reference for the heading.

Then just create a new `HeadingIndicator` view, tell it where to point and set how it should display. Please make sure that the view
points up by default, otherwise it won't be rotated correctly.

```swift
import HeadingIndicator

HeadingIndicator(
    currentLocation: /* The device's current location. */,
    targetLocation: /* The location to point to. */
) {
    Image(systemName: "arrow.up.circle")
}
```

## Tests

The package only builds for iOS, so the tests run on a simulator:

```sh
xcodebuild test -scheme HeadingIndicator -destination 'platform=iOS Simulator,name=iPhone 17'
```
