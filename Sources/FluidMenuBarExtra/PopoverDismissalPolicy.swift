//
//  PopoverDismissalPolicy.swift
//  FluidMenuBarExtra
//
//  Pure dismissal policy for popover windows
//

/// Which events outside the popover close it.
///
/// An ordinary popover behaves like a menu and closes on any of them. A popover the host has
/// asked to keep open (`FluidMenuBarExtraStatusItem.staysOpen`) ignores them all and closes
/// only when the host toggles or dismisses it — a click on its own status item, or an explicit
/// `dismissPopover()`.
public enum PopoverDismissalPolicy {
    public enum Trigger: CaseIterable, Sendable {
        /// A mouse-down in another application.
        case clickInOtherApp
        /// A mouse-down in another window of this application.
        case clickInOtherAppWindow
        /// The user switched to another Space.
        case activeSpaceChanged
    }

    public static func shouldDismiss(for _: Trigger, staysOpen: Bool) -> Bool {
        !staysOpen
    }
}
