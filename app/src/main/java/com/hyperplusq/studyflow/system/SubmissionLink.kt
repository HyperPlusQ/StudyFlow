package com.hyperplusq.studyflow.system

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import com.hyperplusq.studyflow.corebridge.StudyFlowCore

enum class SubmissionKind { URL, EMAIL, OTHER }

object SubmissionLink {
    /**
     * 识别提交方式是网址、邮箱还是普通文本。
     *
     * 3.0 起走 Rust Core canonical 口径：另含 `www.` 开头与裸域名（此前归为 OTHER
     * 打不开的链接现在可直接打开，属于能力补齐）。
     */
    fun classify(value: String): SubmissionKind {
        return when (StudyFlowCore.submissionClassify(value)) {
            1 -> SubmissionKind.URL
            2 -> SubmissionKind.EMAIL
            else -> SubmissionKind.OTHER
        }
    }

    /** 用系统浏览器或邮件应用打开提交方式。 */
    fun open(context: Context, value: String): Boolean {
        val text = value.trim()
        if (text.isBlank()) return false
        // Core 给出可直接打开的目标（裸域名已补全 https://，纯邮箱已补 mailto:）。
        val target = StudyFlowCore.submissionTargetUrl(text) ?: return false
        val uri = Uri.parse(target)
        val intent = Intent(
            if (target.startsWith("mailto:", ignoreCase = true)) Intent.ACTION_SENDTO else Intent.ACTION_VIEW,
            uri
        ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return try {
            context.startActivity(intent)
            true
        } catch (_: ActivityNotFoundException) {
            false
        }
    }
}
