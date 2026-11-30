import SwiftUI

struct RoutineRow: View {
    @Environment(\.appTheme) private var theme
    let routine: Routine
    let isDone: Bool
    /// 완료한 단계 표시 (단계가 있는 루틴만)
    var doneLevel: Level? = nil
    /// 숫자 기록 루틴의 오늘 값 (예: 72.5 kg)
    var valueText: String? = nil
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                Text(routine.emoji)
                    .font(.jua(size: 28))
                    .frame(width: 52, height: 52)
                    .background { PaperBackground().clipShape(Circle()) }
                    .overlay { Circle().stroke(Theme.ink, lineWidth: 2) }

                VStack(alignment: .leading, spacing: 2) {
                    Text(routine.name)
                        .font(.jua(.body))
                        .foregroundStyle(Theme.ink.opacity(isDone ? 0.6 : 1))
                    if isDone, let valueText {
                        Text(valueText).font(.jua(.caption))
                            .foregroundStyle(theme.accentColor)
                    }
                    if isDone, let doneLevel, !routine.text(for: doneLevel).isEmpty {
                        Text("\(doneLevel.title) · \(routine.text(for: doneLevel))")
                            .font(.jua(.caption))
                            .foregroundStyle(doneLevel.color)
                    }
                }
                Spacer(minLength: 0)
                CheckStamp(isOn: isDone)
            }
            .padding(12)
            .sticker(tint: isDone ? TrafficLight.green.color.opacity(0.28) : nil)
            .contentShape(Rectangle())
        }
        .buttonStyle(StickerButtonStyle())
        .accessibilityAddTraits(isDone ? .isSelected : [])
    }
}
