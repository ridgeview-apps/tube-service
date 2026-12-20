import Foundation
import Models
import Shared

@MainActor
@Observable
public final class StationsDataStore {

    struct FetchedDisruptionData {
        var noticesByStationID: [Station.ID: [StopNotice]]
        var fetchedAt: Date?
        var fetchState: DataFetchState

        static var defaultValue: FetchedDisruptionData {
            .init(noticesByStationID: [:], fetchState: .idle)
        }
    }

    // MARK: - State

    private let tflAPI: TflAPIClientType
    private let now: () -> Date

    private let nationalRailStations: [StopPoint]
    private var londonICSCodes: Set<String> = []
    private var stationsByID: [Station.ID: Station] = [:]
    private var stationsByAtcoCode: [String: Station] = [:]
    private var nationalRailStationsByICSCode: [String: StopPoint] = [:]
    private(set) var fetchedDisruptionData: FetchedDisruptionData = .defaultValue

    public let allLondon: [Station]

    public convenience init(
        tflAPI: TflAPIClientType,
        now: @escaping () -> Date = { .now }
    ) {
        self.init(tflAPI: tflAPI, stations: Station.allLondonTrains, now: now)
    }

    init(
        tflAPI: TflAPIClientType,
        stations: [Station],
        nationalRailStations: [StopPoint] = Station.allNationalRail,
        now: @escaping () -> Date = { .now }
    ) {
        self.tflAPI = tflAPI
        self.allLondon = stations
        self.nationalRailStations = nationalRailStations
        self.now = now
        loadStations()
    }

    // MARK: - Outputs

    public func station(forID stationID: Station.ID) -> Station? {
        stationsByID[stationID]
    }

    public func nationalRailStation(forICSCode icsCode: String) -> StopPoint? {
        nationalRailStationsByICSCode[icsCode]
    }

    public func filteredStations(matchingName name: String, limit: Int = 30) -> [Station] {
        Array(
            allLondon
                .lazy
                .filter { $0.name.alphaNumerics.localizedStandardContains(name.trimmed().alphaNumerics) }
                .prefix(limit)
        )
    }

    public func stations(in bounds: LocationBounds) -> [Station] {
        allLondon.filter { bounds.contains($0.location) }
    }

    public func filteredNationalRailStations(matching name: String, limit: Int = 30) -> [StopPoint] {
        Array(
            nationalRailStations
                .lazy
                .filter { ($0.commonName ?? "").alphaNumerics.localizedStandardContains(name.trimmed().alphaNumerics) }
                .prefix(limit)
        )
    }

    /// The nearest National Rail stations, leaving out any that are also London stations.
    public func nearestNationalRailStations(to location: LocationCoordinate, within radius: Double) -> [NearbyNationalRailStation] {
        // Some National Rail stations have a different ICS code from the London station on the same site, e.g. Balham
        let sameSiteDistance: Double = 150
        let nearbyLondonStations = allLondon.nearestStations(to: location, within: radius + sameSiteDistance).map(\.station)
        return
            nationalRailStations
            .compactMap { stopPoint -> NearbyNationalRailStation? in
                guard let lat = stopPoint.lat, let lon = stopPoint.lon else { return nil }
                let stopPointLocation = LocationCoordinate(lat: lat, lon: lon)
                let distance = location.distance(to: stopPointLocation)
                let hasLondonICSCode = stopPoint.icsCode.map(londonICSCodes.contains) ?? false
                guard distance <= radius && !hasLondonICSCode else { return nil }
                let isOnLondonStationSite = nearbyLondonStations.contains {
                    $0.location.distance(to: stopPointLocation) <= sameSiteDistance
                }
                guard !isOnLondonStationSite else { return nil }
                return NearbyNationalRailStation(stopPoint, distance: distance)
            }
            .sorted { $0.distance < $1.distance }
    }

    /// The station's notices that haven't ended, closures first, or nil until they first arrive.
    public func notices(forStationID stationID: Station.ID) -> [StopNotice]? {
        guard fetchedDisruptionData.fetchedAt != nil else { return nil }
        let now = now()
        return (fetchedDisruptionData.noticesByStationID[stationID] ?? []).filter { $0.timing(at: now) != .ended }
    }

    /// True until the notices first arrive or fail to load.
    public var isLoadingNotices: Bool {
        if case .failure = fetchedDisruptionData.fetchState { return false }
        return fetchedDisruptionData.fetchedAt == nil
    }

    // MARK: - Refreshing

    public func refreshStationDisruptionsIfStale() async {
        let thirtyMinutes = TimeInterval(30 * 60)
        let thirtyMinutesAgo = now() - thirtyMinutes

        let lastFetchedAt = fetchedDisruptionData.fetchedAt ?? .distantPast
        let isStale = lastFetchedAt <= thirtyMinutesAgo

        if isStale {
            await refreshStationDisruptions()
        }
    }

    public func refreshStationDisruptions() async {
        fetchedDisruptionData.fetchState = .fetching

        do {
            let disruptedPoints = try await tflAPI.fetchStationDisruptions().decodedModel
            fetchedDisruptionData.noticesByStationID = disruptedPoints.toNoticesGroupedByStationID(stationsByAtcoCode: stationsByAtcoCode)
            fetchedDisruptionData.fetchState = .success
            fetchedDisruptionData.fetchedAt = now()
        } catch {
            fetchedDisruptionData.fetchState = .failure(error)
        }
    }

    // MARK: - Implementation

    private func loadStations() {
        assert(!allLondon.isEmpty)
        assert(!nationalRailStations.isEmpty)
        saveStationsByID()
        saveNationalRailStationsByICSCode()
    }

    private func saveStationsByID() {
        stationsByID = [:]
        stationsByAtcoCode = [:]
        londonICSCodes = Set(allLondon.map(\.icsCode))

        allLondon.forEach { station in
            stationsByID[station.id] = station
            station.lineGroups.forEach {
                stationsByAtcoCode[$0.atcoCode] = station
            }
        }
    }

    private func saveNationalRailStationsByICSCode() {
        nationalRailStationsByICSCode = [:]

        nationalRailStations.forEach {
            if let icsCode = $0.icsCode {
                nationalRailStationsByICSCode[icsCode] = $0
            }
        }
    }
}

private extension String {
    var alphaNumerics: String {
        self.filter { $0.isLetter || $0.isNumber }
    }
}

private extension Sequence where Element == DisruptedPoint {

    func toNoticesGroupedByStationID(stationsByAtcoCode: [String: Station]) -> [Station.ID: [StopNotice]] {
        let stationNotices = compactMap { disruptedPoint -> (Station.ID, StopNotice)? in
            guard let atcoCode = disruptedPoint.atcoCode,
                let stationID = stationsByAtcoCode[atcoCode]?.id,
                let notice = StopNotice(disruptedPoint)
            else { return nil }
            return (stationID, notice)
        }
        return Dictionary(grouping: stationNotices, by: \.0).mapValues { $0.map(\.1).prioritised() }
    }
}
