import Foundation
import Testing

@testable import PresentationViews

struct MapCardRevealTests {

    @Test(arguments: [400, 570] as [CGFloat])
    func pinClearOfTheCardNeedsNoPan(pinY: CGFloat) {
        let distance = MapCardReveal.distance(pinAt: pinY, aboveCardAt: 600, clearance: 30)

        #expect(distance == nil)
    }

    @Test
    func pinUnderTheCardPansJustEnoughToClearIt() {
        let distance = MapCardReveal.distance(pinAt: 650, aboveCardAt: 600, clearance: 30)

        #expect(distance == 80)
    }
}
