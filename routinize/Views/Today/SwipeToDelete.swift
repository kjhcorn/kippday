import SwiftUI

/// 왼쪽으로 밀면 삭제 버튼이 나오는 행. ScrollView 안에서도 쓸 수 있게 가로로 밀 때만 반응한다.
struct SwipeToDelete<Content: View>: View {
    let onDelete: () -> Void
    @ViewBuilder let content: Content

    @State private var offset: CGFloat = 0
    @State private var open = false
    private let reveal: CGFloat = 80

    var body: some View {
        ZStack(alignment: .trailing) {
            if offset < 0 {
                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "trash.fill")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: reveal - 12, height: 56)
                        .background(Color.red, in: RoundedRectangle(cornerRadius: 18))
                        .overlay { RoundedRectangle(cornerRadius: 18).stroke(Theme.ink, lineWidth: 2) }
                }
                .accessibilityLabel("삭제")
            }
            content
                .overlay { if open { Color.clear.contentShape(Rectangle()).onTapGesture { close() } } }
                .offset(x: offset)
                .simultaneousGesture(
                    DragGesture(minimumDistance: 15)
                        .onChanged { v in
                            guard abs(v.translation.width) > abs(v.translation.height) else { return }
                            offset = min(0, max(-reveal, (open ? -reveal : 0) + v.translation.width))
                        }
                        .onEnded { _ in
                            withAnimation(.spring(duration: 0.3)) {
                                open = offset < -reveal / 2
                                offset = open ? -reveal : 0
                            }
                        })
        }
    }

    private func close() { withAnimation(.spring(duration: 0.3)) { open = false; offset = 0 } }
}
