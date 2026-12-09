import SwiftUI

/// 개인정보 처리방침·이용 안내·라이선스. 앱 안에서 바로 읽을 수 있게 본문을 직접 담았다.
struct AboutView: View {
    var body: some View {
        List {
            Section("개인정보 처리방침") {
                Text("""
                Kippday는 개발자의 서버로 아무 데이터도 보내지 않아요. 루틴, 기록, 회고, 숫자 기록, 플래너, 할 일은 이 기기 안에 저장돼요.
                • 계정·로그인이 없고, 개인정보를 수집하거나 제3자에게 제공하지 않아요.
                • 광고, 추적, 분석 도구를 쓰지 않아요.
                • 알림은 기기 안에서 예약하는 로컬 알림이에요. 알림 권한은 처음 알림을 켤 때만 요청해요.
                • 위젯은 같은 기기의 앱과 오늘의 신호등·남은 개수만 공유해요.
                • 구독 결제는 Apple 이 처리하며, 앱은 결제 정보를 받지 않아요.
                """)
                Link("전체 처리방침 보기 (웹)", destination: URL(string: "https://kjhcorn.github.io/kippday/privacy.html")!)
            }

            Section("데이터 보관") {
                Text("데이터는 기본적으로 이 기기에만 있어요. 앱을 지우거나 기기를 바꾸면 기록이 사라질 수 있으니, 설정의 백업 파일 내보내기를 써 주세요.")
            }

            Section("건강 관련 안내") {
                Text("몸무게, 수면, 컨디션 기록은 스스로 돌아보기 위한 용도예요. 의학적 진단이나 치료 조언이 아니에요. 건강이 걱정되면 전문가와 상담하세요.")
            }

            Section("이용 안내") {
                Text("Kippday는 습관을 돕는 도구일 뿐, 목표 달성을 보장하지 않아요. 앱 사용으로 생긴 결과에 대한 책임은 지지 않아요. 기록이 없어도, 쉬어도 괜찮아요.")
            }

            Section("오픈소스 라이선스") {
                Text("글꼴 Jua (주아체) © 우아한형제들, SIL Open Font License 1.1. 라이선스 전문은 앱에 함께 들어 있는 OFL.txt에서 볼 수 있어요.")
            }
        }
        .font(.jua(.subheadline))
        .warmBackground()
        .navigationTitle("정보")
    }
}
