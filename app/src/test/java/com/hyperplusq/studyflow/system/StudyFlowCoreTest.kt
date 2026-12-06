package com.hyperplusq.studyflow.system

import com.hyperplusq.studyflow.corebridge.StudyFlowCore
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** Rust Core 桥接测试（JVM 单测无 `.so`，走内置降级实现，口径须与 Core 一致）。 */
class StudyFlowCoreTest {
    @Test
    fun versionCompareParity() {
        assertTrue(StudyFlowCore.isNewer("v3.0.0", "1.6.4"))
        assertFalse(StudyFlowCore.isNewer("1.6.4", "1.6.4"))
        assertEquals(-1, StudyFlowCore.versionCompare("1.6.2", "1.6.10"))
        assertEquals(1, StudyFlowCore.versionCompare("3.0.0", "3.0.0-beta.1"))
        assertEquals(0, StudyFlowCore.versionCompare("3.0.0+15", "v3.0.0"))
    }

    @Test
    fun submissionClassifyParity() {
        assertEquals(1, StudyFlowCore.submissionClassify("https://example.com/x"))
        assertEquals(1, StudyFlowCore.submissionClassify("www.example.com/x"))
        assertEquals(2, StudyFlowCore.submissionClassify("teacher@school.edu.cn"))
        assertEquals(0, StudyFlowCore.submissionClassify("交到讲台"))
        assertEquals("mailto:teacher@school.edu.cn", StudyFlowCore.submissionTargetUrl("teacher@school.edu.cn"))
        assertEquals("https://www.example.com/x", StudyFlowCore.submissionTargetUrl("www.example.com/x"))
    }

    @Test
    fun stableIdMatchesJavaGolden() {
        // 与 Rust Core 单测同一 Golden（Java nameUUIDFromBytes）。
        assertEquals("7FA0C1C1-C96C-3E47-986B-9A528009485C", StudyFlowCore.stableId("assignment", 1L))
        assertEquals("587085B5-6464-3369-BDE6-F59726E3543F", StudyFlowCore.stableId("subject", 2L))
    }

    @Test
    fun reminderHelpers() {
        assertEquals(0, StudyFlowCore.stableReminderId(0L))
        val now = 1_791_849_600_000L
        assertEquals(now + 7 * 86_400_000L, StudyFlowCore.subjectReminderTarget(null, null, now, 7L, now))
        // 已逾期顺延到 now + 1500。
        assertEquals(now + 1_500L, StudyFlowCore.subjectReminderTarget(now - 10 * 86_400_000L, null, now, 7L, now))
    }
}
