import SwiftUI
import UserNotifications

/// הצלצולים נשמרים בטלפון בלבד, וכל שינוי נרשם מחדש אצל מערכת ההתראות של iOS.
@MainActor
final class Store: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    @Published private(set) var alarms: [Alarm] = []
    @Published private(set) var permission = UNAuthorizationStatus.notDetermined
    @Published private(set) var soundAllowed = true
    @Published private(set) var summaryOn = false
    @Published private(set) var pending = 0

    private let key = "alarms"
    private var syncing: Task<Void, Never>?
    private let center = UNUserNotificationCenter.current()
    var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = .current
        return c
    }

    private var fake: Bool {
        #if DEBUG
        return ProcessInfo.processInfo.environment["UITEST_FAKEAUTH"] != nil
        #else
        return false
        #endif
    }

    override init() {
        super.init()
        #if DEBUG
        if ProcessInfo.processInfo.environment["UITEST_RESET"] != nil {
            UserDefaults.standard.removeObject(forKey: key)
            center.removeAllPendingNotificationRequests()
        }
        #endif
        if let data = UserDefaults.standard.data(forKey: key), let saved = try? JSONDecoder().decode([Alarm].self, from: data) {
            alarms = saved
        }
        #if DEBUG
        if ProcessInfo.processInfo.environment["UITEST_SEED"] != nil {
            alarms = [Alarm(weekday: 6, hour: 23, minute: 15, label: "לפני השינה"),
                      Alarm(weekday: 7, hour: 7, minute: 30, extra: 1, label: "שחרית"),
                      Alarm(weekday: 7, hour: 16, minute: 30, sound: "birds", label: "לקום משנת צהריים")]
        }
        #endif
        center.delegate = self
    }

    var nextRing: Ring? { Planner.rings(alarms, now: Date(), calendar: calendar).first }

    func save(_ alarm: Alarm) {
        if let i = alarms.firstIndex(where: { $0.id == alarm.id }) { alarms[i] = alarm }
        else if alarms.count < Alarm.maxAlarms { alarms.append(alarm) }
        persist()
        Task {
            if alarm.on { await askPermission() }
            await sync()
        }
    }

    func delete(_ alarm: Alarm) {
        alarms.removeAll { $0.id == alarm.id }
        persist()
        Task { await sync() }
    }

    /// false = אי אפשר להדליק כמו שהוא (תאריך שעבר), צריך לערוך
    @discardableResult
    func setOn(_ alarm: Alarm, _ on: Bool) -> Bool {
        var a = alarm
        a.on = on
        if on && a.isSpent(at: Date(), calendar: calendar) {
            guard let day = a.weekday else { return false }
            a.date = Planner.nextOccurrence(weekday: day, hour: a.hour, minute: a.minute, after: Date(), calendar: calendar)
        }
        save(a)
        return true
    }

    func refresh() async {
        let now = Date()
        var changed = false
        for i in alarms.indices where alarms[i].on && alarms[i].isSpent(at: now, calendar: calendar) {
            alarms[i].on = false
            changed = true
        }
        if changed { persist() }
        await sync()
    }

    func askPermission() async {
        guard !fake else { return }
        if await center.notificationSettings().authorizationStatus == .notDetermined {
            _ = try? await center.requestAuthorization(options: [.alert, .sound])
        }
    }

    func readStatus() async {
        if fake {
            permission = .authorized
        } else {
            let s = await center.notificationSettings()
            permission = s.authorizationStatus
            soundAllowed = s.soundSetting != .disabled
            summaryOn = s.scheduledDeliverySetting == .enabled
        }
        pending = await center.pendingNotificationRequests().count
    }

    nonisolated static func content(sound: String, title: String) -> UNMutableNotificationContent {
        let c = UNMutableNotificationContent()
        c.title = title.isEmpty ? "שבת שלום" : title
        c.body = "הצלצול נפסק לבד. אין צורך לגעת בטלפון."
        c.sound = UNNotificationSound(named: UNNotificationSoundName("\(sound).wav"))
        return c
    }

    /// רישום אחד בכל רגע: שני רישומים במקביל היו יכולים להחזיר צלצול שנמחק
    private func sync() async {
        let previous = syncing
        let task = Task {
            await previous?.value
            await register()
        }
        syncing = task
        await task.value
    }

    private func register() async {
        // צלצול הניסיון נשאר
        let old = await center.pendingNotificationRequests().map(\.identifier).filter { $0 != "test" }
        center.removePendingNotificationRequests(withIdentifiers: old)
        for ring in Planner.rings(alarms, now: Date(), calendar: calendar) {
            let trigger = UNCalendarNotificationTrigger(dateMatching: ring.components, repeats: ring.repeats)
            let request = UNNotificationRequest(identifier: ring.id, content: Store.content(sound: ring.sound, title: ring.label), trigger: trigger)
            try? await center.add(request)
        }
        await readStatus()
    }

    func testRing(sound: String, seconds: Double = 10) async {
        await askPermission()
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        try? await center.add(UNNotificationRequest(identifier: "test", content: Store.content(sound: sound, title: "צלצול ניסיון"), trigger: trigger))
        await readStatus()
    }

    private func persist() {
        UserDefaults.standard.set(try? JSONEncoder().encode(alarms), forKey: key)
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
