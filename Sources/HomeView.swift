import SwiftUI
import UserNotifications

/// מסך אחד: הצלצול הבא למעלה, ומתחתיו ציר השבת מליל שבת עד היום.
struct HomeView: View {
    @EnvironmentObject private var store: Store
    @AppStorage("seenGuide") private var seenGuide = false
    @State private var editing: Alarm?
    @State private var showGuide = false

    private let sections: [(Int?, String, String)] = [(6, "ליל שבת (יום שישי)", "moon.stars.fill"), (7, "יום השבת", "sun.max.fill"), (nil, "חגים ותאריכים", "calendar")]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    header
                    if store.permission == .denied { deniedCard }
                    NavigationLink { CheckView() } label: { checkLink }
                        .accessibilityIdentifier("check")
                    if store.alarms.isEmpty {
                        Text("עוד אין צלצולים. בוחרים שעה לפני שבת, והטלפון יצלצל חצי דקה וישתוק לבד.")
                            .font(.title3)
                            .multilineTextAlignment(.center)
                            .padding(.vertical, 20)
                    }
                    ForEach(sections, id: \.1) { section in timeline(section) }
                }
                .padding()
            }
            .background(Color.dawn.ignoresSafeArea())
            .safeAreaInset(edge: .bottom) {
                Group {
                    if store.alarms.count < Alarm.maxAlarms {
                        BigButton(title: "הוסיפו צלצול", icon: "plus") { editing = Alarm() }
                            .accessibilityIdentifier("add")
                    } else {
                        Text(verbatim: "אפשר עד \(Alarm.maxAlarms) צלצולים. כדי להוסיף, מחקו אחד.").font(.headline)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(Color.dawn)
            }
            .navigationTitle("שעון לשבת")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { showGuide = true } label: { Image(systemName: "questionmark.circle") }
                        .accessibilityLabel("הסבר")
                }
            }
            .sheet(item: $editing) { EditView(alarm: $0) }
            .fullScreenCover(isPresented: $showGuide, onDismiss: { seenGuide = true }) { GuideView() }
            .onAppear { if !seenGuide { showGuide = true } }
        }
    }

    private var header: some View {
        VStack(spacing: 6) {
            if let ring = store.nextRing {
                Text("הצלצול הבא").font(.headline)
                Text(verbatim: String(format: "%02d:%02d", store.calendar.component(.hour, from: ring.next), store.calendar.component(.minute, from: ring.next)))
                    .font(.system(size: 76, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .accessibilityIdentifier("nextTime")
                Text(verbatim: "\(Planner.dayName(ring.next, calendar: store.calendar)), \(Planner.hebrewDate(ring.next))").font(.title3)
                Text("מצלצל חצי דקה ונפסק לבד").font(.subheadline.bold())
            } else {
                Image(systemName: "alarm").font(.system(size: 54))
                    .accessibilityHidden(true)
                Text("אין צלצול מתוכנן").font(.title2.bold())
            }
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 22)
        .padding(.horizontal, 12)
        .background(LinearGradient(colors: [.night, .fill], startPoint: .top, endPoint: .bottom), in: RoundedRectangle(cornerRadius: 28))
    }

    private var checkLink: some View {
        HStack {
            Image(systemName: "checklist").font(.title2)
            VStack(alignment: .leading) {
                Text("בדיקה לפני שבת").font(.headline)
                Text("שקט, ריכוז, עוצמה וצלצול ניסיון").font(.subheadline)
            }
            Spacer()
            Image(systemName: "chevron.forward").accessibilityHidden(true)
        }
        .multilineTextAlignment(.leading)
        .foregroundStyle(Color.primary)
        .padding()
        .background(Color.card, in: RoundedRectangle(cornerRadius: 18))
    }

    private var deniedCard: some View {
        VStack(spacing: 10) {
            Text("ההתראות כבויות, ולכן לא יהיה צלצול.").font(.headline)
            Button("פתחו את ההגדרות") {
                if let url = URL(string: UIApplication.openNotificationSettingsURLString) { UIApplication.shared.open(url) }
            }
            .font(.title3.bold())
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color.card, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.red, lineWidth: 3))
    }

    @ViewBuilder
    private func timeline(_ section: (Int?, String, String)) -> some View {
        let list = store.alarms.filter { $0.weekday == section.0 }
            .sorted { ($0.date ?? .distantPast, $0.hour, $0.minute) < ($1.date ?? .distantPast, $1.hour, $1.minute) }
        if !list.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                Label(section.1, systemImage: section.2).font(.title3.bold()).foregroundStyle(Color.sunrise).padding(.bottom, 8)
                ForEach(list) { alarm in
                    HStack(spacing: 10) {
                        VStack(spacing: 0) {
                            Rectangle().frame(width: 3)
                            Circle().frame(width: 14, height: 14)
                            Rectangle().frame(width: 3)
                        }
                        .foregroundStyle(Color.sunrise.opacity(alarm.on ? 1 : 0.3))
                        .accessibilityHidden(true)
                        row(alarm).padding(.vertical, 5)
                    }
                }
            }
        }
    }

    private func row(_ alarm: Alarm) -> some View {
        HStack {
            Button { editing = alarm } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: alarm.time).font(.system(.largeTitle, design: .rounded).bold()).monospacedDigit()
                    Text(verbatim: detail(alarm)).font(.subheadline)
                }
                .foregroundStyle(alarm.on ? Color.primary : Color.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("row-\(alarm.time)")
            Toggle("הצלצול של \(alarm.time) פעיל", isOn: Binding(get: { alarm.on }, set: { if !store.setOn(alarm, $0) { editing = alarm } }))
                .labelsHidden()
                .tint(.fill)
        }
        .padding(14)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 18))
    }

    private func detail(_ alarm: Alarm) -> String {
        var parts: [String] = []
        if !alarm.label.isEmpty { parts.append(alarm.label) }
        if alarm.weekly { parts.append("כל שבוע") }
        else if let date = alarm.date { parts.append("פעם אחת, \(Planner.hebrewDate(date))") }
        if alarm.extra > 0 { parts.append(alarm.extra == 1 ? "מצלצל שוב פעם אחת" : "מצלצל שוב פעמיים") }
        return parts.joined(separator: " · ")
    }
}
