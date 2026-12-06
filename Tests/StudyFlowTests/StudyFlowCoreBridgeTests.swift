import XCTest
@testable import StudyFlow

/// Rust Core 桥接测试：与 Core canonical 口径对拍（3.0 新后端接口）。
final class StudyFlowCoreBridgeTests: XCTestCase {
    func testVersionCompare() {
        XCTAssertTrue(StudyFlowCore.isNewer(latest: "v3.0.0", current: "1.6.4"))
        XCTAssertFalse(StudyFlowCore.isNewer(latest: "1.6.4", current: "1.6.4"))
        XCTAssertFalse(StudyFlowCore.isNewer(latest: "1.6.2", current: "1.6.3"))
        XCTAssertEqual(StudyFlowCore.versionCompare(latest: "1.6.2", current: "1.6.10"), -1)
        // 预发布低于同数值正式版。
        XCTAssertEqual(StudyFlowCore.versionCompare(latest: "3.0.0", current: "3.0.0-beta.1"), 1)
        // 构建元数据忽略。
        XCTAssertEqual(StudyFlowCore.versionCompare(latest: "3.0.0+15", current: "v3.0.0"), 0)
    }

    func testSubmissionClassify() {
        XCTAssertEqual(StudyFlowCore.submissionClassify("https://example.com/x"), 1)
        XCTAssertEqual(StudyFlowCore.submissionClassify("teacher@school.edu.cn"), 2)
        XCTAssertEqual(StudyFlowCore.submissionClassify("交到讲台"), 0)
        XCTAssertEqual(StudyFlowCore.submissionClassify(""), 0)
    }

    func testStableID() {
        // 与 Java nameUUIDFromBytes Golden 对拍（Android stableId 一致）。
        XCTAssertEqual(StudyFlowCore.stableID(kind: "assignment", rawID: 1),
                       "7FA0C1C1-C96C-3E47-986B-9A528009485C")
        XCTAssertEqual(StudyFlowCore.stableID(kind: "subject", rawID: 2),
                       "587085B5-6464-3369-BDE6-F59726E3543F")
    }

    func testReminderIDs() {
        XCTAssertEqual(StudyFlowCore.stableReminderID(0), 0)
        XCTAssertNotEqual(StudyFlowCore.stableReminderID(1),
                          StudyFlowCore.stableReminderID(1 | (1 << 33)))
        // 基线取 lastRegistered，未登记用科目创建时间。
        XCTAssertEqual(StudyFlowCore.subjectReminderTarget(lastRegistered: nil,
                                                            latestCreated: nil,
                                                            subjectCreated: 1000,
                                                            intervalDays: 7,
                                                            now: 1000),
                       1000 + 7 * 86_400_000)
    }

    func testValidateAndBackupRoundtrip() throws {
        let json = """
        {"format":"StudyFlow","formatVersion":1,"exportedAt":"2026-10-13T00:00:00.000Z",
         "subjects":[{"id":"S1","name":"数学","parentId":null}],
         "assignments":[],"timeBlocks":[],"submissionHistory":[]}
        """.data(using: .utf8)!
        XCTAssertEqual(StudyFlowCore.validateDocument(json, tzOffsetSecs: 0), 0)
        let bad = #"{"format":"X","formatVersion":1}"#.data(using: .utf8)!
        XCTAssertEqual(StudyFlowCore.validateDocument(bad, tzOffsetSecs: 0), 1)
        // ZIP 打包后可读回 studyflow.json。
        let zip = StudyFlowCore.backupCreate(entries: [("studyflow.json", json)], nowMs: 0)
        XCTAssertNotNil(zip)
        let doc = zip.flatMap { StudyFlowCore.backupReadDocument(zip: $0) }
        XCTAssertEqual(doc, json)
    }

    func testSmartSort() {
        let items: [[String: Any]] = [
            ["id": "nodate", "weight": 3, "priority": 2, "progress": 0.0, "completed": false],
            ["id": "soon", "weight": 3, "priority": 2,
             "due_ms": 1_791_849_600_000 + 3_600_000, "progress": 0.0, "completed": false],
        ]
        let order = StudyFlowCore.smartSort(items: items,
                                            createdAt: [1, 0],
                                            nowMs: 1_791_849_600_000)
        XCTAssertEqual(order, ["soon", "nodate"])
    }
}
