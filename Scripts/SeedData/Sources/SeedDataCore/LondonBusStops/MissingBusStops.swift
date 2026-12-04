import Foundation

/// TfL drops stops from its data during diversions, sometimes for a day. The app ships its stops, so a stop removed
/// then stays missing until the next release, which can be months away; a withdrawn stop kept a while costs little.
public enum MissingBusStops {

    public struct Result: Equatable, Sendable {
        public let stops: [LondonBusStop]
        /// Stops TfL no longer lists, kept with their last known data.
        public let keptCount: Int
        /// Stops left out for being missing longer than `monthsKept`.
        public let expiredCount: Int
    }

    public static let monthsKept = 12

    /// The stops TfL lists, plus the current file's stops it doesn't, until they've been missing for `monthsKept`.
    public static func merge(listed: [LondonBusStop], current: [LondonBusStop], today: Date) -> Result {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let startOfToday = calendar.startOfDay(for: today)
        let oldestKept = calendar.date(byAdding: .month, value: -monthsKept, to: startOfToday) ?? startOfToday

        let listedIDs = Set(listed.map(\.id))
        var kept: [LondonBusStop] = []
        var expiredCount = 0
        for stop in current where !listedIDs.contains(stop.id) {
            let missingSince = stop.missingSince ?? startOfToday
            guard missingSince >= oldestKept else {
                expiredCount += 1
                continue
            }
            kept.append(stop.missing(since: missingSince))
        }

        return Result(stops: (listed + kept).sorted { $0.id < $1.id }, keptCount: kept.count, expiredCount: expiredCount)
    }
}

extension LondonBusStop {

    func missing(since date: Date) -> LondonBusStop {
        LondonBusStop(
            id: id,
            name: name,
            locality: locality,
            letter: letter,
            towards: towards,
            stopCode: stopCode,
            stopAreaID: stopAreaID,
            lat: lat,
            lon: lon,
            bearing: bearing,
            isHailAndRide: isHailAndRide,
            routes: routes,
            missingSince: date
        )
    }
}

public extension MissingBusStops.Result {

    var breakdown: [String] {
        [
            "Kept \(keptCount) stops TfL no longer lists",
            "Removed \(expiredCount) stops missing for over \(MissingBusStops.monthsKept) months"
        ]
    }
}
