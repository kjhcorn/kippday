import SwiftUI
import SwiftData

/// 플래너 카테고리 목록 편집 (추가 / 수정 / 순서 / 삭제)
struct PlannerLabelsSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \PlannerLabel.sortOrder) private var labels: [PlannerLabel]
    @Query private var slots: [PlannerSlot]
    @State private var editing: PlannerLabel?
    @State private var adding = false
    @State private var deleting: PlannerLabel?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(labels) { label in
                        Button { editing = label } label: {
                            HStack(spacing: 12) {
                                RoundedRectangle(cornerRadius: 6).fill(label.color).frame(width: 28, height: 28)
                                    .overlay { RoundedRectangle(cornerRadius: 6).stroke(Theme.ink, lineWidth: 1.5) }
                                Text("\(label.emoji) \(label.name)").foregroundStyle(Theme.ink)
                            }
                        }
                    }
                    .onMove(perform: move)
                    .onDelete { offsets in deleting = offsets.first.map { labels[$0] } }
                    Button("카테고리 추가", systemImage: "plus") { adding = true }
                } footer: {
                    Text("삭제하면 그 카테고리로 칠해 둔 칸도 함께 지워져요.")
                }
            }
            .warmBackground()
            .navigationTitle("플래너 카테고리")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { EditButton() }
                ToolbarItem(placement: .confirmationAction) { Button("완료") { dismiss() } }
            }
            .sheet(isPresented: $adding) {
                PlannerLabelEditSheet(label: nil, nextKey: (labels.map(\.key).max() ?? -1) + 1,
                                      nextOrder: (labels.map(\.sortOrder).max() ?? -1) + 1)
            }
            .sheet(item: $editing) { PlannerLabelEditSheet(label: $0, nextKey: 0, nextOrder: 0) }
            .confirmationDialog("이 카테고리를 삭제할까요?", isPresented: Binding(
                get: { deleting != nil }, set: { if !$0 { deleting = nil } }), titleVisibility: .visible) {
                Button("삭제", role: .destructive) {
                    guard let label = deleting else { return }
                    slots.filter { $0.category == label.key }.forEach(context.delete)
                    context.delete(label)
                }
            } message: {
                Text("칠해 둔 칸도 함께 지워져요.")
            }
        }
    }

    private func move(from source: IndexSet, to destination: Int) {
        var list = labels
        list.move(fromOffsets: source, toOffset: destination)
        for (i, label) in list.enumerated() { label.sortOrder = i }
    }
}

private struct PlannerLabelEditSheet: View {
    let label: PlannerLabel?
    let nextKey: Int
    let nextOrder: Int

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var emoji: String
    @State private var color: Color

    private static let swatches: [Color] = [
        Color(red: 0.45, green: 0.62, blue: 0.85), Color(red: 0.36, green: 0.72, blue: 0.45),
        Color(red: 0.96, green: 0.76, blue: 0.27), Color(red: 0.91, green: 0.47, blue: 0.29),
        Color(red: 0.88, green: 0.42, blue: 0.42), Color(red: 0.85, green: 0.58, blue: 0.75),
        Color(red: 0.60, green: 0.50, blue: 0.85), Color(red: 0.30, green: 0.70, blue: 0.75),
        Color(red: 0.55, green: 0.40, blue: 0.30), Color(red: 0.62, green: 0.62, blue: 0.66),
        Color(red: 0.55, green: 0.75, blue: 0.35), Color(red: 0.25, green: 0.30, blue: 0.50),
    ]

    init(label: PlannerLabel?, nextKey: Int, nextOrder: Int) {
        self.label = label
        self.nextKey = nextKey
        self.nextOrder = nextOrder
        _name = State(initialValue: label?.name ?? "")
        _emoji = State(initialValue: label?.emoji ?? "✨")
        _color = State(initialValue: label?.color ?? Self.swatches[0])
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        EmojiField(emoji: $emoji)
                        TextField("이름 (예: 공부)", text: $name)
                    }
                }

                Section("색상") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                        ForEach(Self.swatches.indices, id: \.self) { i in
                            Button { color = Self.swatches[i] } label: {
                                Circle().fill(Self.swatches[i]).frame(width: 36, height: 36)
                                    .overlay { Circle().stroke(Theme.ink, lineWidth: 2) }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                    ColorPicker("직접 고르기", selection: $color, supportsOpacity: false)
                    HStack {
                        Text("미리보기")
                        Spacer()
                        RoundedRectangle(cornerRadius: 6).fill(color).frame(width: 44, height: 26)
                            .overlay { RoundedRectangle(cornerRadius: 6).stroke(Theme.ink, lineWidth: 1.5) }
                    }
                }
            }
            .warmBackground()
            .navigationTitle(label == nil ? "새 카테고리" : "카테고리 수정")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("취소") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("저장", action: save).disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        let icon = emoji.isEmpty ? "✨" : emoji
        if let label {
            label.name = trimmed
            label.emoji = icon
            label.setColor(color)
        } else {
            let new = PlannerLabel(key: nextKey, name: trimmed, emoji: icon, rgb: (0, 0, 0), sortOrder: nextOrder)
            new.setColor(color)
            context.insert(new)
        }
        dismiss()
    }
}
