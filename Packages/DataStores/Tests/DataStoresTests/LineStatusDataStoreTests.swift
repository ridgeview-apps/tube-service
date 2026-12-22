import Foundation
import Models
import Testing

@testable import DataStores


@MainActor
struct LineStatusDataStoreTests {

    // MARK: - Line statuses

    @Test
    func refreshLineStatusesForToday() async throws {
        // Given
        let clock = FakeClock(initialTime: .now)
        let tflAPI = StubTflAPIClient()
        let model = makeStore(
            tflAPI: tflAPI,
            now: { clock.currentTime }
        )

        // When
        #expect(model.lineStatusData(for: .live) == nil)
        await model.refreshLineStatuses(for: .live)
        let fetchedData = model.lineStatusData(for: .live)

        // Then
        let requiredFetchedData = try #require(fetchedData)
        #expect(requiredFetchedData.fetchState.isSuccess)
        #expect(requiredFetchedData.fetchedAt == clock.currentTime)
        #expect(!requiredFetchedData.value.isEmpty)
        #expect(tflAPI.fetchCurrentLineStatusesCallCount == 1)
    }

    @Test
    func refreshLineStatusesForDateRange() async throws {
        // Given
        let clock = FakeClock(initialTime: .now)
        let oneDay: TimeInterval = 60 * 60 * 24
        let tflAPI = StubTflAPIClient()
        let model = makeStore(
            tflAPI: tflAPI,
            now: { clock.currentTime }
        )

        // When
        let dateInterval = DateInterval(start: Date(), duration: oneDay)
        await model.refreshLineStatuses(for: .planned(dateInterval))
        let fetchedData = model.lineStatusData(for: .planned(dateInterval))

        // Then
        let requiredFetchedData = try #require(fetchedData)
        #expect(requiredFetchedData.fetchState.isSuccess)
        #expect(requiredFetchedData.fetchedAt == clock.currentTime)
        #expect(!requiredFetchedData.value.isEmpty)
        #expect(tflAPI.fetchLineStatusesForDateRangeCallCount == 1)
    }

    @Test
    func refreshLineStatusesFailure() async throws {
        // Given
        let clock = FakeClock(initialTime: .now)
        let tflAPI = StubTflAPIClient()
        let model = makeStore(
            tflAPI: tflAPI,
            now: { clock.currentTime }
        )

        // When
        tflAPI.fetchCurrentLineStatusesError = HTTPError.invalidRequestURL
        await model.refreshLineStatuses(for: .live)
        let fetchedData = model.lineStatusData(for: .live)

        // Then
        let requiredFetchedData = try #require(fetchedData)
        #expect(requiredFetchedData.fetchState.isError)
        #expect(requiredFetchedData.fetchedAt == nil)
        #expect(requiredFetchedData.value.isEmpty)
        #expect(tflAPI.fetchCurrentLineStatusesCallCount == 1)
    }

    @Test
    func refreshStaleLineStatuses() async {
        // Given
        var clock = FakeClock(initialTime: .now)
        let tflAPI = StubTflAPIClient()
        let model = makeStore(
            tflAPI: tflAPI,
            now: { clock.currentTime }
        )

        // Initial data refresh
        await model.refreshLineStatusesIfStale(for: .live)
        #expect(model.lineStatusData(for: .live)?.fetchedAt == clock.initialTime)
        #expect(tflAPI.fetchCurrentLineStatusesCallCount == 1)

        // After 4 minutes (no change - data NOT stale)
        clock.addingMinutes(4)
        await model.refreshLineStatusesIfStale(for: .live)
        #expect(model.lineStatusData(for: .live)?.fetchedAt == clock.initialTime)  // No change
        #expect(tflAPI.fetchCurrentLineStatusesCallCount == 1)  // No change

        // After 5 minutes (fetch expected - data IS now stale)
        clock.addingMinutes(5)
        await model.refreshLineStatusesIfStale(for: .live)
        #expect(model.lineStatusData(for: .live)?.fetchedAt == clock.currentTime)
        #expect(tflAPI.fetchCurrentLineStatusesCallCount == 2)
    }

    // MARK: - Disruption summary

    @Test
    func refreshDisruptionSummary() async {
        // Given
        let clock = FakeClock(initialTime: .now)
        let tubeServiceAPI = StubTubeServiceAPIClient()
        tubeServiceAPI.stubbedDailyLineDisruptionSummary = .success200(
            .init(
                operationalDate: .now,
                timezone: "Europe/London",
                startsAt: .now,
                endsAt: .now,
                lines: [
                    "central": [.init(lineId: .central, observedAt: .now, transition: .disruptionStarted, statuses: [])],
                    "victoria": []
                ]
            )
        )
        let model = makeStore(
            tubeServiceAPI: tubeServiceAPI,
            now: { clock.currentTime },
            featureFlags: { .statusHistoryEnabled }
        )

        // When
        #expect(model.disruptionCountsByLineID.isEmpty)
        await model.refreshDisruptionSummary()

        // Then
        #expect(model.disruptionCountsByLineID == [.central: 1])
        #expect(tubeServiceAPI.fetchDailyLineDisruptionSummaryCallCount == 1)
    }

    @Test
    func refreshStaleDisruptionSummary() async {
        // Given
        var clock = FakeClock(initialTime: .now)
        let tubeServiceAPI = StubTubeServiceAPIClient()
        let model = makeStore(
            tubeServiceAPI: tubeServiceAPI,
            now: { clock.currentTime },
            featureFlags: { .statusHistoryEnabled }
        )

        // Initial fetch
        await model.refreshDisruptionSummaryIfStale()
        #expect(tubeServiceAPI.fetchDailyLineDisruptionSummaryCallCount == 1)

        // After 29 minutes (no change - NOT stale)
        clock.addingMinutes(29)
        await model.refreshDisruptionSummaryIfStale()
        #expect(tubeServiceAPI.fetchDailyLineDisruptionSummaryCallCount == 1)  // No change

        // After 30 minutes (fetch expected - IS now stale)
        clock.addingMinutes(30)
        await model.refreshDisruptionSummaryIfStale()
        #expect(tubeServiceAPI.fetchDailyLineDisruptionSummaryCallCount == 2)
    }

    @Test
    func refreshDisruptionSummaryFailurePreservesCache() async {
        // Given
        let tubeServiceAPI = StubTubeServiceAPIClient()
        tubeServiceAPI.stubbedDailyLineDisruptionSummary = .success200(
            .init(
                operationalDate: .now,
                timezone: "Europe/London",
                startsAt: .now,
                endsAt: .now,
                lines: ["jubilee": [.init(lineId: .jubilee, observedAt: .now, transition: .disruptionStarted, statuses: [])]]
            )
        )
        let model = makeStore(
            tubeServiceAPI: tubeServiceAPI,
            now: { .now },
            featureFlags: { .statusHistoryEnabled }
        )

        // Populate cache with a successful fetch
        await model.refreshDisruptionSummary()
        #expect(model.disruptionCountsByLineID == [.jubilee: 1])

        // Simulate failure on next fetch
        tubeServiceAPI.fetchDailyLineDisruptionSummaryError = HTTPError.invalidRequestURL
        await model.refreshDisruptionSummary()

        // Cache should be preserved
        #expect(model.disruptionCountsByLineID == [.jubilee: 1])
    }

    // MARK: - Timeline cache invalidation

    @Test
    func timelineCacheEvictedWhenLineStatusChanges() async {
        // Given
        let tflAPI = StubTflAPIClient()
        let tubeServiceAPI = StubTubeServiceAPIClient()
        let model = makeStore(tflAPI: tflAPI, tubeServiceAPI: tubeServiceAPI, now: { .now }, featureFlags: { .statusHistoryEnabled })

        // Initial line status fetch (good service) and populate timeline cache
        tflAPI.stubbedLineStatuses = .success200([Line(id: .victoria, lineStatuses: [.goodService])])
        await model.refreshLineStatuses(for: .live)
        tubeServiceAPI.stubbedDailyLineTimeline = .success200(
            DailyLineTimeline(lineId: .victoria, operationalDate: .now, timezone: "Europe/London", startsAt: .now, endsAt: .now, snapshots: [])
        )
        await model.refreshTimeline(for: .victoria)
        #expect(model.timelineData(for: .victoria)?.fetchedAt != nil)

        // When – line status changes (good service → disrupted)
        tflAPI.stubbedLineStatuses = .success200([
            Line(id: .victoria, lineStatuses: [LineStatus(statusSeverity: .severeDelays, statusSeverityDescription: nil, reason: nil, disruption: nil)])
        ])
        await model.refreshLineStatuses(for: .live)

        // Then – timeline cache entry for victoria is now stale
        #expect(model.timelineData(for: .victoria)?.fetchedAt == nil)
    }

    @Test
    func timelineCachePreservedWhenLineStatusUnchanged() async {
        // Given
        let tflAPI = StubTflAPIClient()
        let tubeServiceAPI = StubTubeServiceAPIClient()
        let goodServiceLine = Line(id: .victoria, lineStatuses: [.goodService])
        tflAPI.stubbedLineStatuses = .success200([goodServiceLine])
        let model = makeStore(tflAPI: tflAPI, tubeServiceAPI: tubeServiceAPI, now: { .now }, featureFlags: { .statusHistoryEnabled })

        // Initial line status fetch + populate timeline cache
        await model.refreshLineStatuses(for: .live)
        tubeServiceAPI.stubbedDailyLineTimeline = .success200(
            DailyLineTimeline(lineId: .victoria, operationalDate: .now, timezone: "Europe/London", startsAt: .now, endsAt: .now, snapshots: [])
        )
        await model.refreshTimeline(for: .victoria)
        let originalFetchedAt = model.timelineData(for: .victoria)?.fetchedAt
        #expect(originalFetchedAt != nil)

        // When – line status fetched again with identical data
        await model.refreshLineStatuses(for: .live)

        // Then – timeline cache entry is untouched
        #expect(model.timelineData(for: .victoria)?.fetchedAt == originalFetchedAt)
    }

    // MARK: - Disruption summary after a line change

    @Test
    func disruptionSummaryRefreshedWhenLineStatusChanges() async {
        // Given
        let tflAPI = StubTflAPIClient()
        tflAPI.stubbedLineStatuses = .success200([.victoriaGoodService])
        let tubeServiceAPI = StubTubeServiceAPIClient()
        tubeServiceAPI.stubbedDailyLineDisruptionSummary = .success200(.summary(disruptedLineIDs: []))
        let model = makeStore(tflAPI: tflAPI, tubeServiceAPI: tubeServiceAPI, now: { .now }, featureFlags: { .statusHistoryEnabled })
        await model.refreshLineStatuses(for: .live)
        await model.refreshDisruptionSummary()

        // When
        tflAPI.stubbedLineStatuses = .success200([.victoriaSevereDelays])
        tubeServiceAPI.stubbedDailyLineDisruptionSummary = .success200(.summary(disruptedLineIDs: [.victoria]))
        await model.refreshLineStatuses(for: .live)

        // Then
        #expect(tubeServiceAPI.fetchDailyLineDisruptionSummaryCallCount == 2)
        #expect(model.disruptionCountsByLineID == [.victoria: 1])
    }

    @Test
    func disruptionSummaryFetchedAfterLineChangeGoesStaleSooner() async {
        // Given – the summary was fetched straight after a line change
        var clock = FakeClock(initialTime: .now)
        let tflAPI = StubTflAPIClient()
        tflAPI.stubbedLineStatuses = .success200([.victoriaGoodService])
        let tubeServiceAPI = StubTubeServiceAPIClient()
        let model = makeStore(
            tflAPI: tflAPI,
            tubeServiceAPI: tubeServiceAPI,
            now: { clock.currentTime },
            featureFlags: { .statusHistoryEnabled }
        )
        await model.refreshLineStatuses(for: .live)
        tflAPI.stubbedLineStatuses = .success200([.victoriaSevereDelays])
        await model.refreshLineStatuses(for: .live)
        #expect(tubeServiceAPI.fetchDailyLineDisruptionSummaryCallCount == 1)

        // After 1 minute (NOT stale)
        clock.addingMinutes(1)
        await model.refreshDisruptionSummaryIfStale()
        #expect(tubeServiceAPI.fetchDailyLineDisruptionSummaryCallCount == 1)

        // After 2 minutes (IS stale)
        clock.addingMinutes(1)
        await model.refreshDisruptionSummaryIfStale()
        #expect(tubeServiceAPI.fetchDailyLineDisruptionSummaryCallCount == 2)

        // 29 minutes later (NOT stale - back to the usual 30 minutes)
        clock.addingMinutes(29)
        await model.refreshDisruptionSummaryIfStale()
        #expect(tubeServiceAPI.fetchDailyLineDisruptionSummaryCallCount == 2)
    }

    @Test
    func disruptionSummaryNotRequestedWhenLineStatusUnchanged() async {
        // Given
        let tflAPI = StubTflAPIClient()
        tflAPI.stubbedLineStatuses = .success200([.victoriaGoodService])
        let tubeServiceAPI = StubTubeServiceAPIClient()
        let model = makeStore(tflAPI: tflAPI, tubeServiceAPI: tubeServiceAPI, now: { .now }, featureFlags: { .statusHistoryEnabled })

        // When – first load, then the same statuses again
        await model.refreshLineStatuses(for: .live)
        await model.refreshLineStatuses(for: .live)

        // Then
        #expect(tubeServiceAPI.fetchDailyLineDisruptionSummaryCallCount == 0)
    }

    @Test
    func disruptionSummaryNotRequestedOnLineChangeWhenStatusHistoryDisabled() async {
        // Given
        let tflAPI = StubTflAPIClient()
        tflAPI.stubbedLineStatuses = .success200([.victoriaGoodService])
        let tubeServiceAPI = StubTubeServiceAPIClient()
        let model = makeStore(tflAPI: tflAPI, tubeServiceAPI: tubeServiceAPI, now: { .now })
        await model.refreshLineStatuses(for: .live)

        // When
        tflAPI.stubbedLineStatuses = .success200([.victoriaSevereDelays])
        await model.refreshLineStatuses(for: .live)

        // Then
        #expect(tubeServiceAPI.fetchDailyLineDisruptionSummaryCallCount == 0)
    }

    @Test
    func disruptionSummaryRefetchedWhenLineChangesDuringSummaryFetch() async {
        // Given – a summary fetch is waiting on the server
        let tflAPI = StubTflAPIClient()
        tflAPI.stubbedLineStatuses = .success200([.victoriaGoodService])
        let tubeServiceAPI = HeldSummaryTubeServiceAPIClient()
        let model = makeStore(tflAPI: tflAPI, tubeServiceAPI: tubeServiceAPI, now: { .now }, featureFlags: { .statusHistoryEnabled })
        await model.refreshLineStatuses(for: .live)
        let summaryRefresh = Task { await model.refreshDisruptionSummary() }
        await tubeServiceAPI.waitForFetchToStart()

        // When – the line changes, then the server answers the running fetch with the summary from before the change
        tflAPI.stubbedLineStatuses = .success200([.victoriaSevereDelays])
        await model.refreshLineStatuses(for: .live)
        tubeServiceAPI.respond(with: .summary(disruptedLineIDs: []))
        await tubeServiceAPI.waitForFetchToStart()
        tubeServiceAPI.respond(with: .summary(disruptedLineIDs: [.victoria]))
        await summaryRefresh.value

        // Then
        #expect(tubeServiceAPI.fetchDailyLineDisruptionSummaryCallCount == 2)
        #expect(model.disruptionCountsByLineID == [.victoria: 1])
    }

    // MARK: - Timeline

    @Test
    func refreshTimeline() async throws {
        // Given
        let clock = FakeClock(initialTime: .now)
        let tubeServiceAPI = StubTubeServiceAPIClient()
        let timeline = DailyLineTimeline(
            lineId: .victoria,
            operationalDate: .now,
            timezone: "Europe/London",
            startsAt: .now,
            endsAt: .now,
            snapshots: []
        )
        tubeServiceAPI.stubbedDailyLineTimeline = .success200(timeline)
        let model = makeStore(
            tubeServiceAPI: tubeServiceAPI,
            now: { clock.currentTime },
            featureFlags: { .statusHistoryEnabled }
        )

        // When
        #expect(model.timelineData(for: .victoria) == nil)
        await model.refreshTimeline(for: .victoria)
        let result = model.timelineData(for: .victoria)

        // Then
        let requiredResult = try #require(result)
        #expect(requiredResult.fetchState.isSuccess)
        #expect(requiredResult.fetchedAt == clock.currentTime)
        #expect(requiredResult.value == timeline)
        #expect(tubeServiceAPI.fetchDailyLineTimelineCallCount == 1)
    }

    @Test
    func refreshTimelineFailure() async throws {
        // Given
        let tubeServiceAPI = StubTubeServiceAPIClient()
        tubeServiceAPI.fetchDailyLineTimelineError = HTTPError.invalidRequestURL
        let model = makeStore(
            tubeServiceAPI: tubeServiceAPI,
            now: { .now },
            featureFlags: { .statusHistoryEnabled }
        )

        // When
        await model.refreshTimeline(for: .victoria)
        let result = model.timelineData(for: .victoria)

        // Then
        let requiredResult = try #require(result)
        #expect(requiredResult.fetchState.isError)
        #expect(requiredResult.fetchedAt == nil)
        #expect(requiredResult.value == nil)
        #expect(tubeServiceAPI.fetchDailyLineTimelineCallCount == 1)
    }

    @Test
    func refreshStaleTimeline() async {
        // Given
        var clock = FakeClock(initialTime: .now)
        let tubeServiceAPI = StubTubeServiceAPIClient()
        let model = makeStore(
            tubeServiceAPI: tubeServiceAPI,
            now: { clock.currentTime },
            featureFlags: { .statusHistoryEnabled }
        )

        // Initial fetch
        await model.refreshTimelineIfStale(for: .victoria)
        #expect(model.timelineData(for: .victoria)?.fetchedAt == clock.initialTime)
        #expect(tubeServiceAPI.fetchDailyLineTimelineCallCount == 1)

        // After 29 minutes (no change - NOT stale)
        clock.addingMinutes(29)
        await model.refreshTimelineIfStale(for: .victoria)
        #expect(model.timelineData(for: .victoria)?.fetchedAt == clock.initialTime)  // No change
        #expect(tubeServiceAPI.fetchDailyLineTimelineCallCount == 1)  // No change

        // After 30 minutes (fetch expected - IS now stale)
        clock.addingMinutes(30)
        await model.refreshTimelineIfStale(for: .victoria)
        #expect(tubeServiceAPI.fetchDailyLineTimelineCallCount == 2)
    }

    @Test
    func historyNotRequestedWhenStatusHistoryDisabled() async {
        // Given – status history feature flag is off by default
        let tubeServiceAPI = StubTubeServiceAPIClient()
        let model = makeStore(tubeServiceAPI: tubeServiceAPI, now: { .now })

        // When
        await model.refreshTimelineIfStale(for: .victoria)
        await model.refreshTimeline(for: .victoria)
        await model.refreshDisruptionSummaryIfStale()
        await model.refreshDisruptionSummary()

        // Then
        #expect(tubeServiceAPI.fetchDailyLineTimelineCallCount == 0)
        #expect(tubeServiceAPI.fetchDailyLineDisruptionSummaryCallCount == 0)
        #expect(model.timelineData(for: .victoria) == nil)
        #expect(model.disruptionCountsByLineID.isEmpty)
    }

    // MARK: - Tube Service Plus

    @Test
    func tubeServiceAPINotRequestedWithoutTubeServicePlus() async {
        // Given
        let tflAPI = StubTflAPIClient()
        let tubeServiceAPI = StubTubeServiceAPIClient()
        let model = makeStore(
            tflAPI: tflAPI,
            tubeServiceAPI: tubeServiceAPI,
            now: { .now },
            featureFlags: { .statusHistoryEnabled },
            hasTubeServicePlus: { false }
        )

        // When
        await model.refreshIfStale(for: .live)
        await model.refresh(for: .live)
        await model.refreshTimelineIfStale(for: .victoria)
        await model.refreshTimeline(for: .victoria)
        // The summary is requested in an unstructured task, so call it directly rather than waiting on that task.
        await model.refreshDisruptionSummary()

        // Then – TfL line statuses are still fetched, but nothing is requested from the Tube Service API
        #expect(tflAPI.fetchCurrentLineStatusesCallCount == 2)
        #expect(tubeServiceAPI.fetchDailyLineDisruptionSummaryCallCount == 0)
        #expect(tubeServiceAPI.fetchDailyLineTimelineCallCount == 0)
        #expect(model.timelineData(for: .victoria) == nil)
    }

    @Test
    func disruptionSummaryHiddenWhenTubeServicePlusLapses() async {
        // Given
        let subscription = StubSubscription()
        let tubeServiceAPI = StubTubeServiceAPIClient()
        tubeServiceAPI.stubbedDailyLineDisruptionSummary = .success200(
            .init(
                operationalDate: .now,
                timezone: "Europe/London",
                startsAt: .now,
                endsAt: .now,
                lines: ["central": [.init(lineId: .central, observedAt: .now, transition: .disruptionStarted, statuses: [])]]
            )
        )
        let model = makeStore(
            tubeServiceAPI: tubeServiceAPI,
            now: { .now },
            featureFlags: { .statusHistoryEnabled },
            hasTubeServicePlus: { subscription.hasTubeServicePlus }
        )
        await model.refreshDisruptionSummary()
        #expect(model.disruptionCountsByLineID == [.central: 1])
        #expect(model.disruptionSnapshots(for: .central) != nil)

        // When
        subscription.hasTubeServicePlus = false

        // Then
        #expect(model.disruptionCountsByLineID.isEmpty)
        #expect(model.disruptionSnapshots(for: .central) == nil)
    }

    // MARK: - requiresRefresh(for:)

    @Test
    func requiresRefreshWhenNoLiveDataLoaded() async {
        // Given
        let model = makeStore(now: { .now })

        // When / Then
        let payload = LineStatusNotificationPayload(lineID: .victoria, eventType: .disruptionStarted, severity: .severeDelays)
        #expect(model.requiresRefresh(for: payload) == true)
    }

    @Test
    func requiresRefreshWhenDisruptionStartedAndLineAtGoodService() async {
        // Given
        let tflAPI = StubTflAPIClient()
        tflAPI.stubbedLineStatuses = .success200([Line(id: .victoria, lineStatuses: [.goodService])])
        let model = makeStore(tflAPI: tflAPI, now: { .now })
        await model.refreshLineStatuses(for: .live)

        // When / Then
        let payload = LineStatusNotificationPayload(lineID: .victoria, eventType: .disruptionStarted, severity: .severeDelays)
        #expect(model.requiresRefresh(for: payload) == true)
    }

    @Test
    func doesNotRequireRefreshWhenDisruptionStartedAndLineAlreadyDisrupted() async {
        // Given
        let tflAPI = StubTflAPIClient()
        tflAPI.stubbedLineStatuses = .success200([
            Line(id: .victoria, lineStatuses: [LineStatus(statusSeverity: .severeDelays, statusSeverityDescription: nil, reason: nil, disruption: nil)])
        ])
        let model = makeStore(tflAPI: tflAPI, now: { .now })
        await model.refreshLineStatuses(for: .live)

        // When / Then
        let payload = LineStatusNotificationPayload(lineID: .victoria, eventType: .disruptionStarted, severity: .severeDelays)
        #expect(model.requiresRefresh(for: payload) == false)
    }

    @Test
    func requiresRefreshWhenServiceResumedAndLineStillDisrupted() async {
        // Given
        let tflAPI = StubTflAPIClient()
        tflAPI.stubbedLineStatuses = .success200([
            Line(id: .victoria, lineStatuses: [LineStatus(statusSeverity: .severeDelays, statusSeverityDescription: nil, reason: nil, disruption: nil)])
        ])
        let model = makeStore(tflAPI: tflAPI, now: { .now })
        await model.refreshLineStatuses(for: .live)

        // When / Then
        let payload = LineStatusNotificationPayload(lineID: .victoria, eventType: .serviceResumed, severity: .goodService)
        #expect(model.requiresRefresh(for: payload) == true)
    }

    @Test
    func doesNotRequireRefreshWhenServiceResumedAndLineAlreadyAtGoodService() async {
        // Given
        let tflAPI = StubTflAPIClient()
        tflAPI.stubbedLineStatuses = .success200([Line(id: .victoria, lineStatuses: [.goodService])])
        let model = makeStore(tflAPI: tflAPI, now: { .now })
        await model.refreshLineStatuses(for: .live)

        // When / Then
        let payload = LineStatusNotificationPayload(lineID: .victoria, eventType: .serviceResumed, severity: .goodService)
        #expect(model.requiresRefresh(for: payload) == false)
    }

    @Test
    func requiresRefreshWhenNotifiedLineNotInCache() async {
        // Given – only jubilee is in the cache, not victoria
        let tflAPI = StubTflAPIClient()
        tflAPI.stubbedLineStatuses = .success200([Line(id: .jubilee, lineStatuses: [.goodService])])
        let model = makeStore(tflAPI: tflAPI, now: { .now })
        await model.refreshLineStatuses(for: .live)

        // When / Then
        let payload = LineStatusNotificationPayload(lineID: .victoria, eventType: .disruptionStarted, severity: .severeDelays)
        #expect(model.requiresRefresh(for: payload) == true)
    }

    @Test
    func requiresRefreshWhenDisruptionChangedEvenIfLineAlreadyDisrupted() async {
        // Given – store already reflects a disruption
        let tflAPI = StubTflAPIClient()
        tflAPI.stubbedLineStatuses = .success200([
            Line(id: .victoria, lineStatuses: [LineStatus(statusSeverity: .severeDelays, statusSeverityDescription: nil, reason: nil, disruption: nil)])
        ])
        let model = makeStore(tflAPI: tflAPI, now: { .now })
        await model.refreshLineStatuses(for: .live)

        // When / Then – disruption_changed always triggers a refresh since details may have changed
        let payload = LineStatusNotificationPayload(lineID: .victoria, eventType: .disruptionChanged, severity: .severeDelays)
        #expect(model.requiresRefresh(for: payload) == true)
    }

    @Test
    func requiresRefreshWhenEventTypeIsUnknown() async throws {
        // Given – store reflects good service
        let tflAPI = StubTflAPIClient()
        tflAPI.stubbedLineStatuses = .success200([Line(id: .victoria, lineStatuses: [.goodService])])
        let model = makeStore(tflAPI: tflAPI, now: { .now })
        await model.refreshLineStatuses(for: .live)

        // When – payload from a future server event type the client doesn't recognise
        let payload = LineStatusNotificationPayload(
            userInfo: ["line_id": "victoria", "event_type": "future_unknown_type", "severity": 6]
        )

        // Then – unknown event type defaults to refreshing to be safe
        let requiredPayload = try #require(payload)
        #expect(requiredPayload.eventType == nil)
        #expect(model.requiresRefresh(for: requiredPayload) == true)
    }

    // MARK: - Helpers

    private func makeStore(
        tflAPI: StubTflAPIClient = StubTflAPIClient(),
        tubeServiceAPI: any TubeServiceAPIClientType = StubTubeServiceAPIClient(),
        now: @escaping () -> Date,
        featureFlags: @escaping () -> FeatureFlags = { .default },
        hasTubeServicePlus: @escaping @MainActor () -> Bool = { true }
    ) -> LineStatusDataStore {
        LineStatusDataStore(
            tflAPI: tflAPI,
            tubeServiceAPI: tubeServiceAPI,
            now: now,
            featureFlags: featureFlags,
            hasTubeServicePlus: hasTubeServicePlus
        )
    }
}

/// Lets a test end the subscription after the store has captured it: a sendable closure can't capture a `var` that
/// changes later.
@MainActor
private final class StubSubscription {
    var hasTubeServicePlus = true
}

/// Holds each disruption summary fetch until the test responds, so a line change can land while one is running.
@MainActor
private final class HeldSummaryTubeServiceAPIClient: TubeServiceAPIClientType {
    private(set) var fetchDailyLineDisruptionSummaryCallCount = 0
    private var heldFetch: CheckedContinuation<DailyDisruptionSummary, Never>?
    private var fetchStartWaiter: CheckedContinuation<Void, Never>?

    func waitForFetchToStart() async {
        guard heldFetch == nil else { return }
        await withCheckedContinuation { fetchStartWaiter = $0 }
    }

    func respond(with summary: DailyDisruptionSummary) {
        heldFetch?.resume(returning: summary)
        heldFetch = nil
    }

    nonisolated func fetchDailyLineTimeline(lineID: TrainLineID, operationalDate: Date?) async throws -> HTTPResponse<DailyLineTimeline> {
        throw HTTPError.invalidRequestURL
    }

    nonisolated func fetchDailyLineDisruptionSummary(operationalDate: Date?) async throws -> HTTPResponse<DailyDisruptionSummary> {
        .success200(await holdSummaryFetch())
    }

    private func holdSummaryFetch() async -> DailyDisruptionSummary {
        fetchDailyLineDisruptionSummaryCallCount += 1
        return await withCheckedContinuation { continuation in
            heldFetch = continuation
            fetchStartWaiter?.resume()
            fetchStartWaiter = nil
        }
    }
}

private extension FeatureFlags {
    static let statusHistoryEnabled = FeatureFlags(isStatusHistoryEnabled: true)
}

private extension Line {
    static let victoriaGoodService = Line(id: .victoria, lineStatuses: [.goodService])
    static let victoriaSevereDelays = Line(
        id: .victoria,
        lineStatuses: [LineStatus(statusSeverity: .severeDelays, statusSeverityDescription: nil, reason: nil, disruption: nil)]
    )
}

private extension DailyDisruptionSummary {
    static func summary(disruptedLineIDs: [TrainLineID]) -> DailyDisruptionSummary {
        DailyDisruptionSummary(
            operationalDate: .now,
            timezone: "Europe/London",
            startsAt: .now,
            endsAt: .now,
            lines: Dictionary(
                uniqueKeysWithValues: disruptedLineIDs.map { lineID in
                    (lineID.rawValue, [LineStatusSnapshot(lineId: lineID, observedAt: .now, transition: .disruptionStarted, statuses: [])])
                }
            )
        )
    }
}
