import SwiftUI

/// 이모지 한 칸. 누르면 키보드 대신 이모지 선택창이 열린다.
struct EmojiField: View {
    @Binding var emoji: String
    @State private var open = false

    var body: some View {
        Button { open = true } label: {
            Text(emoji).font(.jua(.title)).frame(width: 56, height: 44)
        }
        .buttonStyle(.plain)
        .popover(isPresented: $open) {
            EmojiGrid { emoji = $0; open = false }
                .presentationCompactAdaptation(.popover)
        }
    }
}

private struct EmojiGrid: View {
    let pick: (String) -> Void

    // ponytail: 직접 고른 목록. 더 필요하면 항목만 추가
    private static let groups: [(String, [String])] = [
        ("생활", "⏰ ☀️ 🌙 🛏️ 🛁 🚿 🪥 🧼 🧺 🧹 🍳 🥗 🍎 🥛 ☕️ 💧 💊 🧘 🪴 📖 📝 🗓️ 💌 🧴".split(separator: " ").map(String.init)),
        ("운동", "🏃 🚶 🚴 🏊 🏋️ 🤸 🧗 ⚽️ 🏀 🎾 🥾 🛹 🥊 🧎 💪 🦵".split(separator: " ").map(String.init)),
        ("공부·일", "📚 ✏️ 💻 🎓 🧠 🔬 🧮 🗂️ 📈 💼 🖥️ 📱 🎯 ✅ 🔍 🗣️".split(separator: " ").map(String.init)),
        ("취미", "🎨 🎵 🎸 🎹 🎬 📷 🎮 🧶 🪡 🍰 🍳 ✈️ 🌳 🐶 🐱 ⛺️".split(separator: " ").map(String.init)),
        ("마음", "✨ ⭐️ 🌈 ❤️ 💛 💚 💙 💜 🔥 🌸 🍀 😊 😴 🙏 🎉 🌟".split(separator: " ").map(String.init)),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Self.groups, id: \.0) { name, items in
                    Text(name).font(.jua(.caption)).foregroundStyle(.secondary)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 8) {
                        ForEach(items, id: \.self) { e in
                            Button { pick(e) } label: { Text(e).font(.system(size: 28)) }.buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(14)
        }
        .frame(width: 300, height: 360)
    }
}
