# Spring Boot 后端 M2 阶段任务开发文档

**版本**：1.0  
**生效日期**：2026-04-20  
**适用范围**：`backend/` 服务，在 M1 已交付基础上的 M2 扩展。

本文档与 `flutter/docs/m2-frontend-dev-tasks.md` 共用同一张「功能对齐总表」。**任一端增删改对齐表时，必须同步更新另一端文档中的对应章节**，以保证两端功能口径一致。

---

## 1. 契约与输入物（权威来源）

| 类型 | 路径 |
| --- | --- |
| REST | `stitch_wechat_clone_im/docs/openapi.yaml` |
| WebSocket | `stitch_wechat_clone_im/docs/ws-event-spec.md` |
| 联调用例 | `stitch_wechat_clone_im/docs/integration-checklist.md` |
| 数据基线 | `stitch_wechat_clone_im/docs/schema.sql`（若与实现有差异以联调结论为准并回写） |

---

## 2. M2 功能对齐总表（与前端一致）

| 统一能力编号 | 能力名称 | 后端任务编号 | 前端任务编号 | 契约入口 | 联调用例 |
| --- | --- | --- | --- | --- | --- |
| **M2-CAP-01** | 媒体上传（初始化 → 直传 → 完成确认） | BE-M2-01～03 | FE-M2-01 | `POST /media/upload-init`、`POST /media/upload-complete` | INT-13、INT-14、INT-34 |
| **M2-CAP-02** | 图片消息发送与展示 | BE-M2-04 | FE-M2-02 | `POST /messages/image`；`message.ack` / `message.new` / `conversation.updated` | INT-15；INT-23～25 |
| **M2-CAP-03** | 语音消息发送、列表摘要与播放 | BE-M2-05 | FE-M2-03 | `POST /messages/voice`；同上 WS 事件 | INT-16、INT-17、INT-18 |
| **M2-CAP-04** | 已读回执（对端可见） | BE-M2-06 | FE-M2-04 | `POST /conversations/{id}/read`（既有）；WS `message.read` | INT-19～22（M2 重点 INT-21、INT-22） |
| **M2-CAP-05** | 媒体异常、重试与 WS 重连补偿 | BE-M2-07 | FE-M2-05 | 与 CAP-01～04 共用接口与事件 | INT-27、INT-34 |

**本阶段不做（与前端一致）**：消息撤回、引用/转发、草稿同步、发起会话、群管理、完整登录体系。

---

## 3. 前置条件

- M1 接口与 WS 事件已满足清单 M1 通过标准。
- `message.ack` 已携带 `conversation_id`（与 dev-baseline / 清单一致），以便前端匹配 optimistic 消息。
- 本地 H2 联调模式可运行，种子数据可加载。

---

## 4. 任务分解与验收

### BE-M2-01 媒体元数据与存储抽象（对齐 M2-CAP-01）

| 项 | 内容 |
| --- | --- |
| **目标** | 统一媒体实体：类型、归属、对象键、大小、图片宽高、语音 `duration_ms`、上传状态、`completed_at`。 |
| **主要交付** | 实体/仓储/Service；对象存储接口抽象（本地 mock URL 可跑通）。 |
| **验收** | 格式/大小/时长白名单可配置；非法请求稳定错误码。 |

### BE-M2-02 上传初始化（对齐 M2-CAP-01）

| 项 | 内容 |
| --- | --- |
| **目标** | `POST /media/upload-init` 与 OpenAPI 一致。 |
| **主要交付** | 鉴权与会话权限校验；生成 `media_id`、`object_key`；返回 `upload_url`、`upload_headers`、`expire_at`（字段名与类型以 OpenAPI `MediaUploadInitData` 为准）；落库「待完成」。 |
| **验收** | 越权、超限、非法类型均失败；本地不依赖真实 OSS 可联调。 |
| **联调打勾** | INT-13 |

### BE-M2-03 上传完成确认（对齐 M2-CAP-01）

| 项 | 内容 |
| --- | --- |
| **目标** | `POST /media/upload-complete` 幂等、防脏状态。 |
| **主要交付** | 校验归属与状态机；返回后续发消息所需 URL 与元数据（图片宽高、语音 `duration_ms`）。 |
| **验收** | 重复调用幂等；未初始化或未授权不可完成。 |
| **联调打勾** | INT-14 |

### BE-M2-04 图片消息（对齐 M2-CAP-02）

| 项 | 内容 |
| --- | --- |
| **目标** | `POST /messages/image`；`client_msg_id` 幂等；仅允许已完成且归属正确的 `media_id`。 |
| **主要交付** | 写消息 `seq`；摘要 `[图片]`；推送 `message.ack`、`message.new`、`conversation.updated`。 |
| **验收** | 历史分页与 WS 消息体字段一致；与 OpenAPI 示例结构一致。 |
| **联调打勾** | INT-15 |

### BE-M2-05 语音消息（对齐 M2-CAP-03）

| 项 | 内容 |
| --- | --- |
| **目标** | `POST /messages/voice`，逻辑与图片对齐。 |
| **主要交付** | 摘要 `[语音]`；返回可播放 URL 与 `duration_ms`。 |
| **验收** | 同 BE-M2-04 字段一致性要求。 |
| **联调打勾** | INT-18 |

### BE-M2-06 已读回执事件（对齐 M2-CAP-04）

| 项 | 内容 |
| --- | --- |
| **目标** | `message.read` 正式化：在 `show_read_receipt=true` 时向其他成员广播；为 false 时仅更新游标不广播（见 `ws-event-spec.md` 6.3）。 |
| **主要交付** | `last_read_seq` 单调递增；事件体含 `conversation_id`、`user_id`、`last_read_seq`。 |
| **验收** | INT-21、INT-22；重复上报不回退。 |

### BE-M2-07 测试、种子与联调支撑（对齐 M2-CAP-05）

| 项 | 内容 |
| --- | --- |
| **目标** | 自动化用例与可回放数据覆盖 M2 主路径与异常。 |
| **主要交付** | 上传成功/失败、完成幂等、图片/语音发送幂等、`message.read` 广播/不广播；README 或脚本说明 M2 回归。 |
| **验收** | 清单 §9 M2 扩展回归集可由前后端共同执行通过。 |

---

## 5. 建议开发顺序（后端）

1. BE-M2-01  
2. BE-M2-02 → BE-M2-03  
3. BE-M2-04 → BE-M2-05  
4. BE-M2-06  
5. BE-M2-07（贯穿全程，发版前收口）

**与前端并行建议**：完成 BE-M2-02、BE-M2-03 后即通知前端启动 FE-M2-01 联调。

---

## 6. 联调前需书面确认给前端的口径

（与 `m2-backend-feature-scope.md` 一致，此处作为任务收口检查项。）

- 上传请求/响应 JSON 与 OpenAPI 完全一致。  
- 直传方式：`upload_url` + `upload_headers`；是否带签名与 `expire_at`；直传 HTTP 动词若未写入 OpenAPI，需与前端约定。  
- 图片可渲染 URL（是否区分原图/缩略图若有）。  
- 语音时长单位固定为 `duration_ms`。  
- 媒体大小与格式白名单数值。  
- `message.read` 广播条件与字段终版。

---

## 7. 后端 M2 完成定义（DoD）

- OpenAPI 中 M2 相关 path 均有实现且示例可跑。  
- `integration-checklist.md` 中 **M2 扩展回归集** 全部通过（含 INT-34 媒体失败语义若由后端参与模拟）。  
- 本地 H2 模式可完整复现：上传 → 图片/语音发送 → 已读回执。  
- 功能对齐总表五项 M2-CAP 均可在固定种子账号下验证。

---

## 8. 相关文档

- `backend/docs/m2-backend-feature-scope.md`（能力说明，可与本文档对照）  
- `stitch_wechat_clone_im/docs/backend-tech-spec.md`  
- `README.md`（仓库总览）
