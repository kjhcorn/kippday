import SwiftUI
import SwiftData
import UniformTypeIdentifiers

/// 백업 JSON 을 파일 앱으로 저장하기 위한 문서 (열 때마다 새로 만들어서 항상 최신 데이터)
struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

struct SettingsView: View {
    @AppStorage(TrafficKey.green) private var green = TrafficKey.defaultGreen
    @AppStorage(TrafficKey.yellow) private var yellow = TrafficKey.defaultYellow
    @AppStorage(NotifKey.morningOn) private var morningOn = false
    @AppStorage(NotifKey.morningMinutes) private var morningMinutes = NotifKey.defaultMorning
    @AppStorage(NotifKey.eveningOn) private var eveningOn = false
    @AppStorage(NotifKey.eveningMinutes) private var eveningMinutes = NotifKey.defaultEvening
    @State private var denied = false
    @AppStorage(Pro.key) private var pro = false
    @AppStorage(AppTheme.key) private var themeRaw = AppTheme.cream.rawValue
    @Environment(\.modelContext) private var context
    @State private var showPro = false
    @State private var backupMessage: String?
    @State private var importing = false
    @State private var exportDoc: BackupDocument?
    @State private var exporting = false
    @State private var pendingRestore: URL?
    #if DEBUG
    @AppStorage(Pro.debugKey) private var debugPro = false
    #endif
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
                    if pro || Sales.proEnabled { NavigationLink("회고 질문") { QuestionsView() } }
                    NavigationLink("배지") { BadgesView() }
                    NavigationLink("정보 · 개인정보 처리방침") { AboutView() }
                }

                if Sales.proEnabled {
                    Section {
                        Button(pro ? "프로 이용 중 · 구독 관리" : "프로 시작하기") { showPro = true }
                    } header: {
                        Text("프로")
                    }
                }
                #if DEBUG
                Section("디버그") {
                    Toggle("[디버그] 프로 강제 켜기", isOn: $debugPro)
                        .onChange(of: debugPro) { _, on in
                            if Sales.proEnabled { Task { await ProStore.shared.refresh() } }
                            else { UserDefaults.standard.set(on, forKey: Pro.key) }
                        }
                }
                #endif

                if pro || Sales.proEnabled { Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 14) {
                            ForEach(AppTheme.allCases) { t in swatch(t) }
                        }
                        .padding(.vertical, 6).padding(.horizontal, 4)
                    }
                } header: {
                    Text("테마 · 앱 아이콘")
                } footer: {
                    Text(pro ? "테마를 고르면 앱 아이콘도 같은 색으로 바뀌어요." : "크림 외의 테마와 앱 아이콘은 프로 기능이에요.")
                } }

                Section {
                    Button("백업 파일 내보내기") {
                        do { exportDoc = BackupDocument(data: try Backup.encode(Backup.make(in: context))); exporting = true }
                        catch { backupMessage = "백업 파일을 만들지 못했어요." }
                    }
                    Button("백업 파일에서 복원") { importing = true }
                } header: {
                    Text("백업")
                } footer: {
                    Text("백업 파일에는 회고와 숫자 기록도 들어 있어요. 보관과 공유에 주의해 주세요.")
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
            .fileExporter(isPresented: $exporting, document: exportDoc, contentType: .json,
                          defaultFilename: "kippday-backup-\(Date().formatted(.iso8601.year().month().day()))") { result in
                if case .failure = result { backupMessage = "백업 파일을 저장하지 못했어요." }
            }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
                if case .success(let url) = result { pendingRestore = url }
            }
            .alert("현재 데이터를 백업으로 바꿀까요?", isPresented: Binding(get: { pendingRestore != nil }, set: { if !$0 { pendingRestore = nil } })) {
                Button("복원", role: .destructive) {
                    guard let url = pendingRestore else { return }
                    do { try Backup.restore(from: url, into: context); backupMessage = "복원했어요." }
                    catch { backupMessage = "백업 파일을 읽지 못했어요. 기존 데이터는 그대로예요." }
                }
                Button("취소", role: .cancel) {}
            } message: {
                Text("지금 있는 루틴과 기록이 모두 지워지고 백업 내용으로 바뀌어요.")
            }
            .alert("백업", isPresented: Binding(get: { backupMessage != nil }, set: { if !$0 { backupMessage = nil } })) {
                Button("확인", role: .cancel) {}
            } message: { Text(backupMessage ?? "") }
            .warmBackground()
            .navigationTitle("설정")
        }
    }

    private func swatch(_ t: AppTheme) -> some View {
        let selected = (pro ? themeRaw : AppTheme.cream.rawValue) == t.rawValue
        return Button {
            guard pro || t == .cream else { showPro = true; return }
            themeRaw = t.rawValue
            Task {
                do { try await UIApplication.shared.setAlternateIconName(t.iconName) }
                catch { backupMessage = "테마는 바뀌었지만 앱 아이콘은 바꾸지 못했어요." }
            }
        } label: {
            VStack(spacing: 6) {
                ZStack {
                    Circle().fill(t.paper)
                    Circle().fill(t.accentColor).padding(10)
                    Circle().stroke(Theme.ink, lineWidth: selected ? 3 : 1.5)
                    if !pro && t != .cream {
                        Image(systemName: "lock.fill").font(.caption).foregroundStyle(.white)
                    }
                }
                .frame(width: 52, height: 52)
                Text(t.title).font(.jua(.caption)).foregroundStyle(Theme.ink)
            }
        }
        .buttonStyle(.plain)
    }

    private func timePicker(_ minutes: Binding<Int>) -> some View {
        DatePicker("시간", selection: Binding(get: { Date(minutes: minutes.wrappedValue) },
                                             set: { minutes.wrappedValue = $0.minutesOfDay }),
                   displayedComponents: .hourAndMinute)
    }
}
