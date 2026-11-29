import Foundation
import Testing

@testable import PresentationViews

struct BusStopCardRevealTests {

    @Test
    func pinClearOfTheCardNeedsNoPan() {
        let distance = BusStopCardReveal.distance(pinAt: 400, aboveCardAt: 600, clearance: 30)

        #expect(distance == nil)
    }

    @Test
    func pinExactlyAtTheClearanceNeedsNoPan() {
        let distance = BusStopCardReveal.distance(pinAt: 570, aboveCardAt: 600, clearance: 30)

        #expect(distance == nil)
    }

    @Test
    func pinUnderTheCardPansJustEnoughToClearIt() {
        let distance = BusStopCardReveal.distance(pinAt: 650, aboveCardAt: 600, clearance: 30)

        #expect(distance == 80)
    }
}
