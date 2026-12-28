import Foundation

public struct DateTimeTriggerEvent: Codable, Hashable, Sendable {
    public var date: Date

    public init(date: Date) {
        self.date = date
    }
}

public struct DateTimeTrigger: Codable, Hashable, Sendable {
    public var repeatInterval: TimeInterval?
    public var year: Set<Int>?
    public var month: Set<Int>?
    public var day: Set<Int>?
    public var weekday: Set<Int>?
    public var hour: Set<Int>?
    public var minute: Set<Int>?
    public var second: Set<Int>?

    public init(repeatInterval: TimeInterval? = nil,
                year: Set<Int>? = nil,
                month: Set<Int>? = nil,
                day: Set<Int>? = nil,
                weekday: Set<Int>? = nil,
                hour: Set<Int>? = nil,
                minute: Set<Int>? = nil,
                second: Set<Int>? = nil) {
        self.repeatInterval = repeatInterval.map { max(1, $0) }
        self.year = year
        self.month = month
        self.day = day
        self.weekday = weekday
        self.hour = hour
        self.minute = minute
        self.second = second
    }
}

public struct DateTimeTriggerRecognizer: Sendable {
    private var firstSeen = [DateTimeTrigger: Date]()
    private var lastFired = [DateTimeTrigger: Date]()

    public init() {}

    public mutating func recognize(_ event: DateTimeTriggerEvent,
                                   trigger: DateTimeTrigger,
                                   calendar: Calendar = .current) -> Bool {
        if let interval = trigger.repeatInterval {
            return recognizeRepeat(event.date, interval: interval, trigger: trigger)
        }
        guard trigger.matches(event.date, calendar: calendar) else { return false }
        let currentSecond = event.date.timeIntervalSince1970.rounded(.down)
        if lastFired[trigger]?.timeIntervalSince1970.rounded(.down) == currentSecond { return false }
        lastFired[trigger] = event.date
        return true
    }

    private mutating func recognizeRepeat(_ date: Date,
                                          interval: TimeInterval,
                                          trigger: DateTimeTrigger) -> Bool {
        if let last = lastFired[trigger] {
            guard date.timeIntervalSince(last) >= interval else { return false }
            lastFired[trigger] = date
            return true
        }
        guard let start = firstSeen[trigger] else {
            firstSeen[trigger] = date
            return false
        }
        guard date.timeIntervalSince(start) >= interval else { return false }
        lastFired[trigger] = date
        return true
    }
}

private extension DateTimeTrigger {
    func matches(_ date: Date, calendar: Calendar) -> Bool {
        let parts = calendar.dateComponents([.year, .month, .day, .weekday, .hour, .minute, .second],
                                            from: date)
        return contains(year, parts.year)
            && contains(month, parts.month)
            && contains(day, parts.day)
            && contains(weekday, parts.weekday.map { $0 - 1 })
            && contains(hour, parts.hour)
            && contains(minute, parts.minute)
            && contains(second, parts.second)
    }

    func contains(_ values: Set<Int>?, _ value: Int?) -> Bool {
        guard let values, let value else { return true }
        return values.contains(value)
    }
}
