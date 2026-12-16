//
//  PopoverResizeQueueTests.swift
//  FluidMenuBarExtraTests
//
//  Unit tests for PopoverResizeQueue
//
import XCTest
@testable import FluidMenuBarExtra

#if canImport(AppKit)
import AppKit
#endif

final class PopoverResizeQueueTests: XCTestCase {
    private let width: CGFloat = 300

    private func size(_ height: CGFloat) -> CGSize {
        CGSize(width: width, height: height)
    }

    /// A top-left anchored frame of the given height, as the window would have it.
    private func frame(_ height: CGFloat) -> CGRect {
        CGRect(x: 100, y: 1000 - height, width: width, height: height)
    }

    /// Drives one runloop turn the way `FluidMenuBarExtraWindow` does: takes the queued size,
    /// and returns the frame it would issue (or `nil` for no work), recording it as in flight.
    private func applyTurn(
        _ queue: inout PopoverResizeQueue,
        current: CGRect,
        animated: Bool = true
    ) -> CGRect? {
        guard let size = queue.takeQueuedSize() else { return nil }
        let target = PopoverPlacementPolicy.rebase(
            pendingFrame: CGRect(origin: .zero, size: size),
            onto: current
        )
        guard queue.shouldIssue(target, current: current) else { return nil }
        queue.didIssue(target, animated: animated)
        return target
    }

    // MARK: - The dropped-resize bug

    func testIntermediateReportThenBackToCurrentSizeInSameTickEndsAtLastReport() {
        // Window and content are 823pt. SwiftUI reports 614 (an intermediate layout), then 823
        // again in the same runloop turn. The window must end at 823, not animate to 614.
        var queue = PopoverResizeQueue()
        let current = frame(823)

        XCTAssertTrue(queue.report(size(614), currentSize: current.size))
        _ = queue.report(size(823), currentSize: current.size)

        XCTAssertNil(applyTurn(&queue, current: current), "The window is already at the last reported size")
        XCTAssertNil(queue.takeQueuedSize())
    }

    func testReportEqualToCurrentFrameReplacesADifferentQueuedTarget() {
        var queue = PopoverResizeQueue()
        let current = frame(823)

        _ = queue.report(size(614), currentSize: current.size)
        _ = queue.report(size(823), currentSize: current.size)

        XCTAssertEqual(queue.queuedSize, size(823))
    }

    func testReportEqualToCurrentFrameWhileAnimatingElsewhereEndsAtReportedSize() {
        // An animation toward 614 is in flight; the window has not moved yet (or is mid-way
        // and happens to read 823). SwiftUI reports 823: the animation must be redirected.
        var queue = PopoverResizeQueue()
        let current = frame(823)

        _ = queue.report(size(614), currentSize: current.size)
        XCTAssertEqual(applyTurn(&queue, current: current), frame(614))

        XCTAssertTrue(queue.report(size(823), currentSize: current.size))
        XCTAssertEqual(
            applyTurn(&queue, current: current), frame(823),
            "A setFrame toward 823 must be re-issued to override the in-flight animation"
        )
        XCTAssertEqual(queue.inFlightTarget, frame(823))
    }

    func testReportEqualToMidAnimationFrameRedirectsTheAnimation() {
        // Animation 400 → 800 is in flight and the window currently reads 600. SwiftUI reports
        // 600: the window must stop at 600, not finish at 800.
        var queue = PopoverResizeQueue()

        _ = queue.report(size(800), currentSize: frame(400).size)
        XCTAssertEqual(applyTurn(&queue, current: frame(400)), frame(800))

        let midway = frame(600)
        XCTAssertTrue(queue.report(size(600), currentSize: midway.size))
        XCTAssertEqual(applyTurn(&queue, current: midway), midway)
    }

    // MARK: - No extra work

    func testRepeatedIdenticalReportsAtCurrentSizeDoNothing() {
        var queue = PopoverResizeQueue()
        let current = frame(500)

        XCTAssertFalse(queue.report(size(500), currentSize: current.size))
        XCTAssertFalse(queue.report(size(500), currentSize: current.size))
        XCTAssertNil(applyTurn(&queue, current: current))
    }

    func testRepeatedIdenticalReportsOfTheQueuedSizeIssueOnce() {
        var queue = PopoverResizeQueue()
        let current = frame(500)

        XCTAssertTrue(queue.report(size(700), currentSize: current.size))
        XCTAssertFalse(queue.report(size(700), currentSize: current.size))
        XCTAssertEqual(applyTurn(&queue, current: current), frame(700))
        XCTAssertNil(applyTurn(&queue, current: current))
    }

    func testReportOfTheInFlightTargetDoesNotRestartTheAnimation() {
        var queue = PopoverResizeQueue()

        _ = queue.report(size(700), currentSize: frame(500).size)
        XCTAssertEqual(applyTurn(&queue, current: frame(500)), frame(700))

        XCTAssertFalse(queue.report(size(700), currentSize: frame(600).size))
        XCTAssertNil(applyTurn(&queue, current: frame(600)))
    }

    // MARK: - Animation lifecycle

    func testFinishedAnimationIsNoLongerInFlight() {
        var queue = PopoverResizeQueue()

        _ = queue.report(size(700), currentSize: frame(500).size)
        let target = applyTurn(&queue, current: frame(500))
        XCTAssertEqual(target, frame(700))
        let token = queue.issueToken

        queue.animationDidFinish(token: token)
        XCTAssertNil(queue.inFlightTarget)

        // Back at rest: a report equal to the frame is no work again.
        XCTAssertFalse(queue.report(size(700), currentSize: frame(700).size))
    }

    func testStaleAnimationCompletionDoesNotClearANewerTarget() {
        var queue = PopoverResizeQueue()

        _ = queue.report(size(700), currentSize: frame(500).size)
        _ = applyTurn(&queue, current: frame(500))
        let firstToken = queue.issueToken

        _ = queue.report(size(600), currentSize: frame(550).size)
        _ = applyTurn(&queue, current: frame(550))

        queue.animationDidFinish(token: firstToken)
        XCTAssertEqual(queue.inFlightTarget, frame(600))
    }

    func testSynchronousResizeLeavesNothingInFlight() {
        var queue = PopoverResizeQueue()

        _ = queue.report(size(700), currentSize: frame(500).size)
        XCTAssertEqual(applyTurn(&queue, current: frame(500), animated: false), frame(700))
        XCTAssertNil(queue.inFlightTarget)
    }

    // MARK: - Degenerate sizes still rejected upstream

    func testDegenerateHeightIsStillRejectedBeforeQueueing() {
        XCTAssertFalse(PopoverSizingPolicy.shouldAcceptContentSize(proposed: size(3), minimumHeight: 80))
    }
}
