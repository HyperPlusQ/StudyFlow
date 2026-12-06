import XCTest
@testable import StudyFlowKit

/// Rust Core 桥接测试：与 Core canonical 口径对拍（3.0 新后端接口）。
final class StudyFlowCoreBridgeTests: XCTestCase {
    func testVersionCompare() {
        XCTAssertTrue(StudyFlowCore.isNewer(latest: "v3.0.0", current: "1.6.4"))
        XCTAssertFalse(StudyFlowCore.isNewer(latest: "1.6.4", current: "1.6.4"))
        XCTAssertEqual(StudyFlowCore.versionCompare(latest: "1.6.2", current: "1.6.10"), -1)
        XCTAssertEqual(StudyFlowCore.versionCompare(latest: "3.0.0", current: "3.0.0-beta.1"), 1)
    }

    func testSubmissionClassify() {
        XCTAssertEqual(StudyFlowCore.submissionClassify("https://example.com/x"), 1)
        XCTAssertEqual(StudyFlowCore.submissionClassify("teacher@school.edu.cn"), 2)
        XCTAssertEqual(StudyFlowCore.submissionClassify("交到讲台"), 0)
    }

    func testStableIDMatchesAndroid() {
        XCTAssertEqual(StudyFlowCore.stableID(kind: "assignment", rawID: 1),
                       "7FA0C1C1-C96C-3E47-986B-9A528009485C")
    }

    func testValidateAndBackupRoundtrip() throws {
        let json = """
        {"format":"StudyFlow","formatVersion":1,"exportedAt":"2026-10-13T00:00:00.000Z",
         "subjects":[{"id":"S1","name":"数学","parentId":null}],
         "assignments":[],"timeBlocks":[],"submissionHistory":[]}
        """.data(using: .utf8)!
        XCTAssertEqual(StudyFlowCore.validateDocument(json, tzOffsetSecs: 0), 0)
        let zip = StudyFlowCore.backupCreate(entries: [("studyflow.json", json)], nowMs: 0)
        XCTAssertNotNil(zip)
        XCTAssertEqual(zip.flatMap { StudyFlowCore.backupReadDocument(zip: $0) }, json)
    }
}
