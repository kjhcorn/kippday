import SwiftUI
import SwiftData

struct ReflectionSheet: View {
    let day: Date

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var questions: [ReflectionQuestion]
    @AppStorage(ReflectionDefaults.seededKey) private var seeded = false
    @State private var text = ""
    @State private var question = ""

    /// 편집 화면을 한 번도 안 열었으면 기본 질문, 열었다면 내 목록(비었으면 질문 없음)
    private var pool: [String] { seeded ? questions.map(\.text) : ReflectionDefaults.questions }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 0) {
                if !question.isEmpty {
                    HStack(alignment: .top) {
                        Text(question).font(.jua(.headline))
                        Spacer()
                        if pool.count > 1 {
                            Button("다른 질문", systemImage: "arrow.triangle.2.circlepath", action: reroll)
                                .labelStyle(.iconOnly)
                        }
                    }
                    .padding([.horizontal, .top])
                }
                TextEditor(text: $text)
                    .padding(.horizontal, 12)
                    .overlay(alignment: .topLeading) {
                        if text.isEmpty {
                            Text("떠오르는 대로 적어 보세요. (선택)")
                                .foregroundStyle(.tertiary)
                                .padding(.horizontal, 17).padding(.vertical, 8)
                                .allowsHitTesting(false)
                        }
                    }
            }
            .warmBackground()
            .navigationTitle("하루 회고")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("닫기") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("저장", action: save) }
            }
        }
        .presentationDetents([.medium, .large])
        .onAppear {
            let descriptor = FetchDescriptor<DayEntry>(predicate: #Predicate { $0.date == day })
            let entry = try? context.fetch(descriptor).first
            text = entry?.reflection ?? ""
            // 이미 쓴 회고는 그때의 질문을 유지, 아니면 새로 뽑는다
            question = (entry?.reflectionQuestion.isEmpty == false ? entry?.reflectionQuestion : pool.randomElement()) ?? ""
        }
    }

    private func reroll() {
        question = pool.filter { $0 != question }.randomElement() ?? question
    }

    private func save() {
        let entry = DayEntry.fetchOrCreate(day, in: context)
        entry.reflection = text.trimmingCharacters(in: .whitespacesAndNewlines)
        entry.reflectionQuestion = question
        dismiss()
    }
}
