import SwiftUI

enum EffectKey {
    static let confetti = "confettiOn"
}

/// 화면 아래 양쪽에서 터져 올라가는 폭죽. 약 3초 뒤 모두 사라진다.
struct ConfettiView: View {
    private struct Piece {
        let originX: Double, angle: Double, speed: Double, spin: Double, size: Double
        let color: Color
    }

    private static let palette: [Color] = [
        Color(red: 0.91, green: 0.47, blue: 0.29), Color(red: 0.96, green: 0.76, blue: 0.27),
        Color(red: 0.36, green: 0.72, blue: 0.45), Color(red: 0.45, green: 0.62, blue: 0.85),
        Color(red: 0.85, green: 0.45, blue: 0.65),
    ]

    private static func make() -> [Piece] {
        (0..<100).map { i in
            let left = i % 2 == 0
            let degrees = left ? Double.random(in: 50...90) : Double.random(in: 90...130)
            return Piece(originX: left ? 0.15 : 0.85, angle: degrees * .pi / 180,
                         speed: .random(in: 500...950), spin: .random(in: -12...12),
                         size: .random(in: 7...13), color: palette.randomElement()!)
        }
    }

    @State private var start = Date()
    @State private var pieces = make()

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                let t = timeline.date.timeIntervalSince(start)
                for p in pieces {
                    var c = context
                    c.opacity = max(0, min(1, (2.8 - t) / 0.8))
                    c.translateBy(x: size.width * p.originX + cos(p.angle) * p.speed * t,
                                  y: size.height * 0.8 - sin(p.angle) * p.speed * t + 450 * t * t)
                    c.rotate(by: .radians(p.spin * t))
                    c.fill(Path(CGRect(x: -p.size / 2, y: -p.size / 4, width: p.size, height: p.size / 2)),
                           with: .color(p.color))
                }
            }
        }
        .allowsHitTesting(false)
    }
}
