/// TfL's bus stop feed, whose positions are usually closer to the real stop than NaPTAN's.
public enum TfLBusStopFeed {

    public struct MissingColumns: Error, CustomStringConvertible {
        public let columns: [String]

        public var description: String { "TfL's bus stop feed has no \(columns.joined(separator: ", ")) column" }
    }

    /// Each stop's grid position by NaPTAN ID, from the CSV at `tfl.gov.uk/tfl/syndication/feeds/bus-stops.csv`.
    public static func positions(csv: String) throws -> [String: GridPosition] {
        var records = CSV.records(in: csv)
        guard !records.isEmpty else { return [:] }

        let header = records.removeFirst()
        let requiredColumns = ["Naptan_Atco", "Location_Easting", "Location_Northing"]
        let missingColumns = requiredColumns.filter { !header.contains($0) }
        guard missingColumns.isEmpty else { throw MissingColumns(columns: missingColumns) }

        let indexes = Dictionary(header.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
        let positions = records.compactMap { record -> (String, GridPosition)? in
            func value(_ column: String) -> String? {
                guard let index = indexes[column], index < record.count, !record[index].isEmpty else { return nil }
                return record[index]
            }
            guard let atcoCode = value("Naptan_Atco"),
                let easting = value("Location_Easting").flatMap(Double.init),
                let northing = value("Location_Northing").flatMap(Double.init)
            else { return nil }
            return (atcoCode, GridPosition(easting: easting, northing: northing))
        }
        return Dictionary(positions, uniquingKeysWith: { first, _ in first })
    }
}
