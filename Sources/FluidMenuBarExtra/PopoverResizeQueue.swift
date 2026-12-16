//
//  PopoverResizeQueue.swift
//  FluidMenuBarExtra
//
//  Pure resize-coalescing policy for popover windows
//
#if canImport(AppKit)
import AppKit
#endif

/// Decides which content-size reports turn into window resizes, so the window always ends at
/// the *last* size SwiftUI reported.
///
/// SwiftUI can report an intermediate layout and then the original size again within one
/// runloop turn (823 → 614 → 823). Reports are coalesced into one resize per turn, so the
/// second report has to *replace* the queued 614 — comparing it against the window's frame,
/// which has not moved yet, would drop it and strand the window at 614 with 823pt of content.
/// Likewise, while an animation toward one size is in flight, a report equal to the window's
/// current (mid-animation) frame must redirect the animation rather than be dropped.
///
/// So every report is compared against where the window is *heading* — the queued size, else
/// the in-flight animation's target, else its current size — never against the frame alone.
public struct PopoverResizeQueue {
    /// The size waiting to be applied on the next runloop turn.
    public private(set) var queuedSize: CGSize?

    /// The frame an animated resize is currently heading to, or `nil` when the window is at rest.
    public private(set) var inFlightTarget: CGRect?

    /// Identifies the most recently issued resize, so a superseded animation's completion
    /// cannot clear a newer target.
    public private(set) var issueToken = 0

    public init() {}

    /// Records a content size reported by SwiftUI (already past the degenerate-size floor).
    ///
    /// - Returns: `true` if the size was queued and a resize must be scheduled for the next
    ///   turn (the caller dedupes scheduling); `false` if the window is already heading there.
    public mutating func report(_ size: CGSize, currentSize: CGSize) -> Bool {
        let heading = queuedSize ?? inFlightTarget?.size ?? currentSize
        guard size != heading else { return false }
        queuedSize = size
        return true
    }

    /// Takes the queued size for applying, leaving nothing queued.
    public mutating func takeQueuedSize() -> CGSize? {
        defer { queuedSize = nil }
        return queuedSize
    }

    /// Whether a `setFrame` toward `target` is needed: the window is not already there, or an
    /// animation is heading somewhere else and has to be redirected.
    public func shouldIssue(_ target: CGRect, current: CGRect) -> Bool {
        if let inFlightTarget {
            return target != inFlightTarget
        }
        return target != current
    }

    /// Records that a resize toward `target` was issued.
    public mutating func didIssue(_ target: CGRect, animated: Bool) {
        issueToken += 1
        inFlightTarget = animated ? target : nil
    }

    /// Records that the animation issued under `token` has finished.
    public mutating func animationDidFinish(token: Int) {
        guard token == issueToken else { return }
        inFlightTarget = nil
    }
}
