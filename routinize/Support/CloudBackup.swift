import Foundation
import SwiftData
import UIKit

/// 프로: 앱이 백그라운드로 갈 때 iCloud Drive 앱 전용 폴더에 최신 백업 한 개를 덮어쓴다.
/// 같은 Apple ID 의 새 기기에서 복원할 수 있다. 실시간 동기화는 아니다(여러 기기 동시 사용 시 마지막 백업이 이김).
// ponytail: CloudKit 동기화가 아니라 파일 한 개. 기기 간 실시간 병합이 필요하면 SwiftData+CloudKit 로 교체.
private final class TaskBox { var id = UIBackgroundTaskIdentifier.invalid }

enum CloudBackup {
    nonisolated static let containerID = "iCloud.com.kimjuheon.routinize"
    static let lastKey = "cloudBackupAt"
    private nonisolated static let fileName = "routinize-backup.json"

    /// iCloud 로그인 여부 (꺼져 있으면 모든 동작을 조용히 건너뛴다)
    static var available: Bool { FileManager.default.ubiquityIdentityToken != nil }

    private nonisolated static func fileURL() -> URL? {
        FileManager.default.url(forUbiquityContainerIdentifier: containerID)?.appendingPathComponent("Documents/\(fileName)")
    }

    /// 아직 내려받지 않은 파일은 `.routinize-backup.json.icloud` 라는 자리표시 파일로 보인다.
    private nonisolated static func remoteExists(_ url: URL) -> Bool {
        let fm = FileManager.default
        return fm.fileExists(atPath: url.path)
            || fm.fileExists(atPath: url.deletingLastPathComponent().appendingPathComponent(".\(fileName).icloud").path)
    }

    /// `force` 가 false 인 자동 백업은 데이터를 잃지 않도록 두 경우에 건너뛴다.
    /// - 기기에 루틴이 하나도 없을 때 (새 기기·재설치 직후)
    /// - 이 기기에서 백업한 적이 없는데 iCloud 에 이미 백업이 있을 때 (복원 전에 덮어쓰기 방지)
    @discardableResult
    static func save(from context: ModelContext, force: Bool = false) async -> Bool {
        guard available else { return false }
        if !force {
            guard ((try? context.fetchCount(FetchDescriptor<Routine>())) ?? 0) > 0 else { return false }
            if UserDefaults.standard.double(forKey: lastKey) == 0,
               await Task.detached(operation: { fileURL().map(remoteExists) ?? false }).value { return false }
        }
        guard let data = try? Backup.encode(Backup.make(in: context)) else { return false }

        // 백그라운드로 막 넘어간 뒤에도 쓰기가 끝날 때까지 앱이 정지되지 않게 한다.
        let app = UIApplication.shared
        let task = TaskBox()
        task.id = app.beginBackgroundTask { app.endBackgroundTask(task.id) }
        defer { app.endBackgroundTask(task.id) }

        let ok = await Task.detached { () -> Bool in
            guard let url = fileURL() else { return false }
            do {
                try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
                try data.write(to: url, options: .atomic)
                return true
            } catch { return false }
        }.value
        if ok { UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: lastKey) }
        return ok
    }

    /// 백업 파일을 내려받아 URL 을 돌려준다. 파일이 없거나 20초 안에 못 받으면 nil.
    static func download() async -> URL? {
        guard available else { return nil }
        return await Task.detached { () -> URL? in
            guard let url = fileURL(), remoteExists(url) else { return nil }
            try? FileManager.default.startDownloadingUbiquitousItem(at: url)
            for _ in 0..<40 {
                let status = try? url.resourceValues(forKeys: [.ubiquitousItemDownloadingStatusKey]).ubiquitousItemDownloadingStatus
                if status == .current || (status == nil && FileManager.default.fileExists(atPath: url.path)) { return url }
                try? await Task.sleep(for: .milliseconds(500))
            }
            return nil
        }.value
    }
}
