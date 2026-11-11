import SwiftUI

/// 오늘의 "신호등 친구". 못 지킨 날도 슬프지 않고 그저 조용한 표정이다.
struct MoodFace: View {
    let light: TrafficLight

    private var sleepy: Bool { light == .rest || light == .vacation }

    var body: some View {
        GeometryReader { g in
            let w = g.size.width
            let stroke = StrokeStyle(lineWidth: max(3, w * 0.04), lineCap: .round)
            ZStack {
                Circle().fill(light.color)
                Circle().stroke(Theme.ink, lineWidth: 3)

                ForEach([-1.0, 1.0], id: \.self) { side in
                    eye(w, stroke).position(x: w * (0.5 + 0.17 * side), y: w * 0.42)
                }
                if light == .green {
                    ForEach([-1.0, 1.0], id: \.self) { side in
                        Circle().fill(Color.pink.opacity(0.4)).frame(width: w * 0.13)
                            .position(x: w * (0.5 + 0.27 * side), y: w * 0.58)
                    }
                }
                mouth(w).stroke(Theme.ink, style: stroke)
                if sleepy {
                    Text("z").font(.jua(size: w * 0.2))
                        .foregroundStyle(Theme.ink).position(x: w * 0.95, y: w * 0.08)
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .animation(.spring(duration: 0.4, bounce: 0.4), value: light)
    }

    @ViewBuilder
    private func eye(_ w: CGFloat, _ stroke: StrokeStyle) -> some View {
        if sleepy {
            Circle().trim(from: 0, to: 0.5).stroke(Theme.ink, style: stroke).frame(width: w * 0.13, height: w * 0.13)
        } else {
            Circle().fill(Theme.ink).frame(width: w * 0.1, height: w * 0.1)
        }
    }

    private func mouth(_ w: CGFloat) -> Path {
        Path { p in
            switch light {
            case .green:
                p.move(to: CGPoint(x: w * 0.34, y: w * 0.58))
                p.addQuadCurve(to: CGPoint(x: w * 0.66, y: w * 0.58), control: CGPoint(x: w * 0.5, y: w * 0.82))
            case .red:
                p.addEllipse(in: CGRect(x: w * 0.45, y: w * 0.63, width: w * 0.1, height: w * 0.1))
            case .rest, .vacation:
                p.move(to: CGPoint(x: w * 0.42, y: w * 0.64))
                p.addQuadCurve(to: CGPoint(x: w * 0.58, y: w * 0.64), control: CGPoint(x: w * 0.5, y: w * 0.72))
            case .yellow, .none:
                p.move(to: CGPoint(x: w * 0.38, y: w * 0.66))
                p.addLine(to: CGPoint(x: w * 0.62, y: w * 0.66))
            }
        }
    }
}
