import Foundation
import SQLite3
import Synchronization

public struct BusStopDatabase: Sendable {

    public static let london = BusStopDatabase(connection: Connection(bundledDatabaseNamed: "londonBusStops"))

    private let connection: Connection

    private init(connection: Connection) {
        self.connection = connection
    }

    init(stops: [BusStop]) {
        self.init(connection: Connection(inMemoryDatabaseWith: stops, schemaFromBundledDatabaseNamed: "londonBusStops"))
    }

    /// Reads every stop, for tests that check the bundled database. The app queries only the stops it needs.
    func allStops() throws -> [BusStop] {
        try connection.readStops(where: "TRUE")
    }

    /// The stops with the given IDs, in the same order, skipping any that aren't found.
    public func stops(ids: [BusStop.ID]) -> [BusStop] {
        guard !ids.isEmpty else { return [] }
        let placeholders = Array(repeating: "?", count: ids.count).joined(separator: ", ")
        let stops = connection.stops(where: "id IN (\(placeholders))", ids.map { .text($0) })
        let stopsByID = Dictionary(stops.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return ids.compactMap { stopsByID[$0] }
    }

    /// The places whose nearest stop is within `radius` of `location`, nearest first.
    public func nearbyPlaces(to location: LocationCoordinate, within radius: Double, limit: Int) -> [BusPlace] {
        // A place within the radius can have stops beyond it, which must be grouped with it
        let places = stops(within: radius + BusPlace.maxSpan, of: location).groupedByPlace()
        return Array(places.prefix { ($0.distance ?? .infinity) <= radius }.prefix(limit))
    }

    /// The stops with the flag's 5-digit code, usually one.
    public func stops(code: String) -> [BusStop] {
        connection.stops(where: "stop_code = ?", [.text(code)], orderedBy: "id")
    }

    /// The places with stops whose name, or name and area, has a word starting with each word of `query`. Names with
    /// the words together and in order come first, then other name matches. Then near `location`, nearest first;
    /// without one, names starting with `query`, then A–Z.
    public func searchPlaces(matching query: String, near location: LocationCoordinate?, limit: Int) -> [BusPlace] {
        let words = query.filter { !Self.apostrophes.contains($0) }.split { !$0.isLetter && !$0.isNumber }
        guard !words.isEmpty else { return [] }
        let terms = words.map { "\"\($0)\"*" }.joined(separator: " ")
        let phrase = "\"\(words.joined(separator: " "))\"*"
        let matchingRowIDs = "SELECT rowid FROM stops_search WHERE stops_search MATCH ?"
        let (ordering, orderingParameters) =
            if let location {
                Self.distanceOrdering(from: location)
            } else {
                Self.startsWithOrdering(words.joined(separator: " "))
            }
        let stops = connection.stops(
            where: "rowid IN (\(matchingRowIDs))",
            [.text(terms)],
            orderedBy: "rowid NOT IN (\(matchingRowIDs)), rowid NOT IN (\(matchingRowIDs)), \(ordering)",
            [.text("name : (\(phrase))"), .text("name : (\(terms))")] + orderingParameters,
            limit: Self.maxSearchStops
        )
        let places = stops.map { NearbyBusStop($0, distance: location?.distance(to: $0.location)) }.groupedByPlace()
        return Array(places.prefix(limit))
    }

    /// The route named exactly `text`, ignoring case, as it's displayed, e.g. "N73" for "n73".
    public func route(matching text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return nil }
        return connection.text("SELECT route FROM stop_routes WHERE route = ? LIMIT 1", [.text(trimmed)])
    }

    /// Every place with a stop on `route`. Near `location`, nearest first; without one, A–Z.
    public func places(onRoute route: String, near location: LocationCoordinate?) -> [BusPlace] {
        let (ordering, orderingParameters) = location.map(Self.distanceOrdering(from:)) ?? ("name, locality", [])
        let stops = connection.stops(
            where: "rowid IN (SELECT stop_rowid FROM stop_routes WHERE route = ?)",
            [.text(route)],
            orderedBy: ordering,
            orderingParameters
        )
        return stops.map { NearbyBusStop($0, distance: location?.distance(to: $0.location)) }.groupedByPlace()
    }

    /// The stop across the road, when the stop's place has just one other stop.
    public func oppositeStop(of stop: BusStop) -> BusStop? {
        let place = stops(within: BusPlace.maxSpan, of: stop.location)
            .groupedByPlace()
            .first { place in place.stops.contains { $0.stop.id == stop.id } }
        guard let place, place.stops.count == 2 else { return nil }
        return place.stops.first { $0.stop.id != stop.id }?.stop
    }

    /// The stops inside `bounds`, nearest its centre first, so a `limit` drops those at the edges.
    public func stops(in bounds: LocationBounds, limit: Int) -> [BusStop] {
        let (ordering, orderingParameters) = Self.distanceOrdering(from: bounds.center)
        return connection.stops(
            where: "lat BETWEEN ? AND ? AND lon BETWEEN ? AND ?",
            [
                .real(bounds.southWest.lat),
                .real(bounds.northEast.lat),
                .real(bounds.southWest.lon),
                .real(bounds.northEast.lon)
            ],
            orderedBy: ordering,
            orderingParameters,
            limit: limit
        )
    }

    private static let minimumMetresPerDegree = 110_574.0
    private static let maxSearchStops = 200
    private static let apostrophes: Set<Character> = ["'", "’"]

    private static func distanceOrdering(from location: LocationCoordinate) -> (String, [Parameter]) {
        let lonScale = cos(location.lat * .pi / 180)
        return (
            "(lat - ?) * (lat - ?) + (lon - ?) * (lon - ?) * ? * ?",
            [.real(location.lat), .real(location.lat), .real(location.lon), .real(location.lon), .real(lonScale), .real(lonScale)]
        )
    }

    private static func startsWithOrdering(_ text: String) -> (String, [Parameter]) {
        ("replace(name, '''', '') NOT LIKE ?, name, locality", [.text(text + "%")])
    }

    private func stops(within radius: Double, of location: LocationCoordinate) -> [NearbyBusStop] {
        let latSpan = radius / Self.minimumMetresPerDegree
        let lonSpan = latSpan / cos(location.lat * .pi / 180)
        let candidates = connection.stops(
            where: "lat BETWEEN ? AND ? AND lon BETWEEN ? AND ?",
            [
                .real(location.lat - latSpan),
                .real(location.lat + latSpan),
                .real(location.lon - lonSpan),
                .real(location.lon + lonSpan)
            ]
        )
        return
            candidates
            .map { (stop: $0, distance: location.distance(to: $0.location)) }
            .filter { $0.distance <= radius }
            .sorted { $0.distance < $1.distance }
            .map { NearbyBusStop($0.stop, distance: $0.distance) }
    }
}

// MARK: - SQLite

private enum Parameter {
    case text(String?)
    case real(Double)
    case integer(Int)
}

private struct SQLiteError: Error, CustomStringConvertible {
    let description: String

    init(_ message: String, in database: OpaquePointer?) {
        description = "\(message): \(database.map { String(cString: sqlite3_errmsg($0)) } ?? "no database")"
    }
}

// A broken bundled database is a build mistake, so errors fail loudly in debug but read as no stops in release.
private final class Connection: Sendable {

    private static let columns =
        "id, name, locality, letter, towards, stop_code, stop_area_id, lat, lon, bearing, is_hail_and_ride, routes"

    private let database: Mutex<OpaquePointer?>

    init(bundledDatabaseNamed name: String) {
        var database: OpaquePointer?
        do {
            database = try Self.openBundledDatabase(named: name)
        } catch {
            assertionFailure("Couldn't open \(name).sqlite: \(error)")
        }
        self.database = Mutex(database)
    }

    init(inMemoryDatabaseWith stops: [BusStop], schemaFromBundledDatabaseNamed name: String) {
        var database: OpaquePointer?
        do {
            let bundled = try Self.openBundledDatabase(named: name)
            defer { sqlite3_close(bundled) }
            // FTS5 creates its shadow tables along with the index, so copying them too would fail
            let schema = try Self.rows(
                """
                SELECT sql FROM sqlite_master WHERE sql IS NOT NULL
                AND name NOT IN (SELECT name FROM pragma_table_list WHERE type = 'shadow')
                """,
                in: bundled
            ) { row in
                sqlite3_column_text(row, 0).map { String(cString: $0) } ?? ""
            }

            guard sqlite3_open(":memory:", &database) == SQLITE_OK, let database else {
                throw SQLiteError("Couldn't open an in-memory database", in: database)
            }
            for statement in schema {
                _ = try Self.rows(statement, in: database) { _ in () }
            }
            let placeholders = Array(repeating: "?", count: 12).joined(separator: ", ")
            for stop in stops {
                _ = try Self.rows(
                    "INSERT INTO stops (\(Self.columns)) VALUES (\(placeholders))",
                    try Self.parameters(for: stop),
                    in: database
                ) { _ in () }
            }
            _ = try Self.rows("INSERT INTO stops_search(stops_search) VALUES ('rebuild')", in: database) { _ in () }
            _ = try Self.rows(
                "INSERT INTO stop_routes SELECT value, stops.rowid FROM stops, json_each(stops.routes)",
                in: database
            ) { _ in () }
        } catch {
            assertionFailure("Couldn't build an in-memory copy of \(name).sqlite: \(error)")
        }
        self.database = Mutex(database)
    }

    deinit {
        database.withLock { _ = sqlite3_close($0) }
    }

    func stops(
        where condition: String,
        _ parameters: [Parameter],
        orderedBy ordering: String? = nil,
        _ orderingParameters: [Parameter] = [],
        limit: Int? = nil
    ) -> [BusStop] {
        do {
            return try readStops(where: condition, parameters, orderedBy: ordering, orderingParameters, limit: limit)
        } catch {
            assertionFailure("Couldn't read bus stops: \(error)")
            return []
        }
    }

    func text(_ sql: String, _ parameters: [Parameter]) -> String? {
        do {
            return try database.withLock { database in
                guard let database else { throw SQLiteError("The database isn't open", in: nil) }
                return try Self.rows(sql, parameters, in: database) { row in
                    sqlite3_column_text(row, 0).map { String(cString: $0) }
                }
                .first ?? nil
            }
        } catch {
            assertionFailure("Couldn't read bus stops: \(error)")
            return nil
        }
    }

    func readStops(
        where condition: String,
        _ parameters: [Parameter] = [],
        orderedBy ordering: String? = nil,
        _ orderingParameters: [Parameter] = [],
        limit: Int? = nil
    ) throws -> [BusStop] {
        var sql = "SELECT \(Self.columns) FROM stops WHERE \(condition)"
        var allParameters = parameters
        if let ordering {
            sql += " ORDER BY \(ordering)"
            allParameters += orderingParameters
        }
        if let limit {
            sql += " LIMIT ?"
            allParameters.append(.integer(limit))
        }
        return try database.withLock { database in
            guard let database else { throw SQLiteError("The database isn't open", in: nil) }
            return try Self.rows(sql, allParameters, in: database, row: Self.stop(at:))
        }
    }

    private static func openBundledDatabase(named name: String) throws -> OpaquePointer {
        guard let url = Bundle.module.url(forResource: name, withExtension: "sqlite") else {
            throw SQLiteError("Missing \(name).sqlite", in: nil)
        }
        var database: OpaquePointer?
        let flags = SQLITE_OPEN_READONLY | SQLITE_OPEN_URI
        guard sqlite3_open_v2("\(url.absoluteString)?immutable=1", &database, flags, nil) == SQLITE_OK, let database else {
            let error = SQLiteError("Couldn't open \(url.lastPathComponent)", in: database)
            sqlite3_close(database)
            throw error
        }
        return database
    }

    private static func rows<Row>(
        _ sql: String,
        _ parameters: [Parameter] = [],
        in database: OpaquePointer,
        row: (OpaquePointer) throws -> Row
    ) throws -> [Row] {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(database, sql, -1, &statement, nil) == SQLITE_OK, let statement else {
            throw SQLiteError("Couldn't prepare \(sql)", in: database)
        }
        defer { sqlite3_finalize(statement) }

        for (index, parameter) in zip(Int32(1)..., parameters) {
            let result =
                switch parameter {
                case .text(let text?): sqlite3_bind_text(statement, index, text, -1, Self.transient)
                case .text(nil): sqlite3_bind_null(statement, index)
                case .real(let value): sqlite3_bind_double(statement, index, value)
                case .integer(let value): sqlite3_bind_int64(statement, index, Int64(value))
                }
            guard result == SQLITE_OK else { throw SQLiteError("Couldn't bind \(sql)", in: database) }
        }

        var rows: [Row] = []
        var result = sqlite3_step(statement)
        while result == SQLITE_ROW {
            rows.append(try row(statement))
            result = sqlite3_step(statement)
        }
        guard result == SQLITE_DONE else { throw SQLiteError("Couldn't run \(sql)", in: database) }
        return rows
    }

    // SQLITE_TRANSIENT, a macro Swift can't import, which makes SQLite copy the text
    private static var transient: sqlite3_destructor_type { unsafeBitCast(-1, to: sqlite3_destructor_type.self) }

    private static func stop(at row: OpaquePointer) throws -> BusStop {
        func text(_ column: Int32) -> String? {
            sqlite3_column_text(row, column).map { String(cString: $0) }
        }
        guard let id = text(0), let name = text(1), let routesJSON = text(11) else {
            throw SQLiteError("A stop is missing its ID, name or routes", in: nil)
        }
        return BusStop(
            id: id,
            name: name,
            locality: text(2),
            letter: text(3),
            towards: text(4),
            stopCode: text(5),
            stopAreaID: text(6),
            location: LocationCoordinate(lat: sqlite3_column_double(row, 7), lon: sqlite3_column_double(row, 8)),
            bearing: text(9),
            isHailAndRide: sqlite3_column_int(row, 10) != 0,
            routes: try JSONDecoder().decode([String].self, from: Data(routesJSON.utf8))
        )
    }

    private static func parameters(for stop: BusStop) throws -> [Parameter] {
        [
            .text(stop.id),
            .text(stop.name),
            .text(stop.locality),
            .text(stop.letter),
            .text(stop.towards),
            .text(stop.stopCode),
            .text(stop.stopAreaID),
            .real(stop.location.lat),
            .real(stop.location.lon),
            .text(stop.bearing),
            .integer(stop.isHailAndRide ? 1 : 0),
            .text(String(decoding: try JSONEncoder().encode(stop.routes), as: UTF8.self))
        ]
    }
}
