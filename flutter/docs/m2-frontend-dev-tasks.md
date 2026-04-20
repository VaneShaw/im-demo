# Flutter 前端 M2 阶段任务开发文档

**版本**：1.0  
**生效日期**：2026-04-20  
**适用范围**：`flutter/` 客户端，M1 已通过后的 M2 扩展开发。

本文档与 `backend/docs/m2-backend-dev-tasks.md` 共用同一张「功能对齐总表」。**任一端增删改对齐表时，必须同步更新另一端文档中的对应章节**，以保证两端功能口径一致。

---

## 1. 契约与输入物（权威来源）

| 类型 | 路径 |
| --- | --- |
| REST | `stitch_wechat_clone_im/docs/openapi.yaml` |
| WebSocket | `stitch_wechat_clone_im/docs/ws-event-spec.md` |
| 联调用例 | `stitch_wechat_clone_im/docs/integration-checklist.md` |
| 环境变量 | 同清单「3.1 前端配置」 |

字段或语义争议时：**REST 以 OpenAPI 为准，WS 以 ws-event-spec 为准**。

---

## 2. M2 功能对齐总表（与后端一致）

| 统一能力编号 | 能力名称 | 后端任务编号 | 前端任务编号 | 契约入口 | 联调用例 |
| --- | --- | --- | --- | --- | --- |
| **M2-CAP-01** | 媒体上传（初始化 → 直传 → 完成确认） | BE-M2-01～03 | FE-M2-01 | `POST /media/upload-init`、`POST /media/upload-complete` | INT-13、INT-14、INT-34 |
| **M2-CAP-02** | 图片消息发送与展示 | BE-M2-04 | FE-M2-02 | `POST /messages/image`；`message.ack` / `message.new` / `conversation.updated` | INT-15；INT-23～25（与媒体 ack 合并验证） |
| **M2-CAP-03** | 语音消息发送、列表摘要与播放 | BE-M2-05 | FE-M2-03 | `POST /messages/voice`；同上 WS 事件 | INT-16、INT-17、INT-18 |
| **M2-CAP-04** | 已读回执（对端可见） | BE-M2-06 | FE-M2-04 | 已有 `POST /conversations/{id}/read`；WS `message.read` | INT-19～22（M2 重点 INT-21、INT-22） |
| **M2-CAP-05** | 媒体异常、重试与 WS 重连补偿 | BE-M2-07（含测试与种子） | FE-M2-05 | 与 CAP-01～04 共用接口与事件 | INT-27、INT-34 |

**本阶段不做（与后端一致）**：消息撤回、引用/转发、草稿同步、发起会话、群管理、完整登录体系。

---

## 3. 前置条件

- M1 主链路已按 `integration-checklist.md` 通过。
- 联调配置：`APP_DATA_SOURCE=remote`，REST/WS/token 与清单一致。
- 已理解 `message.ack` 与文本发送一致适用于图片、语音（见 `ws-event-spec.md` 6.2 规则说明）。

---

## 4. 任务分解与验收

### FE-M2-01 媒体上传链路（对齐 M2-CAP-01）

| 项 | 内容 |
| --- | --- |
| **目标** | Remote 下打通「upload-init → 按返回上传 → upload-complete」，图片与语音共用编排。 |
| **主要交付** | 独立 MediaUpload service/repository；状态机 `idle / preparing / uploading / confirming / failed`；按 `data.upload_url` 与 `data.upload_headers`（见 OpenAPI）发起直传；气泡内上传中/失败/可重试。 |
| **依赖后端** | BE-M2-02、BE-M2-03 可用；错误码稳定可查。 |
| **验收** | 不再对图片/语音发送抛 `UnsupportedError`；同一套逻辑可被 FE-M2-02、FE-M2-03 复用。 |
| **联调打勾** | INT-13、INT-14 |

### FE-M2-02 图片消息（对齐 M2-CAP-02）

| 项 | 内容 |
| --- | --- |
| **目标** | 选图 → 元数据 → 上传链路 → `POST /messages/image` → 列表摘要 `[图片]` → 详情缩略图/查看原图。 |
| **主要交付** | Optimistic 消息；`client_msg_id` 幂等重试；失败保留与重试。 |
| **依赖后端** | BE-M2-04；历史消息与 WS 载荷字段与 OpenAPI 一致。 |
| **验收** | 与 `openapi.yaml` 中 image 消息体一致；重启后状态与列表一致。 |
| **联调打勾** | INT-15 |

### FE-M2-03 语音消息（对齐 M2-CAP-03）

| 项 | 内容 |
| --- | --- |
| **目标** | 权限、录制状态机、上传链路、`POST /messages/voice`、摘要 `[语音]`、播放与发送态。 |
| **主要交付** | 时长展示与后端 `duration_ms` 对齐；失败分类与重试。 |
| **依赖后端** | BE-M2-05。 |
| **验收** | 重连/页面重建无重复发送、播放状态不串。 |
| **联调打勾** | INT-16、INT-17、INT-18 |

### FE-M2-04 已读回执展示（对齐 M2-CAP-04）

| 项 | 内容 |
| --- | --- |
| **目标** | 订阅 `message.read`，合并 `last_read_seq` 等；尊重会话 `show_read_receipt` 与文档「仅收到事件且允许展示才显示」。 |
| **主要交付** | 单聊/群聊展示策略；与已读上报不互相覆盖。 |
| **依赖后端** | BE-M2-06；`c_1003` 开、`c_1001` 关 的种子行为与文档一致。 |
| **验收** | INT-21、INT-22 通过。 |

### FE-M2-05 异常与补偿（对齐 M2-CAP-05）

| 项 | 内容 |
| --- | --- |
| **目标** | 初始化/上传/确认/发消息失败分层提示；WS 重连后补拉摘要与消息状态，避免卡死。 |
| **主要交付** | 区分「上传失败」与「消息发送失败」文案与重试入口。 |
| **依赖** | 与 BE 联调环境稳定；可选配合 BE-M2-07 种子与用例。 |
| **验收** | INT-27、INT-34；M2 扩展回归集见清单 §9。 |

---

## 5. 建议开发顺序（前端）

1. FE-M2-01（阻塞图片/语音）  
2. FE-M2-02 → FE-M2-03（复用上传）  
3. FE-M2-04  
4. FE-M2-05（可与 2～3 后期并行，但发版前必须完成）

**与后端并行建议**：BE 完成 upload-init / upload-complete 后即可与 FE-M2-01 联调；图片接口就绪后联调 FE-M2-02。

---

## 6. 前端 M2 完成定义（DoD）

- `integration-checklist.md` 中 **M2 扩展回归集**（INT-15、INT-18、INT-21、INT-22）全部通过。  
- 功能对齐总表五项 M2-CAP 均有对应实现且无与 OpenAPI / WS 规范冲突的字段假设。  
- 与后端约定的字段（`media_id`、`upload_url`、`object_key`、可渲染 `url`、`width`/`height`、`duration_ms`、`upload_headers`、`expire_at`、错误码）已在联调中确认并必要时回写契约；直传 HTTP 方法若 OpenAPI 未列明，由联调双方书面约定（常见为 `PUT`）。

---

## 7. 相关文档

- `flutter/docs/m2-frontend-feature-scope.md`（能力说明，可与本文档对照）  
- `stitch_wechat_clone_im/docs/frontend-tech-spec.md`  
- `README.md`（仓库总览）
