import SwiftUI
import SwiftData

/// 숫자 기록 루틴의 값 입력. 값을 저장하면 그날 완료로 친다.
struct NumberEntrySheet: View {
    let routine: Routine
    let day: Date
    let existing: Completion?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var text: String

    init(routine: Routine, day: Date, existing: Completion?) {
        self.routine = routine
        self.day = day
        self.existing = existing
        _text = State(initialValue: existing?.value.map { $0.formatted(.number.precision(.fractionLength(0...2)).grouping(.never)) } ?? "")
    }

    private var value: Double? { Double(text.replacingOccurrences(of: ",", with: ".")) }
    private var valid: Bool {
        guard let v = value else { return false }
        return v >= (routine.valueMin ?? -.infinity) && v <= (routine.valueMax ?? .infinity)
    }
    private var rangeHint: String? {
        switch (routine.valueMin, routine.valueMax) {
        case let (lo?, hi?): "\(lo.formatted())~\(hi.formatted()) 사이로 입력해요."
        case let (lo?, nil): "\(lo.formatted()) 이상으로 입력해요."
        case let (nil, hi?): "\(hi.formatted()) 이하로 입력해요."
        default: nil
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        TextField("값", text: $text)
                            .keyboardType(.decimalPad)
                            .font(.jua(.title2))
                        Text(routine.unit).foregroundStyle(.secondary)
                    }
                } footer: {
                    if let rangeHint { Text(rangeHint) }
                }
                if let existing {
                    Section {
                        Button("기록 삭제", role: .destructive) {
                            context.delete(existing)
                            Haptics.undo()
                            dismiss()
                        }
                    }
                }
            }
            .warmBackground()
            .navigationTitle("\(routine.emoji) \(routine.name)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("취소") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("저장", action: save).disabled(!valid) }
            }
        }
        .presentationDetents([.medium])
    }

    private func save() {
        guard let value else { return }
        if let existing { existing.value = value }
        else { context.insert(Completion(date: day, routine: routine, value: value)) }
        Haptics.done()
        dismiss()
    }
}
