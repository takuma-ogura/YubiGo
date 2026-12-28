import Foundation
import Testing
@testable import YubiGoCore

struct DateTimeTriggerRecognizerTests {
    @Test func recognizesSpecificDateTimeOncePerSecond() {
        var recognizer = DateTimeTriggerRecognizer()
        let trigger = DateTimeTrigger(hour: [10], minute: [0], second: [0])
        let calendar = utcCalendar
        let first = date("2026-05-26T10:00:00Z")
        let sameSecond = date("2026-05-26T10:00:00Z")
        let nextDay = date("2026-05-27T10:00:00Z")

        let firstResult = recognizer.recognize(DateTimeTriggerEvent(date: first),
                                               trigger: trigger,
                                               calendar: calendar)
        let duplicateResult = recognizer.recognize(DateTimeTriggerEvent(date: sameSecond),
                                                   trigger: trigger,
                                                   calendar: calendar)
        let nextDayResult = recognizer.recognize(DateTimeTriggerEvent(date: nextDay),
                                                 trigger: trigger,
                                                 calendar: calendar)

        #expect(firstResult)
        #expect(!duplicateResult)
        #expect(nextDayResult)
    }

    @Test func repeatsAfterInterval() {
        var recognizer = DateTimeTriggerRecognizer()
        let trigger = DateTimeTrigger(repeatInterval: 5)
        let calendar = utcCalendar

        let start = recognizer.recognize(DateTimeTriggerEvent(date: date("2026-05-26T10:00:00Z")),
                                         trigger: trigger,
                                         calendar: calendar)
        let early = recognizer.recognize(DateTimeTriggerEvent(date: date("2026-05-26T10:00:04Z")),
                                         trigger: trigger,
                                         calendar: calendar)
        let firstFire = recognizer.recognize(DateTimeTriggerEvent(date: date("2026-05-26T10:00:05Z")),
                                             trigger: trigger,
                                             calendar: calendar)
        let secondEarly = recognizer.recognize(DateTimeTriggerEvent(date: date("2026-05-26T10:00:09Z")),
                                               trigger: trigger,
                                               calendar: calendar)
        let secondFire = recognizer.recognize(DateTimeTriggerEvent(date: date("2026-05-26T10:00:10Z")),
                                              trigger: trigger,
                                              calendar: calendar)

        #expect(!start)
        #expect(!early)
        #expect(firstFire)
        #expect(!secondEarly)
        #expect(secondFire)
    }
}

private let utcCalendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    return calendar
}()

private func date(_ value: String) -> Date {
    ISO8601DateFormatter().date(from: value)!
}
