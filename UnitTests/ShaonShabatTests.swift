import XCTest
import AVFoundation
import UserNotifications
@testable import ShaonShabat

final class ShaonShabatTests: XCTestCase {
    private var cal: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Jerusalem")!
        return c
    }

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ min: Int = 0) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    func testStoreRequirements() {
        let info = Bundle.main.infoDictionary ?? [:]
        XCTAssertEqual(info["CFBundleDisplayName"] as? String, "שעון לשבת")
        XCTAssertEqual((info["UISupportedInterfaceOrientations"] as? [String])?.count, 4)
    }

    /// iOS מחליף בצליל ברירת מחדל קובץ של 30 שניות ומעלה
    func testSoundsAreBundledAndUnderThirtySeconds() throws {
        for (name, _) in Alarm.sounds {
            let url = try XCTUnwrap(Bundle.main.url(forResource: name, withExtension: "wav"), name)
            let file = try AVAudioFile(forReading: url)
            let seconds = Double(file.length) / file.fileFormat.sampleRate
            XCTAssertGreaterThan(seconds, 25, name)
            XCTAssertLessThan(seconds, 30, name)
            XCTAssertEqual(file.fileFormat.streamDescription.pointee.mFormatID, kAudioFormatLinearPCM, name)
        }
    }

    func testWeeklyShabbatRing() {
        // 26.12.2026 הוא שבת
        let rings = Planner.rings([Alarm()], now: date(2026, 12, 26, 12), calendar: cal)
        XCTAssertEqual(rings.count, 1)
        XCTAssertTrue(rings[0].repeats)
        XCTAssertEqual(rings[0].components.weekday, 7)
        XCTAssertEqual(rings[0].next, date(2027, 1, 2, 7, 30))
    }

    func testExtraRingsCrossMidnight() {
        var a = Alarm(weekday: 7, hour: 23, minute: 58, extra: 2)
        let rings = Planner.rings([a], now: date(2026, 12, 22), calendar: cal)
        XCTAssertEqual(rings.map { [$0.components.weekday!, $0.components.hour!, $0.components.minute!] },
                       [[7, 23, 58], [1, 0, 1], [1, 0, 4]])
        a.on = false
        XCTAssertTrue(Planner.rings([a], now: date(2026, 12, 22), calendar: cal).isEmpty)
    }

    func testOneTimeAlarm() {
        let a = Alarm(weekday: nil, hour: 8, minute: 0, weekly: false, date: date(2027, 4, 22, 8), extra: 1)
        let before = Planner.rings([a], now: date(2027, 4, 1), calendar: cal)
        XCTAssertEqual(before.count, 2)
        XCTAssertFalse(before[0].repeats)
        XCTAssertEqual(before[1].next, date(2027, 4, 22, 8, 3))
        XCTAssertFalse(a.isSpent(at: date(2027, 4, 22, 8, 1), calendar: cal))
        XCTAssertTrue(a.isSpent(at: date(2027, 4, 22, 8, 4), calendar: cal))
        XCTAssertTrue(Planner.rings([a], now: date(2027, 5, 1), calendar: cal).isEmpty)
    }

    func testFridayNightAndDstChange() {
        let friday = Alarm(weekday: 6, hour: 22, minute: 0)
        XCTAssertEqual(friday.nextFire(after: date(2027, 3, 24), calendar: cal), date(2027, 3, 26, 22))
        // שבת אחרי שינוי השעון עדיין ב-07:30 לפי השעון
        XCTAssertEqual(Alarm().nextFire(after: date(2027, 3, 26, 12), calendar: cal), date(2027, 3, 27, 7, 30))
    }

    func testNeverOverPendingLimit() {
        let many = (0..<Alarm.maxAlarms).map { Alarm(weekday: 7, hour: 6, minute: $0, extra: 2) }
        XCTAssertLessThanOrEqual(Planner.rings(many, now: Date(), calendar: cal).count, Alarm.pendingLimit)
        let tooMany = (0..<40).map { Alarm(weekday: 7, hour: 6, minute: $0, extra: 2) }
        XCTAssertEqual(Planner.rings(tooMany, now: Date(), calendar: cal).count, Alarm.pendingLimit)
    }

    func testSavedAlarmsDecode() throws {
        let a = Alarm(weekday: nil, weekly: false, date: date(2027, 1, 1, 7), label: "חג")
        XCTAssertEqual(try JSONDecoder().decode(Alarm.self, from: JSONEncoder().encode(a)), a)
    }

    func testNotificationCarriesOurSound() {
        let c = Store.content(sound: "birds", title: "")
        XCTAssertEqual(c.title, "שבת שלום")
        XCTAssertNotNil(c.sound)
    }
}
