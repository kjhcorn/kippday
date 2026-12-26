import SwiftUI
import StoreKit

/// 무료/프로 구분. 값은 StoreKit 2 구독 상태를 `ProStore.refresh()` 가 UserDefaults 에 써 넣는다.
enum Pro {
    static let key = "proUnlocked"
    /// 디버그 빌드에서만 쓰는 강제 켜기 (설정 화면의 #if DEBUG 스위치)
    static let debugKey = "debugPro"
    static var isActive: Bool { UserDefaults.standard.bool(forKey: key) }
    static let freeRoutineLimit = 7
    static let freeModeLimit = 2

    static let features = [
        "루틴 무제한 (무료는 \(freeRoutineLimit)개까지)",
        "루틴 모드 무제한과 날짜 예약 (무료는 \(freeModeLimit)개까지)",
        "난이도 3단계와 단계별 통계",
        "숫자 기록 루틴과 꺾은선 그래프",
        "월간 통계와 연간 리포트",
        "중형·잠금화면 위젯",
        "색상 테마와 앱 아이콘 변경",
        "루틴별 다시 알림 (안 했을 때만)",
        "플래너 카테고리·색 편집, 회고 질문 편집",
    ]
}

/// 구독(월·연)과 평생 구매. App Store Connect 에 같은 ID 로 상품을 만들어야 한다.
@MainActor @Observable
final class ProStore {
    static let shared = ProStore()
    static let productIDs = ["com.kimjuheon.routinize.pro.monthly",
                             "com.kimjuheon.routinize.pro.yearly",
                             "com.kimjuheon.routinize.pro.lifetime"]

    var products: [Product] = []
    var message: String?
    var busy = false
    /// 월·연 구독이 유효하면 true. 평생 구매만 있으면 false (구독 관리 버튼을 숨김).
    var hasSubscription = false
    private var started = false

    /// 앱 시작 때 한 번. 다른 기기·가족 공유·환불로 바뀐 구매도 `Transaction.updates` 로 들어온다.
    func start() {
        guard !started else { return }
        started = true
        // 판매를 안 할 때는 StoreKit 을 부르지 않고 프로를 끈다 (디버그 빌드의 강제 켜기만 예외)
        guard Sales.proEnabled else {
            #if DEBUG
            UserDefaults.standard.set(UserDefaults.standard.bool(forKey: Pro.debugKey), forKey: Pro.key)
            #else
            UserDefaults.standard.set(false, forKey: Pro.key)
            #endif
            return
        }
        Task {
            for await result in Transaction.updates {
                if case .verified(let t) = result { await t.finish() }
                await refresh()
            }
        }
        Task { await loadProducts(); await refresh() }
    }

    func loadProducts() async {
        let all = (try? await Product.products(for: Self.productIDs)) ?? []
        products = Self.productIDs.compactMap { id in all.first { $0.id == id } }
    }

    /// 현재 유효한 구매가 있으면 프로. 만료·환불되면 자동으로 꺼진다.
    func refresh() async {
        var unlocked = false
        var subscribed = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let t) = result, t.revocationDate == nil, Self.productIDs.contains(t.productID) {
                unlocked = true
                if t.productType == .autoRenewable { subscribed = true }
            }
        }
        hasSubscription = subscribed
        #if DEBUG
        unlocked = unlocked || UserDefaults.standard.bool(forKey: Pro.debugKey)
        #endif
        UserDefaults.standard.set(unlocked, forKey: Pro.key)
    }

    func buy(_ product: Product) async {
        busy = true
        defer { busy = false }
        do {
            if case .success(.verified(let t)) = try await product.purchase() {
                await t.finish()
                await refresh()
            }
        } catch {
            message = "구매하지 못했어요. 잠시 뒤에 다시 시도해 주세요."
        }
    }

    func restore() async {
        busy = true
        defer { busy = false }
        do {
            try await AppStore.sync()
        } catch {
            // 동기화 자체가 실패하면 그 이유를 그대로 보여 준다 (아래 "내역 없음"으로 덮지 않음)
            message = "복원하지 못했어요. App Store 로그인을 확인해 주세요."
            await refresh()
            return
        }
        await refresh()
        if !UserDefaults.standard.bool(forKey: Pro.key) { message = "복원할 구매 내역이 없어요." }
    }
}

/// 프로 기능을 눌렀을 때 보여주는 안내 + 구매 화면
struct ProSheet: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Pro.key) private var pro = false
    @State private var showManage = false
    private let store = ProStore.shared

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(Pro.features, id: \.self) { Label($0, systemImage: "checkmark.circle.fill") }
                } header: {
                    Text(pro ? "프로를 이용 중이에요 🎉" : "프로에서 쓸 수 있어요")
                } footer: {
                    Text("휴식, 휴가, 연속 기록 보호, 신호등, 기본 회고, 백업 파일, 소형 위젯은 계속 무료예요.")
                }

                if pro && store.hasSubscription {
                    Section {
                        Button("구독 관리") { showManage = true }
                    } footer: {
                        Text("구독 변경이나 해지는 여기서 할 수 있어요.")
                    }
                }

                if !pro {
                    Section {
                        if store.products.isEmpty {
                            Text("상품 정보를 불러오는 중이에요…").foregroundStyle(.secondary)
                        }
                        ForEach(store.products) { p in
                            Button { Task { await store.buy(p) } } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(p.displayName).font(.jua(.headline))
                                        Text(period(p)).font(.jua(.caption)).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text(p.displayPrice).font(.jua(.headline))
                                }
                            }
                            .disabled(store.busy)
                        }
                        Button("구매 복원") { Task { await store.restore() } }.disabled(store.busy)
                    } footer: {
                        Text("구독은 확인 후 Apple ID 로 결제되고, 현재 기간이 끝나기 최소 24시간 전에 해지하지 않으면 같은 기간으로 자동 갱신돼요. 설정 > Apple ID > 구독에서 언제든 해지할 수 있어요. 평생 구매는 한 번만 결제해요.")
                    }
                }

                Section {
                    Link("이용약관 (Apple 표준)", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                    NavigationLink("개인정보 처리방침") { AboutView() }
                }
            }
            .warmBackground()
            .navigationTitle("프로")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("닫기") { dismiss() } } }
            .task { if store.products.isEmpty { await store.loadProducts() }; await store.refresh() }
            .manageSubscriptionsSheet(isPresented: $showManage)
            .alert("알림", isPresented: Binding(get: { store.message != nil }, set: { if !$0 { store.message = nil } })) {
                Button("확인", role: .cancel) {}
            } message: { Text(store.message ?? "") }
        }
        .font(.jua())
    }

    private func period(_ p: Product) -> String {
        switch p.subscription?.subscriptionPeriod.unit {
        case .month: "매달 자동 갱신"
        case .year: "매년 자동 갱신 · 월 구독보다 저렴해요"
        default: "한 번 결제로 계속 사용"
        }
    }
}
