import SwiftUI
import SwiftData

struct QuestionsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \ReflectionQuestion.sortOrder) private var questions: [ReflectionQuestion]
    @AppStorage(ReflectionDefaults.seededKey) private var seeded = false
    @State private var target: ReflectionQuestion?
    @State private var draft = ""
    @State private var showAlert = false
    @AppStorage(Pro.key) private var pro = false

    var body: some View {
        List {
            Section {
                ForEach(questions) { q in
                    Button(q.text) { target = q; draft = q.text; showAlert = true }.foregroundStyle(.primary)
                }
                .onDelete { offsets in offsets.map { questions[$0] }.forEach(context.delete) }
                Button("질문 추가", systemImage: "plus") { target = nil; draft = ""; showAlert = true }
            } footer: {
                Text(pro ? "회고를 쓸 때 이 중에서 하나가 무작위로 나와요. 모두 지우면 질문 없이 쓸 수 있어요." : "질문 편집은 프로 기능이에요. 지금은 기본 질문이 무작위로 나와요.")
            }
            .disabled(!pro)
        }
        .warmBackground()
        .navigationTitle("회고 질문")
        .onAppear(perform: seedOnce)
        .alert(target == nil ? "질문 추가" : "질문 수정", isPresented: $showAlert) {
            TextField("질문", text: $draft)
            Button("취소", role: .cancel) {}
            Button("저장", action: save)
        }
    }

    private func seedOnce() {
        guard !seeded else { return }
        for (i, text) in ReflectionDefaults.questions.enumerated() {
            context.insert(ReflectionQuestion(text: text, sortOrder: i))
        }
        // 저장이 끝난 뒤에만 "넣었음" 표시를 남긴다
        if (try? context.save()) != nil { seeded = true }
    }

    private func save() {
        let text = draft.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        if let target { target.text = text }
        else { context.insert(ReflectionQuestion(text: text, sortOrder: (questions.map(\.sortOrder).max() ?? -1) + 1)) }
    }
}
