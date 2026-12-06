/// StudyFlowCore Swift 桥接（iOS / macOS 共用，平台树内各存一份拷贝）。
///
/// 使用方式：把 `StudyFlowCore.xcframework` 加入工程（binaryTarget 或 Link 列表），
/// 再把本文件加入 App / StudyFlowKit target（`import StudyFlowCoreC`）。
/// 所有函数均为纯函数；时区秒数由调用方用 `TimeZone.current.secondsFromGMT()` 填入。
import Foundation
import StudyFlowCoreC

enum StudyFlowCore {
    // MARK: - 内存
    private static func takeBytes(_ ptr: UnsafeMutablePointer<UInt8>?, _ len: Int) -> Data? {
        guard let ptr, len > 0 else { return nil }
        defer { studyflow_free(ptr, len) }
        return Data(bytes: ptr, count: len)
    }

    private static func withBytes<T>(_ data: Data, _ body: (UnsafePointer<UInt8>?, Int) -> T) -> T {
        data.withUnsafeBytes { body($0.baseAddress?.assumingMemoryBound(to: UInt8.self), data.count) }
    }

    // MARK: - 版本
    static func versionCompare(latest: String, current: String) -> Int32 {
        let l = Data(latest.utf8)
        let c = Data(current.utf8)
        return withBytes(l) { lp, _ in
            withBytes(c) { cp, _ in
                studyflow_version_compare(lp, l.count, cp, c.count)
            }
        }
    }

    static func isNewer(latest: String, current: String) -> Bool {
        versionCompare(latest: latest, current: current) > 0
    }

    // MARK: - 提交方式（0 文本 / 1 网址 / 2 邮箱）
    static func submissionClassify(_ value: String) -> Int32 {
        let v = Data(value.utf8)
        return withBytes(v) { p, _ in studyflow_submission_classify(p, v.count) }
    }

    // MARK: - 标识与提醒
    static func stableID(kind: String, rawID: Int64) -> String? {
        let k = Data(kind.utf8)
        var len = 0
        guard let ptr = withBytes(k, { p, _ in
            studyflow_stable_id(p, k.count, rawID, &len)
        }) else { return nil }
        guard let data = takeBytes(ptr, len) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func stableReminderID(_ id: Int64) -> Int32 {
        studyflow_stable_reminder_id(id)
    }

    static func subjectReminderTarget(lastRegistered: Int64?,
                                      latestCreated: Int64?,
                                      subjectCreated: Int64,
                                      intervalDays: Int64,
                                      now: Int64) -> Int64 {
        studyflow_subject_reminder_target(
            lastRegistered ?? 0, lastRegistered != nil,
            latestCreated ?? 0, latestCreated != nil,
            subjectCreated, intervalDays, now)
    }

    // MARK: - JSON 进出
    private static func callJSON(
        _ json: Data,
        _ fn: (UnsafePointer<UInt8>?, Int, UnsafeMutablePointer<Int>?) -> UnsafeMutablePointer<UInt8>?
    ) -> Data? {
        var len = 0
        guard let ptr = withBytes(json, { p, _ in fn(p, json.count, &len) }) else { return nil }
        return takeBytes(ptr, len)
    }

    /// 智能排序，返回有序 id；`items` 为与 Core ScoreInput 对齐的字典数组。
    static func smartSort(items: [[String: Any]], createdAt: [Int64], nowMs: Int64) -> [String]? {
        let req: [String: Any] = ["items": items, "created_at_ms": createdAt, "now_ms": nowMs]
        guard let json = try? JSONSerialization.data(withJSONObject: req) else { return nil }
        guard let out = callJSON(json, studyflow_smart_sort),
              let obj = try? JSONSerialization.jsonObject(with: out) as? [String: Any],
              let order = obj["order"] as? [String] else { return nil }
        return order
    }

    /// 校验备份文档，返回码含义见 `studyflow_core.h`。
    static func validateDocument(_ json: Data, tzOffsetSecs: Int32) -> Int32 {
        withBytes(json) { p, _ in
            studyflow_validate_document(p, json.count, tzOffsetSecs)
        }
    }

    /// 打包 ZIP；entries 为 (path, data) 数组。
    static func backupCreate(entries: [(path: String, data: Data)], nowMs: Int64) -> Data? {
        let list = entries.map { ["path": $0.path, "data_base64": $0.data.base64EncodedString()] }
        let req: [String: Any] = ["entries": list, "now_ms": nowMs]
        guard let json = try? JSONSerialization.data(withJSONObject: req) else { return nil }
        return callJSON(json, studyflow_backup_create)
    }

    static func backupReadEntry(zip: Data, path: String) -> Data? {
        let p = Data(path.utf8)
        var len = 0
        guard let ptr = withBytes(zip, { zp, _ in
            withBytes(p) { pp, _ in
                studyflow_backup_read_entry(zp, zip.count, pp, p.count, &len)
            }
        }) else { return nil }
        return takeBytes(ptr, len)
    }

    static func backupReadDocument(zip: Data) -> Data? {
        var len = 0
        guard let ptr = withBytes(zip, { zp, _ in
            studyflow_backup_read_document(zp, zip.count, &len)
        }) else { return nil }
        return takeBytes(ptr, len)
    }
}
