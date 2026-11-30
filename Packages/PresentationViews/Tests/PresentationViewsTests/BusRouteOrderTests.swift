import Testing

@testable import PresentationViews

struct BusRouteOrderTests {

    @Test
    func theSearchedRouteMovesToTheFront() {
        #expect(["30", "73", "N73"].movingToFront("N73") == ["N73", "30", "73"])
    }

    @Test(arguments: ["390", nil])
    func otherRoutesKeepTheirOrder(route: String?) {
        #expect(["30", "73"].movingToFront(route) == ["30", "73"])
    }
}
