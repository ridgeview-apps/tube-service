import Models
import Shared
import SwiftUI

public struct LineStatusListView: View {

    public enum Action {
        case selectLine(Line)
        case reorderFavourites([TrainLineID])
        case removeFavourites([TrainLineID])
    }

    public let loadingState: LoadingState
    public let lines: [Line]
    public let favouriteLineIDs: [TrainLineID]
    public let disruptionCountsByLineID: [TrainLineID: Int]
    public let refreshDate: Date?

    public let onAction: (Action) -> Void
    @Binding var selectedFilterOption: LineStatusFilterOption
    @Binding var selectedDate: Date
    @Binding var selectedWeekendDayFilter: WeekendDayFilter

    private var favourites: [Line] { lines.favouritesOnly(matching: favouriteLineIDs) }
    private var disruptions: [Line] { lines.disruptionsOnly().removingLineIDs(favouriteLineIDs) }
    private var otherLines: [Line] { lines.goodServiceOnly().removingLineIDs(favouriteLineIDs) }

    @State private var isOtherLinesSectionExpanded = false
    @State private var editMode: EditMode = .inactive
    @Environment(\.clock) private var clock

    private var canReorderFavourites: Bool { favourites.count > 1 }

    public init(
        loadingState: LoadingState,
        lines: [Line],
        favouriteLineIDs: [TrainLineID],
        disruptionCountsByLineID: [TrainLineID: Int],
        refreshDate: Date?,
        onAction: @escaping (Action) -> Void,
        selectedFilterOption: Binding<LineStatusFilterOption>,
        selectedDate: Binding<Date>,
        selectedWeekendDayFilter: Binding<WeekendDayFilter>
    ) {
        self.loadingState = loadingState
        self.lines = lines
        self.favouriteLineIDs = favouriteLineIDs
        self.disruptionCountsByLineID = disruptionCountsByLineID
        self.refreshDate = refreshDate
        self.onAction = onAction
        self._selectedFilterOption = selectedFilterOption
        self._selectedDate = selectedDate
        self._selectedWeekendDayFilter = selectedWeekendDayFilter
    }

    public var body: some View {
        List {
            Section {
                loadingStatusView
                lineStatusCells
            } header: {
                LineStatusFilterHeader(
                    refreshDate: refreshDate,
                    selectedFilterOption: $selectedFilterOption,
                    selectedDate: $selectedDate,
                    selectedWeekendDayFilter: $selectedWeekendDayFilter
                )
            }
            .listRowInsets(.init(top: 4, leading: 16, bottom: 4, trailing: 16))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.defaultBackground)
        }
        .accessibilityIdentifier(AccessibilityID.LineStatus.list)
        .defaultMaxWidthWithFullBackground()
        .listStyle(.plain)
        .contentMargins(.bottom, 24, for: .scrollContent)
        .environment(\.defaultMinListRowHeight, 0)
        .environment(\.editMode, $editMode)
        .onChange(of: selectedFilterOption) {
            isOtherLinesSectionExpanded = false
            editMode = .inactive
        }
        .onChange(of: favourites.isEmpty) {
            if favourites.isEmpty { editMode = .inactive }
        }
    }

    private var loadingStatusView: some View {
        LoadingStatusView(
            loadingState: loadingState
        )
        .defaultLoadingStatusStyle()
        .frame(height: loadingState == .loaded ? 0 : nil)
    }

    @ViewBuilder private var lineStatusCells: some View {
        if shouldShowLineStatusCells {
            favouriteLineCells
            disruptionLineCells
            otherLineCells
        }
    }

    @ViewBuilder
    private var favouriteLineCells: some View {
        if !favourites.isEmpty {
            sectionLabel(.lineStatusSectionFavourites, systemImage: "star.fill") {
                EditModeButton(editMode: $editMode)
                    .accessibilityIdentifier(AccessibilityID.LineStatus.editFavouritesButton)
            }
            tappableStatusCells(with: favourites, isEditable: true)
                .onMove(perform: moveFavourites)
                .onDelete(perform: removeFavourites)
                .moveDisabled(!canReorderFavourites)
                // Empty swipe actions replace onDelete's swipe-to-delete, so lines are only removable from
                // edit mode. Toggling deleteDisabled with edit mode instead stops the delete controls animating in.
                .swipeActions {}
        }
    }

    private func moveFavourites(fromOffsets source: IndexSet, toOffset destination: Int) {
        var reorderedLineIDs = favourites.map(\.id)
        reorderedLineIDs.move(fromOffsets: source, toOffset: destination)
        onAction(.reorderFavourites(reorderedLineIDs))
    }

    private func removeFavourites(atOffsets offsets: IndexSet) {
        let removedLineIDs = offsets.map { favourites[$0].id }
        withAnimation { onAction(.removeFavourites(removedLineIDs)) }
    }

    @ViewBuilder
    private var disruptionLineCells: some View {
        if !disruptions.isEmpty {
            sectionLabel(.lineStatusSectionDisruptions, systemImage: "exclamationmark.triangle.fill")
            tappableStatusCells(with: disruptions)
        }
    }

    @ViewBuilder
    private var otherLineCells: some View {
        if !otherLines.isEmpty {
            if otherLines.count == 1 {
                sectionLabel(.lineStatusSectionOtherLines, systemImage: "checkmark.circle.fill")
                tappableStatusCells(with: otherLines)
            } else {
                collapsibleOtherLinesSectionLabel
                if isOtherLinesSectionExpanded {
                    tappableStatusCells(with: otherLines)
                } else {
                    // The summary card expands the lines too, as it's the larger tap target
                    Button(action: toggleOtherLinesSection) {
                        otherLinesSummaryCell
                    }
                    .buttonStyle(.borderless)
                }
            }
        }
    }

    private func toggleOtherLinesSection() {
        withAnimation(.easeInOut) { isOtherLinesSectionExpanded.toggle() }
    }

    private var collapsibleOtherLinesSectionLabel: some View {
        Button(action: toggleOtherLinesSection) {
            HStack(spacing: 8) {
                LineGroupSectionHeader(title: .lineStatusSectionOtherLines, imageName: "checkmark.circle.fill")
                    .secondarySectionHeaderStyle()
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .rotationEffect(.degrees(isOtherLinesSectionExpanded ? 90 : 0))
            }
            .contentShape(.rect)
            .padding(.top, 8)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(.isHeader)
        .accessibilityValue(
            Text(
                isOtherLinesSectionExpanded
                    ? .lineStatusSectionOtherLinesAccessibilityExpanded
                    : .lineStatusSectionOtherLinesAccessibilityCollapsed
            )
        )
    }

    private func sectionLabel(_ title: LocalizedStringResource, systemImage: String? = nil) -> some View {
        sectionLabel(title, systemImage: systemImage) { EmptyView() }
    }

    private func sectionLabel(
        _ title: LocalizedStringResource,
        systemImage: String?,
        @ViewBuilder trailingContent: () -> some View
    ) -> some View {
        HStack(spacing: 4) {
            LineGroupSectionHeader(title: title, imageName: systemImage)
                .secondarySectionHeaderStyle()
                .accessibilityAddTraits(.isHeader)
            Spacer()
            trailingContent()
                .font(.footnote.weight(.semibold))
        }
        .padding(.top, 8)
    }

    private func tappableStatusCells(with lines: [Line], isEditable: Bool = false) -> some DynamicViewContent {
        ForEach(lines) { line in
            tappableStatusCell(for: line, isEditable: isEditable)
        }
    }

    private func tappableStatusCell(for line: Line, isEditable: Bool) -> some View {
        Button {
            // Editable rows are drag targets while editing, so don't navigate away
            guard !(isEditable && editMode.isEditing) else { return }
            onAction(.selectLine(line))
        } label: {
            LineStatusCell(
                style: .singleLine(line, isFavourite: false),  // The Favourites section label marks them instead
                showsAccessory: true,
                animatedAccessoryImage: true,
                historyIndicator: historyIndicator(for: line)
            )
            .frame(minHeight: 56)
            .cardStyle()
            .id(statusCellAnimationID(for: line))
        }
        .buttonStyle(.borderless)
        .accessibilityIdentifier(
            isEditable
                ? AccessibilityID.LineStatus.favouriteLine(line.id.rawValue)
                : AccessibilityID.LineStatus.line(line.id.rawValue)
        )
    }

    private func statusCellAnimationID(for line: Line) -> some Hashable {
        "\(line.id)_\(selectedFilterOption)_\(refreshDate ?? .distantPast)"
    }

    private func historyIndicator(for line: Line) -> LineStatusHistoryIndicator? {
        guard selectedFilterOption == .today else { return nil }
        return line.historyIndicator(disruptionCountsByLineID: disruptionCountsByLineID)
    }

    private var shouldShowLineStatusCells: Bool {
        switch selectedFilterOption {
        case .today, .tomorrow, .thisWeekend:
            return true
        case .future:
            return isValidFutureDate
        }
    }

    private var isValidFutureDate: Bool {
        guard let startOfTomorrow = Calendar.london.startOfNextDay(after: clock.now) else {
            return true
        }
        return selectedDate >= startOfTomorrow
    }

    private var otherLinesSummaryCell: some View {
        LineStatusCell(
            style: .multiLine(otherLines),
            showsAccessory: true
        )
        .cardStyle()
        .frame(minHeight: 76)
    }
}

// MARK: - Previews

import ModelStubs

private struct WrapperView: View {
    let loadingState: LoadingState
    let lines: [Line]
    var favouriteLineIDs: [TrainLineID] = []
    var disruptionCountsByLineID: [TrainLineID: Int] = [:]
    var refreshDate: Date? = .now
    @State var selectedFilterOption: LineStatusFilterOption = .today
    @State var selectedDate: Date = .now
    @State var selectedWeekendDayFilter: WeekendDayFilter = .both

    var body: some View {
        NavigationStack {
            LineStatusListView(
                loadingState: loadingState,
                lines: lines,
                favouriteLineIDs: favouriteLineIDs,
                disruptionCountsByLineID: disruptionCountsByLineID,
                refreshDate: refreshDate,
                onAction: { _ in },
                selectedFilterOption: $selectedFilterOption,
                selectedDate: $selectedDate,
                selectedWeekendDayFilter: $selectedWeekendDayFilter
            )
            .navigationTitle("Preview")
        }
    }
}

#Preview("Loaded state") {
    WrapperView(
        loadingState: .loaded,
        lines: ModelStubs.lineStatusesToday.sortedByStatusSeverity(),
        favouriteLineIDs: [.jubilee, .northern, .metropolitan],
        disruptionCountsByLineID: Dictionary(uniqueKeysWithValues: TrainLineID.allCases.map { ($0, 2) })
    )
}

#Preview("Loading state") {
    WrapperView(
        loadingState: .loading,
        lines: ModelStubs.lineStatusesToday.sortedByStatusSeverity(),
        favouriteLineIDs: [.jubilee, .northern]
    )
}

#Preview("Error state") {
    WrapperView(
        loadingState: .failure(errorMessage: "Sorry, something went wrong"),
        lines: ModelStubs.lineStatusesToday.sortedByStatusSeverity(),
        favouriteLineIDs: [.jubilee, .northern]
    )
}

#Preview("Date picker visible") {
    WrapperView(
        loadingState: .loaded,
        lines: [],
        favouriteLineIDs: [.jubilee, .northern],
        selectedFilterOption: .future
    )
}

#Preview("All good service - no favourites") {
    WrapperView(
        loadingState: .loaded,
        lines: ModelStubs.lineStatusesToday.sortedByStatusSeverity()
    )
}

#Preview("Weekend filter") {
    WrapperView(
        loadingState: .loaded,
        lines: ModelStubs.lineStatusesToday.sortedByStatusSeverity(),
        favouriteLineIDs: [],
        selectedFilterOption: .thisWeekend
    )
}
