import SwiftUI

/// 무료/프로 구분. 구독 연동 전이라 기본값은 "전부 열림"이다.
/// ponytail: 지금은 설정의 베타 스위치가 값을 정한다. StoreKit 2 를 붙이면 이 값을 구독 상태로 바꾼다.
enum Pro {
    static let key = "proUnlocked"
    static let freeRoutineLimit = 7
    static let freeModeLimit = 2

    static let features = [
        "루틴 무제한 (무료는 \(freeRoutineLimit)개까지)",
        "루틴 모드 무제한과 날짜 예약 (무료는 \(freeModeLimit)개까지)",
        "난이도 3단계와 단계별 통계",
        "숫자 기록 루틴과 꺾은선 그래프",
        "월간 통계",
        "플래너 카테고리·색 편집",
        "회고 질문 편집",
    ]
}

/// 프로 기능을 눌렀을 때 보여주는 안내. 구독 연동 전이라 구매 버튼은 없다.
struct ProSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(Pro.features, id: \.self) { Label($0, systemImage: "checkmark.circle.fill") }
                } header: {
                    Text("프로에서 쓸 수 있어요")
                } footer: {
                    Text("휴식, 휴가, 연속 기록 보호, 신호등, 기본 회고는 계속 무료예요. 구독은 곧 열릴 예정이에요.")
                }
            }
            .warmBackground()
            .navigationTitle("프로")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("닫기") { dismiss() } } }
        }
        .font(.jua())
    }
}
