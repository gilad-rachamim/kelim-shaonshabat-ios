import Foundation

/// צלצול אחד. weekday: ‏6 = שישי, ‏7 = שבת, ‏nil = תאריך (חג). date: הצלצול הראשון של צלצול חד-פעמי.
struct Alarm: Codable, Identifiable, Equatable {
    var id = UUID()
    var weekday: Int? = 7
    var hour = 7
    var minute = 30
    var weekly = true
    var date: Date? = nil
    var extra = 0              // כמה צלצולים נוספים, כל 3 דקות
    var sound = "bells"
    var label = ""
    var on = true

    static let gap = 3                     // דקות בין צלצול לצלצול הנוסף
    static let maxAlarms = 20              // 20 × 3 = 60, מתחת למגבלת 64 ההתראות הממתינות של iOS
    static let pendingLimit = 64
    static let sounds = [("bells", "פעמונים"), ("birds", "ציוץ בוקר"), ("classic", "שעון קלאסי")]

    var time: String { String(format: "%02d:%02d", hour, minute) }

    /// הצלצול הראשון שאחרי now; ‏nil אם זה צלצול חד-פעמי שעבר
    func nextFire(after now: Date, calendar: Calendar) -> Date? {
        if weekly, let weekday {
            return calendar.nextDate(after: now, matching: DateComponents(hour: hour, minute: minute, weekday: weekday),
                                     matchingPolicy: .nextTime)
        }
        guard let date else { return nil }
        return (0...extra).map { date.addingTimeInterval(Double($0 * Alarm.gap * 60)) }.first { $0 > now }
    }

    /// חד-פעמי שכל הצלצולים שלו כבר עברו
    func isSpent(at now: Date, calendar: Calendar) -> Bool { !weekly && nextFire(after: now, calendar: calendar) == nil }
}

/// התראה אחת שתימסר למערכת
struct Ring: Equatable {
    var id: String
    var components: DateComponents
    var repeats: Bool
    var sound: String
    var label: String
    var next: Date
}

enum Planner {
    static func rings(_ alarms: [Alarm], now: Date, calendar: Calendar) -> [Ring] {
        var out: [Ring] = []
        for alarm in alarms where alarm.on {
            for i in 0...max(0, alarm.extra) {
                let offset = i * Alarm.gap
                let id = "\(alarm.id.uuidString)-\(i)"
                if alarm.weekly, let weekday = alarm.weekday {
                    let total = alarm.hour * 60 + alarm.minute + offset     // עובר גם את חצות
                    let day = (weekday - 1 + total / 1440) % 7 + 1
                    let parts = DateComponents(hour: (total / 60) % 24, minute: total % 60, weekday: day)
                    guard let next = calendar.nextDate(after: now, matching: parts, matchingPolicy: .nextTime) else { continue }
                    out.append(Ring(id: id, components: parts, repeats: true, sound: alarm.sound, label: alarm.label, next: next))
                } else if let date = alarm.date {
                    let fire = date.addingTimeInterval(Double(offset * 60))
                    guard fire > now else { continue }
                    let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
                    out.append(Ring(id: id, components: parts, repeats: false, sound: alarm.sound, label: alarm.label, next: fire))
                }
            }
        }
        return Array(out.sorted { ($0.next, $0.id) < ($1.next, $1.id) }.prefix(Alarm.pendingLimit))
    }

    static func nextOccurrence(weekday: Int, hour: Int, minute: Int, after now: Date, calendar: Calendar) -> Date? {
        calendar.nextDate(after: now, matching: DateComponents(hour: hour, minute: minute, weekday: weekday), matchingPolicy: .nextTime)
    }

    static func dayName(_ date: Date, calendar: Calendar) -> String {
        ["", "יום ראשון", "יום שני", "יום שלישי", "יום רביעי", "יום חמישי", "יום שישי", "שבת"][calendar.component(.weekday, from: date)]
    }

    static func hebrewDate(_ date: Date, timeZone: TimeZone = .current) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .hebrew)
        f.locale = Locale(identifier: "he_IL@numbers=hebr")
        f.timeZone = timeZone
        f.dateFormat = "d בMMMM"
        return f.string(from: date)
    }
}
