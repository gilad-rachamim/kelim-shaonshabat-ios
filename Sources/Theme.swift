import SwiftUI
import AVFoundation

extension Color {
    private static func dyn(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(uiColor: UIColor { t in
            let v = t.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: 1)
        })
    }
    static let dawn = dyn(0xFFF6EC, 0x0D0A1F)
    static let card = dyn(0xFFFFFF, 0x1E1940)
    static let sunrise = dyn(0xA43E08, 0xFFAB6B)
    static let fill = dyn(0xA8430C, 0xB4480C)       // רקע לכיתוב לבן
    static let night = dyn(0x211654, 0x171044)
}

struct BigButton: View {
    let title: String
    let icon: String
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.title3.bold())
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 34)
                .padding(.vertical, 12)
                .foregroundStyle(.white)
                .background(Color.fill, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// השמעה בתוך האפליקציה עם טבעת שמתרוקנת: כך נשמע, וכך נפסק לבד.
@MainActor
final class Preview: ObservableObject {
    @Published var started: Date?
    var length: TimeInterval = 29
    private var player: AVAudioPlayer?
    private var end: Task<Void, Never>?

    func toggle(_ sound: String) {
        if started != nil { stop(); return }
        guard let url = Bundle.main.url(forResource: sound, withExtension: "wav"), let p = try? AVAudioPlayer(contentsOf: url) else { return }
        player = p
        length = p.duration
        p.play()
        started = Date()
        end = Task { [weak self] in
            try? await Task.sleep(for: .seconds(p.duration))
            if !Task.isCancelled { self?.stop() }
        }
    }

    func stop() {
        end?.cancel()
        player?.stop()
        player = nil
        started = nil
    }
}

struct HalfMinuteRing: View {
    let started: Date
    let length: TimeInterval
    var body: some View {
        TimelineView(.periodic(from: started, by: 0.25)) { context in
            let left = max(0, length - context.date.timeIntervalSince(started))
            ZStack {
                Circle().stroke(Color.sunrise.opacity(0.2), lineWidth: 10)
                Circle().trim(from: 0, to: left / length).stroke(Color.sunrise, style: StrokeStyle(lineWidth: 10, lineCap: .round)).rotationEffect(.degrees(-90))
                Text(verbatim: "\(Int(left.rounded(.up)))").font(.title2.bold()).monospacedDigit()
            }
            .frame(width: 90, height: 90)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("נפסק לבד בעוד \(Int(left.rounded(.up))) שניות")
        }
    }
}
