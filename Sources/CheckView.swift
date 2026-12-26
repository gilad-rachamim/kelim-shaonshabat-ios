import SwiftUI
import UserNotifications

/// מה שהאפליקציה יכולה לקרוא מהטלפון נבדק לבד; את השאר (שקט, ריכוז, עוצמה) iOS לא חושף, ולכן מסמנים ביד.
struct CheckView: View {
    @EnvironmentObject private var store: Store
    @State private var done: Set<Int> = []
    @State private var testAt: Date?

    private let manual = [
        ("bell.fill", "הטלפון לא על שקט (מתג או כפתור הצד)"),
        ("moon.fill", "מצב ריכוז או שינה כבוי, או שהאפליקציה מותרת בו"),
        ("speaker.wave.3.fill", "עוצמת הצלצול גבוהה (הגדרות, צלילים)"),
        ("airpodspro", "בלי אוזניות ובלי בלוטות׳ מחוברים"),
        ("bolt.fill", "הטלפון על המטען"),
    ]

    var body: some View {
        List {
            Section("נבדק אוטומטית") {
                auto(store.permission == .authorized, "מותר לשלוח התראות", "אין הרשאה להתראות")
                auto(store.soundAllowed, "צליל להתראות מופעל", "הצליל כבוי בהגדרות ההתראות")
                auto(!store.summaryOn, "ההתראות מגיעות מיד", "״סיכום מתוזמן״ פעיל ועלול לעכב")
                auto(store.pending > 0, "צלצולים רשומים בטלפון: \(store.pending)", "אין צלצולים רשומים")
            }
            Section("בדקו בעצמכם") {
                ForEach(manual.indices, id: \.self) { i in
                    Button { if done.contains(i) { done.remove(i) } else { done.insert(i) } } label: {
                        HStack {
                            Image(systemName: done.contains(i) ? "checkmark.circle.fill" : "circle").font(.title2).foregroundStyle(Color.sunrise)
                            Label(manual[i].1, systemImage: manual[i].0).foregroundStyle(Color.primary)
                        }
                    }
                    .accessibilityAddTraits(done.contains(i) ? .isSelected : [])
                }
            }
            Section {
                BigButton(title: "צלצול ניסיון בעוד 10 שניות", icon: "bell.and.waves.left.and.right") {
                    testAt = Date().addingTimeInterval(10)
                    Task { await store.testRing(sound: store.alarms.first?.sound ?? "bells") }
                }
                .accessibilityIdentifier("testRing")
                if testAt != nil {
                    Text("עכשיו נעלו את הטלפון והמתינו. כך בדיוק יישמע בשבת. אם לא שמעתם, עברו על הרשימה.")
                        .font(.headline)
                }
            }
            Section("מה לא עובד") { LimitsText() }
        }
        .navigationTitle("בדיקה לפני שבת")
        .navigationBarTitleDisplayMode(.inline)
        .task { await store.readStatus() }
    }

    private func auto(_ ok: Bool, _ yes: String, _ no: String) -> some View {
        Label {
            Text(verbatim: ok ? yes : no)
        } icon: {
            Image(systemName: ok ? "checkmark.seal.fill" : "exclamationmark.triangle.fill").foregroundStyle(ok ? Color.green : Color.orange)
        }
    }
}
