import SwiftUI
import SwiftData

/// 오늘이 아닌 날짜에 할 일을 미리 넣거나 확인하는 시트.
struct TodoDaySheet: View {
    @State private var date: Date
    @Environment(\.dismiss) private var dismiss

    init(start: Date) { _date = State(initialValue: start) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    DatePicker("날짜", selection: $date, displayedComponents: .date)
                        .datePickerStyle(.graphical)
                        .padding(12).sticker()
                    DayTodos(day: date.dayStart).id(date.dayStart)
                }
                .padding(20)
            }
            .background { PaperBackground().ignoresSafeArea() }
            .navigationTitle("날짜별 할 일")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("완료") { dismiss() } } }
        }
        .font(.jua())
    }
}

private struct DayTodos: View {
    let day: Date
    @Environment(\.modelContext) private var context
    @Query private var todos: [Todo]
    @State private var title = ""

    init(day: Date) {
        self.day = day
        _todos = Query(filter: #Predicate<Todo> { $0.date == day }, sort: \Todo.createdAt)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(todos) { todo in
                HStack(spacing: 12) {
                    CheckStamp(isOn: todo.isDone, size: 28)
                    Text(todo.title).font(.jua(.body)).strikethrough(todo.isDone)
                    Spacer(minLength: 0)
                    Button { context.delete(todo) } label: { Image(systemName: "trash").foregroundStyle(Theme.ink.opacity(0.5)) }
                }
            }
            HStack(spacing: 12) {
                Image(systemName: "plus").font(.system(size: 13, weight: .black)).frame(width: 28, height: 28)
                TextField("이 날 할 일 추가", text: $title).font(.jua(.body)).submitLabel(.done).onSubmit(add)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .sticker()
    }

    private func add() {
        let t = title.trimmingCharacters(in: .whitespaces)
        guard !t.isEmpty else { return }
        context.insert(Todo(title: t, date: day))
        title = ""
    }
}
