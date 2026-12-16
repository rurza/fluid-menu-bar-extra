import XCTest
@testable import FluidMenuBarExtra

final class PopoverResizeAnimationTests: XCTestCase {
    /// Guards against the window ignoring the host's duration and falling back to AppKit's
    /// distance-based one, which drifts away from the content's own animation.
    func testAGivenDurationReplacesAppKitsOwn() {
        let matched = PopoverResizeAnimation(duration: 0.3, controlPoints: (0.42, 0, 0.58, 1))
        XCTAssertEqual(matched.duration(systemDuration: 0.53), 0.3)
        XCTAssertEqual(PopoverResizeAnimation.system.duration(systemDuration: 0.53), 0.53)
    }
}
