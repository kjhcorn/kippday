import SwiftUI
import UserNotifications

/// 아침/저녁 알림 설정 키 (UserDefaults)
enum NotifKey {
    static let morningOn = "morningOn"
    static let morningMinutes = "morningMinutes"
    static let eveningOn = "eveningOn"
    static let eveningMinutes = "eveningMinutes"
    static let defaultMorning = 8 * 60
    static let defaultEvening = 21 * 60
}

enum Notifications {
    private static let center = UNUserNotificationCenter.current()

    /// 처음 호출될 때만 시스템 권한 팝업이 뜬다. 허용 상태면 true.
    static func ensureAuth() async -> Bool {
        switch await center.notificationSettings().authorizationStatus {
        case .notDetermined: return (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        case .denied: return false
        default: return true
        }
    }

    /// 루틴/설정/모드/휴가가 바뀔 때마다 전부 지우고 다시 등록한다.
    /// 모드·휴가는 반복 트리거로 표현할 수 없어서, 앞으로 14일치를 일회성 알림으로 등록한다.
    // ponytail: iOS 대기 알림 64건 한도 + 앱을 열 때마다 갱신. 14일 넘게 앱을 안 열면 알림이 끊김 → 필요하면 백그라운드 갱신 추가.
    static func sync(_ routines: [Routine], plan: ModePlan) async {
        center.removeAllPendingNotificationRequests()
        let status = await center.notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional || status == .ephemeral else { return }
        let d = UserDefaults.standard
        let cal = Calendar.current
        let now = Date()
        let pro = d.bool(forKey: Pro.key)
        var pending: [(Date, UNNotificationRequest)] = []

        func queue(_ id: String, _ title: String, _ body: String, day: Date, minutes: Int) {
            guard let fire = cal.date(byAdding: .minute, value: minutes, to: day), fire > now else { return }
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.sound = .default
            let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            let req = UNNotificationRequest(identifier: "\(id)-\(Int(day.timeIntervalSince1970))", content: content,
                                            trigger: UNCalendarNotificationTrigger(dateMatching: comps, repeats: false))
            pending.append((fire, req))
        }

        for offset in 0..<14 {
            guard let day = cal.date(byAdding: .day, value: offset, to: now.dayStart), !plan.isVacation(day) else { continue }
            for r in routines where plan.includes(r, on: day) {
                if let m = r.reminderMinutes {
                    queue(r.id.uuidString, "\(r.emoji) \(r.name)", "가볍게 시작해 볼까요?", day: day, minutes: m)
                }
                // 프로: 완료하면 앱이 sync 를 다시 돌려서 오늘치가 사라진다. 앞으로의 날은 미리 등록해 두고, 그날 안 했을 때만 울린다.
                if pro, let m = r.nagMinutes, !r.completions.contains(where: { $0.date == day }) {
                    queue("\(r.id.uuidString)-nag", "\(r.emoji) \(r.name)", "아직 안 했어요. 오늘 가볍게 한 번만 해 볼까요?", day: day, minutes: m)
                }
            }
            if d.bool(forKey: NotifKey.morningOn) {
                queue("morning", "좋은 아침이에요 ☀️", "오늘 루틴을 가볍게 확인해 볼까요?", day: day,
                      minutes: d.object(forKey: NotifKey.morningMinutes) as? Int ?? NotifKey.defaultMorning)
            }
            if d.bool(forKey: NotifKey.eveningOn) {
                queue("evening", "오늘 하루 어땠나요? 🌙", "짧게 회고를 남겨 보세요. 안 써도 괜찮아요.", day: day,
                      minutes: d.object(forKey: NotifKey.eveningMinutes) as? Int ?? NotifKey.defaultEvening)
            }
        }
        for (_, req) in pending.sorted(by: { $0.0 < $1.0 }).prefix(64) { try? await center.add(req) }
    }

    /// 켤 때 권한을 확인(최초 1회 팝업)하고, 거부면 켜지 않고 `denied`를 true 로 만든다.
    static func gated(_ on: Binding<Bool>, denied: Binding<Bool>) -> Binding<Bool> {
        Binding(
            get: { on.wrappedValue },
            set: { newValue in
                guard newValue else { on.wrappedValue = false; return }
                Task {
                    if await ensureAuth() { on.wrappedValue = true } else { denied.wrappedValue = true }
                }
            }
        )
    }
}

extension View {
    func notificationDeniedAlert(_ isPresented: Binding<Bool>) -> some View {
        alert("알림이 꺼져 있어요", isPresented: isPresented) {
            Button("설정 열기") {
                if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
            }
            Button("닫기", role: .cancel) {}
        } message: {
            Text("설정 앱에서 Routinize 알림을 허용해 주세요.")
        }
    }
}

/// 분(자정 기준) ↔ DatePicker 용 Date
extension Date {
    init(minutes: Int) {
        self = Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date()
    }
    var minutesOfDay: Int {
        let c = Calendar.current.dateComponents([.hour, .minute], from: self)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }
}
