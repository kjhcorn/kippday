import SwiftUI
import SwiftData
import CoreText
import UIKit

@main struct RoutinizeApp: App {
    @AppStorage(AppTheme.key) private var themeRaw = AppTheme.cream.rawValue
    @AppStorage(Pro.key) private var pro = false

    private var theme: AppTheme { pro ? AppTheme(rawValue: themeRaw) ?? .cream : .cream }

    init() {
        if let url = Bundle.main.url(forResource: "Jua-Regular", withExtension: "ttf") {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
        // 시스템 내비게이션 제목(통계·루틴·설정 등)도 같은 글꼴로
        if let large = UIFont(name: Font.juaName, size: 34), let small = UIFont(name: Font.juaName, size: 17) {
            UINavigationBar.appearance().largeTitleTextAttributes = [.font: large]
            UINavigationBar.appearance().titleTextAttributes = [.font: small]
        }
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .font(.jua())
                .environment(\.appTheme, theme)
                .tint(theme.accent)
                .task {
                    ProStore.shared.start()
                    WidgetSnapshot.updateAppearance(pro: pro, theme: theme.rawValue)
                }
                .onChange(of: "\(themeRaw)\(pro)") {
                    WidgetSnapshot.updateAppearance(pro: pro, theme: theme.rawValue)
                }
                .onChange(of: pro) { _, isPro in
                    // 프로가 끝나면 테마(크림으로 돌아감)와 맞게 앱 아이콘도 기본으로
                    if !isPro, UIApplication.shared.alternateIconName != nil {
                        UIApplication.shared.setAlternateIconName(nil)
                    }
                }
        }
        // 위젯/워치 추가 시 이 컨테이너를 App Group URL 로 옮기면 공유됨
        .modelContainer(for: [Routine.self, Completion.self, DayEntry.self, Todo.self,
                                   RoutineMode.self, ModeSchedule.self, Vacation.self, ReflectionQuestion.self, EarnedBadge.self, PlannerSlot.self, PlannerLabel.self])
    }
}
