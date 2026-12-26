import SwiftUI

enum Limits {
    static let lines = [
        "במצב שקט לא יישמע צליל.",
        "מצב ריכוז, ״נא לא להפריע״ או שינה משתיקים, אלא אם מרשים את האפליקציה בתוכו.",
        "עוצמת הצלצול נקבעת בטלפון. האפליקציה לא יכולה להגביר.",
        "אוזניות או רמקול בלוטות׳ מחוברים יקבלו את הצליל במקום הטלפון.",
        "טלפון כבוי או בלי סוללה לא מצלצל.",
        "האורך קבוע: עד חצי דקה. לצלצול ארוך יותר הוסיפו צלצול חוזר.",
    ]
}

struct LimitsText: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Limits.lines, id: \.self) { Text(verbatim: "• " + $0) }
        }
    }
}

struct GuideView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var page = 0

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Spacer()
                Button("דלג") { dismiss() }.font(.headline).accessibilityIdentifier("skip")
            }
            ScrollView {
                VStack(spacing: 18) {
                    Image(systemName: ["alarm.waves.left.and.right.fill", "plus.circle.fill", "exclamationmark.bubble.fill"][page])
                        .font(.system(size: 70))
                        .foregroundStyle(Color.sunrise)
                        .accessibilityHidden(true)
                    Text(["מצלצל חצי דקה, ושותק לבד", "קובעים לפני שבת", "חשוב לדעת: מה לא עובד"][page])
                        .font(.largeTitle.bold())
                    switch page {
                    case 0: Text("שעון מעורר לשבת ולחג: בשעה שקבעתם הטלפון מצלצל כחצי דקה ונפסק. לא לוחצים, לא מחליקים ולא נוגעים.").font(.title3)
                    case 1: Text("לוחצים ״הוסיפו צלצול״ ובוחרים יום ושעה. אז הטלפון יבקש רשות לשלוח התראות: הצלצול הוא התראה, ובלעדיה לא יישמע כלום.").font(.title3)
                    default: LimitsText().font(.body)
                    }
                    if page == 2 { Text("לפני שבת ראשונה עשו צלצול ניסיון במסך ״בדיקה לפני שבת״. בשאלה הלכתית שואלים את הרב.").font(.footnote) }
                }
                .multilineTextAlignment(page == 2 ? .leading : .center)
                .frame(maxWidth: .infinity)
            }
            Text(verbatim: "\(page + 1) / 3").font(.footnote).foregroundStyle(.secondary)
            BigButton(title: page == 2 ? "מתחילים" : "הבא", icon: page == 2 ? "checkmark" : "arrow.left") {
                if page == 2 { dismiss() } else { page += 1 }
            }
            .accessibilityIdentifier("next")
            Text("מיזם הכלים של גילעד רחמים · בחינם, בלי פרסומות").font(.footnote).foregroundStyle(.secondary)
        }
        .padding()
        .background(Color.dawn.ignoresSafeArea())
        .environment(\.layoutDirection, .rightToLeft)
    }
}
