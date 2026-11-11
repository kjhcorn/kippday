import SwiftUI
import SwiftData

struct SettingsView: View {
    @AppStorage(TrafficKey.green) private var green = TrafficKey.defaultGreen
    @AppStorage(TrafficKey.yellow) private var yellow = TrafficKey.defaultYellow
    @AppStorage(NotifKey.morningOn) private var morningOn = false
    @AppStorage(NotifKey.morningMinutes) private var morningMinutes = NotifKey.defaultMorning
    @AppStorage(NotifKey.eveningOn) private var eveningOn = false
    @AppStorage(NotifKey.eveningMinutes) private var eveningMinutes = NotifKey.defaultEvening
    @State private var denied = false
    @AppStorage(Pro.key) private var pro = true
    @State private var showPro = false
    @AppStorage(EffectKey.confetti) private var confettiOn = true

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Stepper("초록: \(green)% 이상", value: $green, in: (yellow + 5)...100, step: 5)
                    Stepper("노랑: \(yellow)% 이상", value: $yellow, in: 5...(green - 5), step: 5)
                } header: {
                    Text("신호등 기준")
                } footer: {
                    Text("노랑 기준 미만이면 빨강이에요. 빨강도 괜찮아요, 내일 또 하면 되니까요.")
                }

                Section {
                    NavigationLink("루틴 모드 · 휴가") { ModesView() }
                    NavigationLink("회고 질문") { QuestionsView() }
                    NavigationLink("배지") { BadgesView() }
                    NavigationLink("정보 · 개인정보 처리방침") { AboutView() }
                }

                Section {
                    Toggle("프로 기능 열기 (베타)", isOn: $pro)
                    Button("프로에서 쓸 수 있는 기능 보기") { showPro = true }
                } header: {
                    Text("프로")
                } footer: {
                    Text("구독이 열리기 전까지는 베타 스위치로 무료/프로 상태를 바꿔 볼 수 있어요.")
                }

                Section("효과") {
                    Toggle("100% 달성 폭죽 🎉", isOn: $confettiOn)
                }

                Section("알림") {
                    Toggle("아침 시작 알림", isOn: Notifications.gated($morningOn, denied: $denied))
                    if morningOn { timePicker($morningMinutes) }
                    Toggle("저녁 회고 알림", isOn: Notifications.gated($eveningOn, denied: $denied))
                    if eveningOn { timePicker($eveningMinutes) }
                }
            }
            .notificationDeniedAlert($denied)
            .sheet(isPresented: $showPro) { ProSheet() }
            .warmBackground()
            .navigationTitle("설정")
        }
    }

    private func timePicker(_ minutes: Binding<Int>) -> some View {
        DatePicker("시간", selection: Binding(get: { Date(minutes: minutes.wrappedValue) },
                                             set: { minutes.wrappedValue = $0.minutesOfDay }),
                   displayedComponents: .hourAndMinute)
    }
}
