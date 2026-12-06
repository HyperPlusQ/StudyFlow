/* StudyFlowCore C ABI (studyflow-core 3.0.0)。
 *
 * 给 Swift（iOS/macOS）与 Kotlin/JNI（Android）调用的稳定边界。
 * 约定：
 * - 输入为 (ptr, len) 字节片；JSON 函数收发 UTF-8 JSON，二进制函数收发原始字节。
 * - 返回的堆内存由 Core 分配，调用方必须用 studyflow_free(ptr, len) 释放，
 *   长度经 out_len 取回；失败返回 NULL（out_len 置 0）。
 * - 所有函数永不崩溃（内部兜底，非法输入返回哨兵值）。
 * - 时区相关函数显式传 tz_offset_secs（本地相对 UTC 的秒数，平台侧填系统时区）。
 */
#ifndef STUDYFLOW_CORE_H
#define STUDYFLOW_CORE_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

void studyflow_free(uint8_t *ptr, size_t len);

/* 版本：>0 更新，0 相同，<0 更旧；非法输入按 0 处理。 */
int32_t studyflow_version_compare(const uint8_t *latest_ptr, size_t latest_len,
                                   const uint8_t *current_ptr, size_t current_len);
bool studyflow_is_newer(const uint8_t *latest_ptr, size_t latest_len,
                        const uint8_t *current_ptr, size_t current_len);

/* 提交方式：0 普通文本，1 网址，2 邮箱；非法输入返回 0。 */
int32_t studyflow_submission_classify(const uint8_t *ptr, size_t len);

/* 标识与提醒。 */
uint8_t *studyflow_stable_id(const uint8_t *kind_ptr, size_t kind_len,
                              int64_t raw_id, size_t *out_len);
int32_t studyflow_stable_reminder_id(int64_t id);
int64_t studyflow_subject_reminder_target(int64_t last_registered_ms,
                                           bool has_last_registered,
                                           int64_t latest_created_ms,
                                           bool has_latest_created,
                                           int64_t subject_created_ms,
                                           int64_t interval_days,
                                           int64_t now_ms);

/* 智能排序：输入 {"items":[{id,weight,priority,due_ms,progress,completed}...],
 * "created_at_ms":[...],"now_ms":N}，返回 {"order":[id...],"scores":{id:score}}。 */
uint8_t *studyflow_smart_sort(const uint8_t *json_ptr, size_t json_len, size_t *out_len);

/* 筛选匹配：输入 {"assignment":{...},"filter":{...},"now_ms":N,"tz_offset_secs":S}。 */
bool studyflow_filter_match(const uint8_t *json_ptr, size_t json_len);

/* 小组件计数：输入 {"items":[{due_ms,completed}...],"now_ms":N,"tz_offset_secs":S}。 */
uint8_t *studyflow_widget_counts(const uint8_t *json_ptr, size_t json_len, size_t *out_len);

/* 校验备份文档：0 通过；1 格式不支持；2 版本不支持；3 id 重复；
 * 4 层级无效；5 科目引用无效；6 作业引用无效；7 JSON 解析失败。 */
int32_t studyflow_validate_document(const uint8_t *json_ptr, size_t json_len,
                                     int32_t tz_offset_secs);

/* 打包 ZIP：输入 {"entries":[{"path":..,"data_base64":..}...],"now_ms":N}，返回原始 ZIP。 */
uint8_t *studyflow_backup_create(const uint8_t *json_ptr, size_t json_len, size_t *out_len);

/* 读指定条目 / 读 studyflow.json（ZIP 则解包，非 ZIP 原样返回）。 */
uint8_t *studyflow_backup_read_entry(const uint8_t *zip_ptr, size_t zip_len,
                                      const uint8_t *path_ptr, size_t path_len,
                                      size_t *out_len);
uint8_t *studyflow_backup_read_document(const uint8_t *zip_ptr, size_t zip_len,
                                         size_t *out_len);

#ifdef __cplusplus
}
#endif

#endif /* STUDYFLOW_CORE_H */
