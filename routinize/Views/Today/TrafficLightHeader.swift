import SwiftUI

struct TrafficLightHeader: View {
    let light: TrafficLight
    let done: Int
    let total: Int
    let day: Date

    private var showsProgress: Bool { total > 0 && light != .rest && light != .vacation }
    private var ko: Locale { Locale(identifier: "ko_KR") }

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 18) {
                MoodFace(light: light).frame(width: 92, height: 92)
                VStack(alignment: .leading, spacing: 3) {
                    Text(day.formatted(.dateTime.weekday(.wide).locale(ko)))
                        .font(.jua(.subheadline))
                        .foregroundStyle(Theme.ink.opacity(0.65))
                    Text(day.formatted(.dateTime.month().day().locale(ko)))
                        .font(.jua(size: 32))
                        .foregroundStyle(Theme.ink)
                    Text(light.title)
                        .font(.jua(.subheadline))
                        .foregroundStyle(Theme.ink)
                }
                Spacer(minLength: 0)
            }

            if showsProgress {
                HStack(spacing: 12) {
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Theme.card)
                            Capsule().fill(light.color)
                                .frame(width: max(14, g.size.width * CGFloat(done) / CGFloat(total)))
                        }
                        .overlay { Capsule().stroke(Theme.ink, lineWidth: 2) }
                    }
                    .frame(height: 16)
                    Text("\(done)/\(total)")
                        .font(.jua(.subheadline))
                        .foregroundStyle(Theme.ink)
                }
                .animation(.spring(duration: 0.5, bounce: 0.3), value: done)
            }
        }
        .padding(18)
        .sticker(tint: light.color.opacity(0.28), radius: 28, depth: 5)
    }
}
