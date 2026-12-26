import Foundation

/// 판매 스위치. 앱과 위젯이 같이 쓴다.
/// 1.0은 인앱 결제 없이 무료로 출시한다(사업자 등록 전이라 유료 앱 계약을 맺을 수 없음).
/// false 면 프로 기능과 '프로' 안내·구매 화면을 모두 숨긴다. 사업자 등록 후 true 로 바꾸면 그대로 다시 열린다.
enum Sales {
    static let proEnabled = false
}
