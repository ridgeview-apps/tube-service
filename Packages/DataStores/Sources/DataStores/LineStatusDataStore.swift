import Foundation
import Models
import Shared

@MainActor
@Observable
public final class LineStatusDataStore {

    public enum LineStatusRequest: Hashable, Sendable {
        case live
        case planned(DateInterval)
    }

    private enum DisruptionSummaryCacheKey {
        case current
    }

    private enum Freshness {
        static let lineStatuses: TimeInterval = 5 * 60
        static let disruptionSummary: TimeInterval = 30 * 60
        /// The backend polls TfL every minute, so it may not have seen a change the app has just seen.
        static let disruptionSummaryAfterLineChange: TimeInterval = 2 * 60
        static let timeline: TimeInterval = 30 * 60
    }

    // MARK: - State

    private let tflAPI: TflAPIClientType
    private let tubeServiceAPI: TubeServiceAPIClientType
    private let now: () -> Date
    private let featureFlags: () -> FeatureFlags
    private let hasTubeServicePlus: @MainActor () -> Bool

    private var lineStatusCache = FetchCache<LineStatusRequest, [Line]>()
    private var disruptionSummaryCache = FetchCache<DisruptionSummaryCacheKey, DailyDisruptionSummary>()
    private var timelineCache = FetchCache<TrainLineID, DailyLineTimeline>()
    private var hasLineChangedSinceSummaryRequest = false
    private var disruptionSummaryFreshness = Freshness.disruptionSummary

    /// - Parameter hasTubeServicePlus: The disruption summary and timelines come from the Tube Service API, which is a
    ///   Tube Service Plus feature. They're only requested, and only exposed, while this returns `true`.
    public init(
        tflAPI: TflAPIClientType,
        tubeServiceAPI: TubeServiceAPIClientType,
        now: @escaping () -> Date = { .now },
        featureFlags: @escaping () -> FeatureFlags,
        hasTubeServicePlus: @escaping @MainActor () -> Bool
    ) {
        self.tflAPI = tflAPI
        self.tubeServiceAPI = tubeServiceAPI
        self.now = now
        self.featureFlags = featureFlags
        self.hasTubeServicePlus = hasTubeServicePlus
    }

    // MARK: - Outputs

    public var disruptionCountsByLineID: [TrainLineID: Int] {
        guard hasTubeServicePlus(), let summary = disruptionSummaryCache[.current]?.value else { return [:] }
        return summary.lines.reduce(into: [:]) { result, entry in
            guard let lineID = TrainLineID(rawValue: entry.key),
                !entry.value.isEmpty
            else { return }
            let count = max(1, entry.value.filter { $0.transition == .disruptionStarted }.count)
            result[lineID] = count
        }
    }

    public func disruptionSnapshots(for lineID: TrainLineID) -> [LineStatusSnapshot]? {
        guard hasTubeServicePlus(),
            let snapshots = disruptionSummaryCache[.current]?.value?.lines[lineID.rawValue],
            !snapshots.isEmpty
        else { return nil }
        return snapshots
    }

    public func lineStatusData(for request: LineStatusRequest) -> RemoteData<[Line]>? {
        guard let entry = lineStatusCache[request] else { return nil }
        return RemoteData(value: entry.value ?? [], fetchedAt: entry.fetchedAt, fetchState: entry.fetchState)
    }

    public func timelineData(for lineID: TrainLineID) -> RemoteData<DailyLineTimeline?>? {
        guard let entry = timelineCache[lineID] else { return nil }
        return RemoteData(value: entry.value, fetchedAt: entry.fetchedAt, fetchState: entry.fetchState)
    }

    // MARK: - Refreshing

    public func requiresRefresh(for payload: LineStatusNotificationPayload) -> Bool {
        guard let lines = lineStatusData(for: .live)?.value,
            let line = lines.first(where: { $0.id == payload.lineID })
        else {
            return true
        }
        let isDisrupted = line.lineStatuses?.contains(where: { $0.isDisrupted }) ?? false
        switch payload.eventType {
        case .disruptionStarted: return !isDisrupted
        case .disruptionChanged: return true
        case .serviceResumed: return isDisrupted
        case nil: return true
        }
    }

    /// Refreshes the line statuses (and, for live statuses, the disruption summary) that are out of date.
    public func refreshIfStale(for request: LineStatusRequest) async {
        if case .live = request {
            Task { await refreshDisruptionSummaryIfStale() }
        }
        await refreshLineStatusesIfStale(for: request)
    }

    /// Refreshes the line statuses (and, for live statuses, the disruption summary) regardless of when they were fetched.
    public func refresh(for request: LineStatusRequest) async {
        if case .live = request {
            Task { await refreshDisruptionSummary() }
        }
        await refreshLineStatuses(for: request)
    }

    func refreshLineStatusesIfStale(for request: LineStatusRequest) async {
        if isStale(fetchedAt: lineStatusCache[request]?.fetchedAt, threshold: Freshness.lineStatuses) {
            await refreshLineStatuses(for: request)
        }
    }

    func refreshLineStatuses(for request: LineStatusRequest) async {
        guard lineStatusCache.beginFetch(for: request) else { return }
        do {
            let previousLines = lineStatusCache[request]?.value
            let lines = try await fetchLineStatuses(for: request)
            lineStatusCache.setSuccess(for: request, value: lines, fetchedAt: now())
            if case .live = request {
                await markHistoryStale(previousLines: previousLines, newLines: lines)
            }
        } catch {
            lineStatusCache.setFailure(for: request, error: error)
        }
    }

    private func markHistoryStale(previousLines: [Line]?, newLines: [Line]) async {
        guard let previousLines else { return }
        let previousByID = Dictionary(uniqueKeysWithValues: previousLines.map { ($0.id, $0) })
        let changedLineIDs = newLines.filter { previousByID[$0.id] != $0 }.map(\.id)
        guard !changedLineIDs.isEmpty else { return }

        for lineID in changedLineIDs {
            timelineCache.markStale(for: lineID)
        }
        disruptionSummaryCache.markStale(for: .current)
        hasLineChangedSinceSummaryRequest = true
        await refreshDisruptionSummary()
    }

    func refreshDisruptionSummaryIfStale() async {
        if isStale(fetchedAt: disruptionSummaryCache[.current]?.fetchedAt, threshold: disruptionSummaryFreshness) {
            await refreshDisruptionSummary()
        }
    }

    func refreshDisruptionSummary() async {
        guard featureFlags().isStatusHistoryEnabled, hasTubeServicePlus() else { return }
        guard disruptionSummaryCache.beginFetch(for: .current) else { return }
        let followsLineChange = hasLineChangedSinceSummaryRequest
        hasLineChangedSinceSummaryRequest = false
        do {
            let summary = try await tubeServiceAPI.fetchDailyLineDisruptionSummary(operationalDate: nil).decodedModel
            disruptionSummaryCache.setSuccess(for: .current, value: summary, fetchedAt: now())
            disruptionSummaryFreshness =
                followsLineChange ? Freshness.disruptionSummaryAfterLineChange : Freshness.disruptionSummary
        } catch {
            disruptionSummaryCache.setFailure(for: .current, error: error)
        }
        if hasLineChangedSinceSummaryRequest {
            // Stays stale if the refetch fails, so the next refresh tries again.
            disruptionSummaryCache.markStale(for: .current)
            await refreshDisruptionSummary()
        }
    }

    public func refreshTimelineIfStale(for lineID: TrainLineID) async {
        if isStale(fetchedAt: timelineCache[lineID]?.fetchedAt, threshold: Freshness.timeline) {
            await refreshTimeline(for: lineID)
        }
    }

    public func refreshTimeline(for lineID: TrainLineID) async {
        guard featureFlags().isStatusHistoryEnabled, hasTubeServicePlus() else { return }
        guard timelineCache.beginFetch(for: lineID) else { return }
        do {
            let timeline = try await tubeServiceAPI.fetchDailyLineTimeline(lineID: lineID, operationalDate: nil).decodedModel
            timelineCache.setSuccess(for: lineID, value: timeline, fetchedAt: now())
        } catch {
            timelineCache.setFailure(for: lineID, error: error)
        }
    }

    // MARK: - Implementation

    private func fetchLineStatuses(for request: LineStatusRequest) async throws -> [Line] {
        switch request {
        case .live:
            return try await tflAPI.fetchCurrentLineStatuses().decodedModel
        case let .planned(dateInterval):
            let lines = try await tflAPI.fetchLineStatuses(for: dateInterval).decodedModel
            let isFutureDateRange = dateInterval.start > now()
            return isFutureDateRange ? lines.removingRealtimeDisruptionStatuses() : lines
        }
    }

    private func isStale(fetchedAt: Date?, threshold: TimeInterval) -> Bool {
        (fetchedAt ?? .distantPast) <= now() - threshold
    }
}

private extension Sequence where Element == Line {
    func removingRealtimeDisruptionStatuses() -> [Line] {
        self.map { $0.removingRealtimeDisruption() }
    }
}

private extension Line {

    // Workaround for the fact the TFL API sometimes returns "realtime" statuses when querying a future date (i.e. typically
    // when querying tomorrow). For example: it's currently Friday and the Jubilee line has severe delays. If you query for
    // Saturday's status, it will also include Friday's (realtime) delays.

    func removingRealtimeDisruption() -> Line {
        var updatedStatuses = lineStatuses?.filter { $0.disruption?.category != .realTime } ?? []

        if updatedStatuses.isEmpty {
            updatedStatuses.append(.goodService)
        }

        return .init(id: id, lineStatuses: updatedStatuses)
    }
}
