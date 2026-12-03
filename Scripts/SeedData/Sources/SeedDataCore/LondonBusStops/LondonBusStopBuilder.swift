import Foundation

public enum LondonBusStopBuilder {

    public struct Result: Equatable, Sendable {
        public let stops: [LondonBusStop]
        /// Names of the TfL stops left out for missing an ID, name or location.
        public let incompleteStopPointNames: [String]
        public let stopsWithoutRoutesCount: Int
        /// Stops with no NaPTAN row, so no stop code, locality or hail and ride flag: mostly those outside London.
        public let stopsNotInNaptanCount: Int
        /// TfL stop letters that aren't letters, e.g. "->N" or "E-bound", which the stops are given none for.
        public let discardedLetters: [String]
        /// Stops moved to where TfL's bus stop feed puts them.
        public let stopsMovedCount: Int
        /// Stops left where they were because the feed and NaPTAN disagree by more than `maximumPositionGap`.
        public let stopsWithDisputedPositionCount: Int
    }

    static let busStopType = "NaptanPublicBusCoachTram"
    static let maximumLetterLength = 4
    static let maximumPositionGap = 150.0

    /// One stop per NaPTAN ID: TfL's bus stops that have bus routes, with NaPTAN's stop code, locality and bearing, at
    /// the position in TfL's bus stop feed when it has one.
    ///
    /// A stop pair lists its stops as children, but TfL also lists each of them on its own, so only the top-level
    /// stops are read.
    public static func build(
        stopPoints: [TfLStopPoint],
        naptanStops: [NaptanStop],
        feedPositions: [String: GridPosition] = [:]
    ) -> Result {
        let naptanStopsByID = Dictionary(naptanStops.map { ($0.atcoCode, $0) }, uniquingKeysWith: { first, _ in first })
        var incompleteStopPointNames: [String] = []
        var stopsWithoutRoutesCount = 0
        var stopsNotInNaptanCount = 0
        var discardedLetters: Set<String> = []
        var stopsMovedCount = 0
        var stopsWithDisputedPositionCount = 0
        var stopsByID: [String: LondonBusStop] = [:]

        for stopPoint in stopPoints where stopPoint.stopType == busStopType {
            guard let id = stopPoint.naptanId,
                let commonName = stopPoint.commonName,
                let lat = stopPoint.lat,
                let lon = stopPoint.lon
            else {
                incompleteStopPointNames.append(stopPoint.commonName ?? stopPoint.naptanId ?? "(unnamed)")
                continue
            }
            let routes = busRoutes(of: stopPoint)
            guard !routes.isEmpty else {
                stopsWithoutRoutesCount += 1
                continue
            }
            guard stopsByID[id] == nil else { continue }

            let letter = stopPoint.stopLetter.flatMap(cleanedLetter)
            if let rawLetter = stopPoint.stopLetter, letter == nil {
                discardedLetters.insert(rawLetter)
            }
            let naptanStop = naptanStopsByID[id]
            if naptanStop == nil {
                stopsNotInNaptanCount += 1
            }
            var location = (lat: lat, lon: lon)
            if let naptanPosition = naptanStop?.gridPosition, let feedPosition = feedPositions[id] {
                if naptanPosition.distance(to: feedPosition) > maximumPositionGap {
                    stopsWithDisputedPositionCount += 1
                } else {
                    location = GridOffset.moving(lat: lat, lon: lon, from: naptanPosition, to: feedPosition)
                    if location != (lat, lon) {
                        stopsMovedCount += 1
                    }
                }
            }
            stopsByID[id] = LondonBusStop(
                id: id,
                name: BusStopNameCleaner.name(commonName, fullName: naptanStop?.commonName),
                locality: naptanStop?.localityName,
                letter: letter,
                towards: stopPoint.additionalProperty(category: "Direction", key: "Towards").flatMap(BusStopNameCleaner.towards),
                stopCode: naptanStop?.naptanCode,
                stopAreaID: stopPoint.stationNaptan,
                lat: location.lat,
                lon: location.lon,
                bearing: stopPoint.additionalProperty(category: "Direction", key: "CompassPoint") ?? naptanStop?.bearing,
                isHailAndRide: naptanStop?.isHailAndRide ?? false,
                routes: routes
            )
        }

        return Result(
            stops: stopsByID.values.sorted { $0.id < $1.id },
            incompleteStopPointNames: incompleteStopPointNames.sorted(),
            stopsWithoutRoutesCount: stopsWithoutRoutesCount,
            stopsNotInNaptanCount: stopsNotInNaptanCount,
            discardedLetters: discardedLetters.sorted(),
            stopsMovedCount: stopsMovedCount,
            stopsWithDisputedPositionCount: stopsWithDisputedPositionCount
        )
    }

    /// The route names, e.g. "N63" for line `n63`, numbers first.
    static func busRoutes(of stopPoint: TfLStopPoint) -> [String] {
        let namesByLineID = Dictionary(
            (stopPoint.lines ?? []).compactMap { line in line.id.map { ($0, line.name ?? $0.uppercased()) } },
            uniquingKeysWith: { first, _ in first }
        )
        let busLineIDs = (stopPoint.lineModeGroups ?? [])
            .filter { $0.modeName == "bus" }
            .flatMap { $0.lineIdentifier ?? [] }
        let routes = Set(busLineIDs.map { namesByLineID[$0] ?? $0.uppercased() })
        return routes.sorted(by: isRouteOrderedBefore)
    }

    /// "9" < "46" < "205" < "EL1" < "N9" < "N63" < "SL6".
    static func isRouteOrderedBefore(_ lhs: String, _ rhs: String) -> Bool {
        routeSortKey(lhs) < routeSortKey(rhs)
    }

    private static func routeSortKey(_ route: String) -> (String, Int, String) {
        let prefix = route.prefix { !$0.isNumber }
        let digits = route.dropFirst(prefix.count).prefix { $0.isNumber }
        let suffix = route.dropFirst(prefix.count + digits.count)
        return (String(prefix), Int(digits) ?? 0, String(suffix))
    }

    /// "Z2", "KX", "1-4" and "10A" are letters; arrows like "->N" and words like "E-bound" aren't.
    static func cleanedLetter(_ letter: String) -> String? {
        let cleaned = letter.trimmingCharacters(in: .whitespaces).uppercased()
        let isLetterLike =
            !cleaned.isEmpty
            && cleaned.count <= maximumLetterLength
            && cleaned.first != "-"
            && cleaned.allSatisfy { $0.isLetter || $0.isNumber || $0 == "-" }
        return isLetterLike ? cleaned : nil
    }
}
