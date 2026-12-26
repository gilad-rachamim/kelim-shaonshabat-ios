import SwiftUI

struct EditView: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    @StateObject private var preview = Preview()
    @State private var alarm: Alarm
    @State private var time: Date
    @State private var date: Date

    init(alarm: Alarm) {
        _alarm = State(initialValue: alarm)
        _time = State(initialValue: Calendar.current.date(bySettingHour: alarm.hour, minute: alarm.minute, second: 0, of: Date()) ?? Date())
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
        _date = State(initialValue: max(alarm.date ?? tomorrow, Date()))
    }

    private var isNew: Bool { !store.alarms.contains { $0.id == alarm.id } }

    var body: some View {
        NavigationStack {
            Form {
                Section("מתי") {
                    Picker("יום", selection: $alarm.weekday) {
                        Text("ליל שבת").tag(Int?.some(6))
                        Text("שבת").tag(Int?.some(7))
                        Text("חג").tag(Int?.none)
                    }
                    .pickerStyle(.segmented)
                    if alarm.weekday == nil {
                        DatePicker("תאריך", selection: $date, in: Date()..., displayedComponents: .date)
                        Text(verbatim: Planner.hebrewDate(date)).foregroundStyle(.secondary)
                    }
                    DatePicker("שעה", selection: $time, displayedComponents: .hourAndMinute)
                        .datePickerStyle(.wheel)
                        .labelsHidden()
                        .environment(\.locale, Locale(identifier: "en_GB"))
                        .frame(maxWidth: .infinity)
                    if alarm.weekday != nil {
                        Toggle("כל שבוע", isOn: $alarm.weekly).tint(.fill)
                    }
                    if alarm.weekday == 6 {
                        Text("ליל שבת הוא ערב יום שישי. צלצול אחרי חצות בליל שבת בוחרים תחת ״שבת״.").font(.footnote)
                    }
                }
                Section("הצלצול") {
                    Picker("צליל", selection: $alarm.sound) {
                        ForEach(Alarm.sounds, id: \.0) { Text($0.1).tag($0.0) }
                    }
                    Button { preview.toggle(alarm.sound) } label: {
                        Label(preview.started == nil ? "השמיעו לי" : "עצרו", systemImage: preview.started == nil ? "play.fill" : "stop.fill")
                    }
                    .accessibilityIdentifier("listen")
                    if let started = preview.started {
                        HalfMinuteRing(started: started, length: preview.length).frame(maxWidth: .infinity)
                    }
                    Picker("צלצול חוזר", selection: $alarm.extra) {
                        Text("בלי").tag(0)
                        Text("שוב אחרי 3 דקות").tag(1)
                        Text("עוד פעמיים, כל 3 דקות").tag(2)
                    }
                    TextField("שם לצלצול (לא חובה)", text: $alarm.label)
                        .accessibilityIdentifier("label")
                }
                if !isNew {
                    Section {
                        Button("מחקו את הצלצול", role: .destructive) {
                            store.delete(alarm)
                            dismiss()
                        }
                        .accessibilityIdentifier("delete")
                    }
                }
            }
            .navigationTitle(isNew ? "צלצול חדש" : "עריכת צלצול")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("סגור") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("שמרו") { save() }.bold().accessibilityIdentifier("save") }
            }
            .onChange(of: alarm.sound) { _, _ in preview.stop() }
            .onDisappear { preview.stop() }
        }
    }

    private func save() {
        var a = alarm
        let cal = store.calendar
        a.hour = cal.component(.hour, from: time)
        a.minute = cal.component(.minute, from: time)
        a.on = true
        if a.weekday == nil {
            a.weekly = false
            a.date = cal.date(bySettingHour: a.hour, minute: a.minute, second: 0, of: date)
            if a.date.map({ $0 <= Date() }) ?? true { a.date = cal.date(byAdding: .day, value: 1, to: a.date ?? Date()) }
        } else if !a.weekly, let day = a.weekday {
            a.date = Planner.nextOccurrence(weekday: day, hour: a.hour, minute: a.minute, after: Date(), calendar: cal)
        } else {
            a.date = nil
        }
        store.save(a)
        dismiss()
    }
}
