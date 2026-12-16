//
//  PopoverResizeAnimation.swift
//  FluidMenuBarExtra
//
//  How the popover window animates to a new content size
//
import Foundation

/// How the popover window animates to a new content size.
///
/// The window follows the size its SwiftUI content reports, and the content usually animates
/// its own change in the same moment. The two only move as one when they share a duration and
/// a curve: give the window the one the content animates with (a SwiftUI
/// `.timingCurve(c1x, c1y, c2x, c2y, duration:)` with the same values draws the same curve as
/// these control points).
///
/// `.system` keeps AppKit's own resize time, which grows with the distance, on an ease-in-out
/// curve.
public struct PopoverResizeAnimation: Equatable {
    /// The resize's length; nil: AppKit's own for the distance (`NSWindow.animationResizeTime`).
    public var duration: TimeInterval?
    /// The cubic Bézier timing curve's two control points, as `CAMediaTimingFunction` takes
    /// them.
    public var controlPoints: (Float, Float, Float, Float)

    public init(duration: TimeInterval?, controlPoints: (Float, Float, Float, Float)) {
        self.duration = duration
        self.controlPoints = controlPoints
    }

    /// AppKit's resize time on the ease-in-out curve: the window's behaviour so far.
    public static let system = PopoverResizeAnimation(duration: nil, controlPoints: (0.42, 0, 0.58, 1))

    /// How long a resize takes, given AppKit's own time for its distance.
    public func duration(systemDuration: TimeInterval) -> TimeInterval {
        duration ?? systemDuration
    }

    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.duration == rhs.duration
            && lhs.controlPoints.0 == rhs.controlPoints.0 && lhs.controlPoints.1 == rhs.controlPoints.1
            && lhs.controlPoints.2 == rhs.controlPoints.2 && lhs.controlPoints.3 == rhs.controlPoints.3
    }
}
