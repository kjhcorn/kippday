import SwiftUI
import SwiftData

struct TodoSection: View {
    let day: Date
    let todos: [Todo]

    @Environment(\.modelContext) private var context
    @State private var newTitle = ""
    @State private var showOtherDay = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionLabel(title: "오늘 할 일", symbol: "checklist")
                Spacer()
                Button { showOtherDay = true } label: {
                    Label("다른 날", systemImage: "calendar.badge.plus").font(.jua(.caption))
                }
                .tint(Theme.ink)
            }

            VStack(alignment: .leading, spacing: 14) {
                ForEach(todos) { todo in
                    Button {
                        todo.isDone.toggle()
                        todo.isDone ? Haptics.done() : Haptics.undo()
                    } label: {
                        HStack(spacing: 12) {
                            CheckStamp(isOn: todo.isDone, size: 28)
                            Text(todo.title)
                                .font(.jua(.body))
                                .strikethrough(todo.isDone)
                                .foregroundStyle(Theme.ink.opacity(todo.isDone ? 0.5 : 1))
                            Spacer(minLength: 0)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button("삭제", systemImage: "trash", role: .destructive) { context.delete(todo) }
                    }
                }

                HStack(spacing: 12) {
                    Image(systemName: "plus").font(.system(size: 13, weight: .black))
                        .frame(width: 28, height: 28)
                        .overlay { Circle().strokeBorder(Theme.ink.opacity(0.5), style: StrokeStyle(lineWidth: 2, dash: [3, 3])) }
                    TextField("할 일 추가", text: $newTitle)
                        .font(.jua(.body))
                        .submitLabel(.done)
                        .onSubmit(add)
                }
            }
            .padding(16)
            .sticker()
        }
        .sheet(isPresented: $showOtherDay) { TodoDaySheet(start: day) }
    }

    private func add() {
        let title = newTitle.trimmingCharacters(in: .whitespaces)
        guard !title.isEmpty else { return }
        context.insert(Todo(title: title, date: day))
        newTitle = ""
    }
}
