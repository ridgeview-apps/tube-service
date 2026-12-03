import Foundation
import Shared
import SwiftUI

/// Live boards for a Station or Stop screen.
public struct LiveArrivals {
    public let boardStates: [ArrivalsBoardState]
    public let refreshDate: Date?
    public let loadingState: LoadingState

    public init(boardStates: [ArrivalsBoardState], refreshDate: Date?, loadingState: LoadingState) {
        self.boardStates = boardStates
        self.refreshDate = refreshDate
        self.loadingState = loadingState
    }

    var lastUpdatedText: Text? {
        refreshDate.map { Text(.refreshStatusLastUpdated(Self.timeText($0))) }
    }

    // Just the time: live arrivals are never from another day, so "today" adds nothing
    private static func timeText(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }
}
