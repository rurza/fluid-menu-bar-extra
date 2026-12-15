//
//  PopoverDismissalPolicyTests.swift
//  FluidMenuBarExtraTests
//
import XCTest
@testable import FluidMenuBarExtra

final class PopoverDismissalPolicyTests: XCTestCase {
    // A popover that is not kept open behaves like a menu: anything outside it closes it.
    func testOrdinaryPopoverClosesOnEveryOutsideEvent() {
        for trigger in PopoverDismissalPolicy.Trigger.allCases {
            XCTAssertTrue(
                PopoverDismissalPolicy.shouldDismiss(for: trigger, staysOpen: false),
                "\(trigger) should close an ordinary popover"
            )
        }
    }

    // Catches a dismissal path that forgets to ask the policy (or a policy that ignores
    // the flag): a kept-open popover must survive clicks elsewhere and a Space switch.
    func testKeptOpenPopoverSurvivesEveryOutsideEvent() {
        for trigger in PopoverDismissalPolicy.Trigger.allCases {
            XCTAssertFalse(
                PopoverDismissalPolicy.shouldDismiss(for: trigger, staysOpen: true),
                "\(trigger) should not close a kept-open popover"
            )
        }
    }

    // A hidden status item has no place on screen to anchor to. Its button window still
    // reports a frame, which would strand the popover wherever that frame happens to be.
    func testHiddenStatusItemIsNotUsedAsAnchor() {
        let frame = CGRect(x: 800, y: 1000, width: 30, height: 24)
        XCTAssertNil(PopoverPlacementPolicy.anchorFrame(frame, statusItemVisible: false))
        XCTAssertEqual(PopoverPlacementPolicy.anchorFrame(frame, statusItemVisible: true), frame)
    }
}
