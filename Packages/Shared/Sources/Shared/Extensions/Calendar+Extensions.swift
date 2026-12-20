import Foundation

public extension Calendar {

    static func iso8601(in timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = timeZone
        return calendar
    }

    // London's time zone, not the device's: TfL's days run on London time, so "tomorrow" starts at midnight in London.
    static let london: Calendar = iso8601(in: .london)

    func weekendInterval(onOrAfter date: Date) -> DateInterval? {
        dateIntervalOfWeekend(containing: date) ?? nextWeekend(startingAfter: date)
    }

    func startOfNextDay(after date: Date) -> Date? {
        let startOfDay = Calendar.london.startOfDay(for: date)
        return Calendar.london.date(byAdding: .day, value: 1, to: startOfDay)
    }

    func weekdayDateComponent(for date: Date) -> Int? {
        dateComponents([.weekday], from: date).weekday
    }

    func isDateInSunday(_ date: Date) -> Bool {
        // See https://developer.apple.com/documentation/foundation/nsdatecomponents/1410442-weekday
        // 1 = Sunday, 7 = Saturday
        weekdayDateComponent(for: date) == 1
    }
}
