import SwiftUI
import SwiftData

struct RoutineListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Routine.sortOrder) private var routines: [Routine]
    @State private var editing: Routine?
    @State private var adding = false
    @State private var showPro = false
    @State private var showLimit = false
    @AppStorage(Pro.key) private var pro = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(routines) { routine in
                    Button { editing = routine } label: {
                        HStack(spacing: 12) {
                            Text(routine.emoji).font(.jua(.title2))
                            VStack(alignment: .leading) {
                                Text(routine.name).foregroundStyle(.primary)
                                Text("\(routine.timeSlot.title) · \(Weekday.summary(routine.weekdays))" + (routine.reminderMinutes.map { String(format: " · 🔔 %02d:%02d", $0 / 60, $0 % 60) } ?? ""))
                                    .font(.jua(.caption)).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .onMove(perform: move)
                .onDelete { offsets in offsets.map { routines[$0] }.forEach(context.delete) }
            }
            .overlay {
                if routines.isEmpty {
                    ContentUnavailableView("아직 루틴이 없어요", systemImage: "plus.circle",
                                           description: Text("오른쪽 위 + 버튼으로 첫 루틴을 만들어 보세요."))
                }
            }
            .warmBackground()
            .navigationTitle("루틴")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { EditButton() }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("추가", systemImage: "plus") {
                        if pro || routines.count < Pro.freeRoutineLimit { adding = true }
                        else if Sales.proEnabled { showPro = true } else { showLimit = true }
                    }
                }
            }
            .sheet(isPresented: $showPro) { ProSheet() }
            .alert("루틴은 \(Pro.freeRoutineLimit)개까지 만들 수 있어요", isPresented: $showLimit) {
                Button("확인", role: .cancel) {}
            } message: { Text("안 쓰는 루틴을 지우면 새로 만들 수 있어요.") }
            .sheet(isPresented: $adding) {
                RoutineEditView(routine: nil, nextOrder: (routines.map(\.sortOrder).max() ?? -1) + 1)
            }
            .sheet(item: $editing) { RoutineEditView(routine: $0, nextOrder: 0) }
        }
    }

    private func move(from source: IndexSet, to destination: Int) {
        var list = routines
        list.move(fromOffsets: source, toOffset: destination)
        for (i, routine) in list.enumerated() { routine.sortOrder = i }
    }
}
