import Combine
import CoreLocation
import SwiftUI
import UIKit

public struct HeadingIndicator<Content: View>: View {
    let currentLocation: CLLocationCoordinate2D
    let targetLocation: CLLocationCoordinate2D
    let content: Content

    @State private var heading: Double = 0

    public init(currentLocation: CLLocationCoordinate2D,
                targetLocation: CLLocationCoordinate2D,
                content: Content)
    {
        self.currentLocation = currentLocation
        self.targetLocation = targetLocation
        self.content = content
    }

    public init(currentLocation: CLLocationCoordinate2D,
                targetLocation: CLLocationCoordinate2D,
                contentBuilder: () -> Content)
    {
        self.currentLocation = currentLocation
        self.targetLocation = targetLocation
        self.content = contentBuilder()
    }

    public var body: some View {
        content
            .rotationEffect(.degrees(currentLocation.bearing(to: targetLocation) - heading))
            .background(HeadingReader(heading: $heading))
    }
}

/// Invisible view that reads the heading of the window it is placed in.
private struct HeadingReader: UIViewRepresentable {
    @Binding var heading: Double

    func makeUIView(context _: Context) -> HeadingReaderView {
        let view = HeadingReaderView()
        view.isUserInteractionEnabled = false
        view.onHeading = { heading = $0 }
        return view
    }

    func updateUIView(_: HeadingReaderView, context _: Context) {}
}

private final class HeadingReaderView: UIView {
    var onHeading: ((Double) -> Void)?

    // Held strongly, because the source only lives as long as its readers.
    private var source: HeadingSource?
    private var subscription: AnyCancellable?

    override func didMoveToWindow() {
        super.didMoveToWindow()
        source = window.map(HeadingSource.shared(for:))
        subscription = source?.$heading
            // The first value arrives while SwiftUI is still updating the view,
            // when it must not change state yet.
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in self?.onHeading?($0) }
    }
}

extension CLLocationCoordinate2D {
    /// Initial great-circle bearing to `target`, in degrees clockwise from north.
    func bearing(to target: CLLocationCoordinate2D) -> Double {
        let deltaL = target.longitude.radians - longitude.radians
        let thetaB = target.latitude.radians
        let thetaA = latitude.radians

        let x = cos(thetaB) * sin(deltaL)
        let y = cos(thetaA) * sin(thetaB) - sin(thetaA) * cos(thetaB) * cos(deltaL)

        return atan2(x, y).degrees
    }
}
