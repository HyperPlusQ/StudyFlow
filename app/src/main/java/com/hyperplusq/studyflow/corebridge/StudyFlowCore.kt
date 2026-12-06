package com.hyperplusq.studyflow.corebridge

import java.util.UUID

/**
 * StudyFlow Rust Core 的 Android 桥接（3.0 新后端接口）。
 *
 * - 优先走 JNI（`libstudyflow_core.so`，见 `scripts/build-android-so.sh`）；
 * - 设备上尚无 `.so`（或加载失败）时自动降级为内置 Kotlin 实现，
 *   语义与 Core canonical 口径一致，保证行为正确。
 */
object StudyFlowCore {
    private const val LIB = "studyflow_core"

    /** JNI 是否可用（`.so` 加载成功）。 */
    val isNative: Boolean

    init {
        var ok = false
        try {
            System.loadLibrary(LIB)
            ok = true
        } catch (_: UnsatisfiedLinkError) {
        } catch (_: SecurityException) {
        }
        isNative = ok
    }

    // ---- JNI（native 方法签名与 Rust `jni.rs` 一一对应） ----

    @JvmStatic private external fun nativeVersionCompare(latest: String, current: String): Int
    @JvmStatic private external fun nativeIsNewer(latest: String, current: String): Boolean
    @JvmStatic private external fun nativeSubmissionClassify(value: String): Int
    @JvmStatic private external fun nativeSubmissionTargetUrl(value: String): String?
    @JvmStatic private external fun nativeStableId(kind: String, rawId: Long): String?
    @JvmStatic private external fun nativeStableReminderId(id: Long): Int
    @JvmStatic private external fun nativeSubjectReminderTarget(
        lastRegistered: Long, hasLastRegistered: Boolean,
        latestCreated: Long, hasLatestCreated: Boolean,
        subjectCreated: Long, intervalDays: Long, now: Long,
    ): Long
    @JvmStatic private external fun nativeSmartSort(requestJson: String): String?
    @JvmStatic private external fun nativeValidateDocument(json: String, tzOffsetSecs: Int): Int

    // ---- 对外 API（native 优先，失败即降级） ----

    fun versionCompare(latest: String, current: String): Int =
        if (isNative) runCatching {
            nativeVersionCompare(latest, current)
        }.getOrDefault(fallbackVersionCompare(latest, current))
        else fallbackVersionCompare(latest, current)

    fun isNewer(latest: String, current: String): Boolean =
        if (isNative) runCatching {
            nativeIsNewer(latest, current)
        }.getOrDefault(fallbackIsNewer(latest, current))
        else fallbackIsNewer(latest, current)

    /** 0 普通文本 / 1 网址 / 2 邮箱。 */
    fun submissionClassify(value: String): Int =
        if (isNative) runCatching {
            nativeSubmissionClassify(value)
        }.getOrDefault(fallbackSubmissionClassify(value))
        else fallbackSubmissionClassify(value)

    fun submissionTargetUrl(value: String): String? =
        if (isNative) runCatching {
            nativeSubmissionTargetUrl(value)
        }.getOrNull() ?: fallbackSubmissionTargetUrl(value)
        else fallbackSubmissionTargetUrl(value)

    fun stableId(kind: String, rawId: Long): String =
        if (isNative) runCatching {
            nativeStableId(kind, rawId)
        }.getOrNull() ?: fallbackStableId(kind, rawId)
        else fallbackStableId(kind, rawId)

    fun stableReminderId(id: Long): Int =
        if (isNative) runCatching {
            nativeStableReminderId(id)
        }.getOrDefault(fallbackStableReminderId(id))
        else fallbackStableReminderId(id)

    fun subjectReminderTarget(
        lastRegistered: Long?, latestCreated: Long?,
        subjectCreated: Long, intervalDays: Long, now: Long,
    ): Long = if (isNative) runCatching {
        nativeSubjectReminderTarget(
            lastRegistered ?: 0L, lastRegistered != null,
            latestCreated ?: 0L, latestCreated != null,
            subjectCreated, intervalDays, now,
        )
    }.getOrDefault(
        fallbackSubjectReminderTarget(lastRegistered, latestCreated, subjectCreated, intervalDays, now)
    ) else fallbackSubjectReminderTarget(lastRegistered, latestCreated, subjectCreated, intervalDays, now)

    // ---- 内置降级实现（与 Core canonical 口径一致） ----

    internal fun fallbackVersionCompare(latest: String, current: String): Int {
        fun parse(v: String): Pair<List<Int>, Boolean> {
            val t = v.trim().removePrefix("v").removePrefix("V")
            val core = t.substringBefore('+')
            val pre = core.contains('-')
            val nums = core.substringBefore('-').split('.')
                .map { it.takeWhile(Char::isDigit).toIntOrNull() ?: 0 }
            return nums to pre
        }
        val (a, aPre) = parse(latest)
        val (b, bPre) = parse(current)
        for (i in 0 until maxOf(a.size, b.size)) {
            val x = a.getOrElse(i) { 0 }
            val y = b.getOrElse(i) { 0 }
            if (x != y) return x.compareTo(y)
        }
        return booleanCompare(aPre, bPre)
    }

    private fun booleanCompare(aPre: Boolean, bPre: Boolean): Int = when {
        aPre == bPre -> 0
        aPre -> -1
        else -> 1
    }

    internal fun fallbackIsNewer(latest: String, current: String): Boolean =
        fallbackVersionCompare(latest, current) > 0

    internal fun fallbackSubmissionClassify(value: String): Int =
        if (fallbackSubmissionTargetUrl(value) == null) 0
        else if (fallbackSubmissionTargetUrl(value)!!.startsWith("mailto:")) 2 else 1

    internal fun fallbackSubmissionTargetUrl(value: String): String? {
        val text = value.trim()
        if (text.isEmpty()) return null
        val lower = text.lowercase()
        if (lower.startsWith("mailto:")) {
            val addr = text.drop(7).trim()
            return if (addr.matches(Regex("[A-Z0-9._%+\\-]+@[A-Z0-9.\\-]+\\.[A-Z]{2,}", RegexOption.IGNORE_CASE))) text else null
        }
        if (lower.startsWith("http://") || lower.startsWith("https://")) {
            return if (text.any(Char::isWhitespace)) null else text
        }
        if (lower.startsWith("www.")) return "https://$text"
        val email = Regex("[A-Za-z0-9._%+\\-]+@[A-Za-z0-9.\\-]+\\.[A-Za-z]{2,}")
            .find(text)?.value
        if (email != null) return "mailto:$email"
        if (!text.contains("://") && text.contains(".") &&
            !text.startsWith(".") && !text.endsWith(".") &&
            text.all { it.isLetterOrDigit() || it in ".-~:/?#[]@!$&'()*+,;=%" }
        ) return "https://$text"
        return null
    }

    internal fun fallbackStableId(kind: String, rawId: Long): String =
        UUID.nameUUIDFromBytes("StudyFlow:$kind:$rawId".toByteArray(Charsets.UTF_8))
            .toString().uppercase()

    internal fun fallbackStableReminderId(id: Long): Int = (id xor (id ushr 32)).toInt()

    internal fun fallbackSubjectReminderTarget(
        lastRegistered: Long?, latestCreated: Long?,
        subjectCreated: Long, intervalDays: Long, now: Long,
    ): Long {
        val baseline = lastRegistered ?: latestCreated ?: subjectCreated
        return maxOf(baseline + intervalDays * 86_400_000L, now + 1_500L)
    }
}
